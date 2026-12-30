# PExEasy plots (base graphics) and state diagram (SVG) ---------------------------
#
# Colors: a categorical palette validated for colour-vision deficiency
# (adjacent pairs) on a white surface, assigned to states and strategies in
# their model order so an item keeps its colour across plots. Text uses ink
# colours, never series colours.

.pex_pal <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17",
              "#6a4ce2", "#ec4647")
.pex_ink <- c(primary = "#191919", secondary = "#666666", grid = "#e7e7e7",
              axis = "#c2c2c2")

# The palettes that pex_plot_style() and the app offer (D306): the default; a
# colour-blind safe one, Okabe and Ito's six chromatic colours (their black and
# yellow fail the palette checks of lightness and chroma); and four greys for
# printing, past which series change line type. Plots read the current one
# through .pex_palette(), the option pexeasy.palette.
.pex_palettes <- list(
  default = .pex_pal,
  colorblind = c("#0072B2", "#E69F00", "#009E73", "#D55E00", "#CC79A7", "#56B4E9"),
  grey = c("#1a1a1a", "#808080", "#4d4d4d", "#b3b3b3"))
.pex_palette <- function() getOption("pexeasy.palette", .pex_pal)

# Colour and line type of series k: past 8 series the colours repeat with a
# different line type, so no two series share both.
.pex_series_col <- function(k) .pex_palette()[(k - 1L) %% length(.pex_palette()) + 1L]
.pex_series_lty <- function(k) (k - 1L) %/% length(.pex_palette()) + 1L

.pex_tick_labels <- function(at) {
  big <- max(abs(at)) >= 1e4
  if (!big) return(prettyNum(at, big.mark = ",", scientific = FALSE))
  div <- if (max(abs(at)) >= 1e6) 1e6 else 1e3
  out <- paste0(format(at / div, trim = TRUE, drop0trailing = TRUE,
                       scientific = FALSE), if (div == 1e6) "M" else "K")
  out[at == 0] <- "0"
  out
}

# Sets the plot style and returns the previous values, for on.exit().
.pex_par <- function(mar = c(4, 4.5, 2.5, 1)) {
  graphics::par(mar = mar, mgp = c(2.6, 0.6, 0), tcl = -0.25, las = 1,
                bty = "n", cex.axis = 0.85, col.axis = .pex_ink[["secondary"]],
                col.lab = .pex_ink[["secondary"]], col.main = .pex_ink[["primary"]],
                fg = .pex_ink[["axis"]], font.main = 1, cex.main = 1)
}

.pex_widen <- function(r) {
  if (diff(r) > 0) return(r)
  r + c(-1, 1) * max(abs(r[1L]) * 0.1, 1e-6)
}

# Empty plot with hairline gridlines and recessive axes; `xat` gives the
# ticks of the horizontal axis instead of pretty ones (`xlabels` their
# labels), and `xlog` and `ylog` put an axis on a log scale.
.pex_frame <- function(xlim, ylim, main, xlab, ylab, xpct = FALSE, ypct = FALSE,
                       horizontal = FALSE, ylog = FALSE, xat = NULL, xlog = FALSE,
                       xlabels = NULL) {
  # A log axis needs positive limits; one value is widened by a factor of 2.
  widen <- function(lim, log) {
    if (!log) .pex_widen(lim) else if (diff(lim) > 0) lim else lim * c(0.5, 2)
  }
  # A title and axis ranges of the user's own (pex_plot_frame(), L45): the
  # ranges in every panel, the title in the first panel of the page.
  own <- getOption("pexeasy.plot_frame")
  if (!is.null(own$xlim)) xlim <- own$xlim
  if (!is.null(own$ylim)) ylim <- own$ylim
  xlim <- widen(xlim, xlog)
  ylim <- widen(ylim, ylog)
  graphics::plot.new()
  if (!is.null(own$title) && all(graphics::par("mfg")[1:2] == 1L)) main <- own$title
  graphics::plot.window(xlim, ylim, log = paste0(if (xlog) "x" else "", if (ylog) "y" else ""))
  log_ticks <- function(side, lim) {
    if (diff(log10(lim)) < 3) return(graphics::axTicks(side))
    # Over three or more powers of 10, ticks at 2 or 5 times them crowd.
    graphics::axTicks(side, axp = c(graphics::par(if (side == 1L) "xaxp" else "yaxp")[1:2], 1))
  }
  xt <- if (!is.null(xat)) xat else if (xlog) log_ticks(1L, xlim) else pretty(xlim)
  yt <- if (ylog) log_ticks(2L, ylim) else pretty(ylim)
  inside <- xt >= xlim[1L] & xt <= xlim[2L]
  xt <- xt[inside]
  yt <- yt[yt >= ylim[1L] & yt <= ylim[2L]]
  lab <- function(at, pct) if (pct) paste0(round(100 * at), "%") else .pex_tick_labels(at)
  # Log ticks span powers of 10, so each is labelled on its own scale.
  graphics::axis(1, at = xt, labels = if (!is.null(xlabels)) xlabels[inside] else if (xlog)
    vapply(xt, .pex_tick_labels, "") else lab(xt, xpct), lwd = 0, lwd.ticks = 1)
  if (horizontal) {
    graphics::abline(v = xt, col = .pex_ink[["grid"]], lwd = 1)
  } else {
    graphics::abline(h = yt, col = .pex_ink[["grid"]], lwd = 1)
    graphics::axis(2, at = yt, labels = if (ylog) vapply(yt, .pex_tick_labels, "") else
      lab(yt, ypct), lwd = 0, lwd.ticks = 0)
  }
  # Horizontal bar plots label the base case above the plot, under the title.
  graphics::title(main = main, adj = 0, line = if (horizontal) 1.5 else 1)
  graphics::title(xlab = xlab, ylab = ylab)
}

# Numbers in full (100,000, not 1e+05) to a few significant digits.
.pex_num_label <- function(x, digits = 3) {
  prettyNum(signif(x, digits), big.mark = ",", scientific = FALSE)
}

# Columns and rows of a legend with these labels that fits the width of the
# figure, the device's for a plot alone, a panel's in a page of several (item
# 133). Plots reserve 1.2 lines of bottom margin per legend row.
.pex_legend_grid <- function(labels) {
  char <- graphics::strwidth("M", units = "inches", cex = 0.85)
  item <- max(graphics::strwidth(labels, units = "inches", cex = 0.85)) + 5 * char
  ncol <- max(1L, min(length(labels), floor(0.95 * graphics::par("fin")[1L] / item)))
  list(ncol = ncol, nrow = ceiling(length(labels) / ncol))
}

# Legend centred at the bottom edge of the current figure (below the axis
# title), so it never covers data. Pass only the key arguments that apply:
# legend() lays out keys differently when 'pch' is given.
.pex_legend <- function(...) {
  graphics::legend(graphics::grconvertX(0.5, "nfc", "user"),
                   graphics::grconvertY(0, "nfc", "user"), xjust = 0.5,
                   yjust = 0, xpd = NA, bty = "n", cex = 0.85,
                   text.col = .pex_ink[["primary"]], ...)
}

# Values read off the app's plots at the pointer (D123) ----------------------------
#
# While the app draws a plot, .pex_record_readout() collects a record of each
# panel the plot functions draw (.pex_readout_panel()), and .pex_readout_text()
# reads the pointer's position on the image against them. Outside it, the plot
# functions record nothing.

.pex_readout <- new.env(parent = emptyenv())

.pex_readout_idle <- "Point at the plot to read its values."

# Runs draw(), which draws a plot, and returns the panels its plot functions
# recorded. With any, it then draws an empty plot over the whole image with
# both axes from 0 to 1: Shiny reports the pointer's position against the last
# plot drawn, which is then the position on the image (Shiny's own mapping
# knows only the last plot region, wrong for a plot of several panels).
.pex_record_readout <- function(draw) {
  .pex_readout$panels <- list()
  on.exit(.pex_readout$panels <- NULL)
  draw()
  panels <- .pex_readout$panels
  if (length(panels) > 0L) {
    graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
    graphics::plot.new()
    graphics::plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
  }
  panels
}

# Records the panel just drawn, while .pex_record_readout() runs: `record`
# with the panel's region on the image (its plot region, from 0 to 1 from the
# bottom left), its axes and the size of the image in inches.
.pex_readout_add <- function(record) {
  record$region <- c(graphics::grconvertX(0:1, "npc", "ndc"),
                     graphics::grconvertY(0:1, "npc", "ndc"))
  record$usr <- graphics::par("usr")
  record$log <- c(x = graphics::par("xlog"), y = graphics::par("ylog"))
  record$din <- graphics::par("din")
  .pex_readout$panels[[length(.pex_readout$panels) + 1L]] <- record
  invisible(NULL)
}

# Records a panel of curves just drawn, while .pex_record_readout() runs: its
# curves (`series`: a list of lists with the curve's name, its x in increasing
# order and its y, and optionally step = TRUE for a curve drawn as steps,
# exact = TRUE for one with values only at its points, and `mark`, TRUE at
# its points to mark with `mark_text`), the text of a point on its horizontal
# axis (`x_text`, a function of the point), the format of its values (for
# .pex_readout_value()) and its name, shown when a plot has several panels.
# Otherwise it returns at once, without evaluating its arguments.
.pex_readout_panel <- function(series, x_text, format, name = "", mark_text = "") {
  if (is.null(.pex_readout$panels)) return(invisible(NULL))
  .pex_readout_add(list(name = name, series = series, x_text = x_text, format = format,
                        mark_text = mark_text))
}

# Records a panel of items (points, bars or groups of points) just drawn,
# while .pex_record_readout() runs: the items' positions on the horizontal
# axis (`x`), on the vertical axis (`y`) or on both, the text of an item
# (`text`, a function of its index), the distance in inches within which an
# item is read (`radius`) and the text while none is (`idle`; NULL for
# .pex_readout_idle). Otherwise it returns at once, without evaluating its
# arguments.
.pex_readout_items <- function(text, x = NULL, y = NULL, radius = Inf, idle = NULL) {
  if (is.null(.pex_readout$panels)) return(invisible(NULL))
  .pex_readout_add(list(name = "", items = list(x = x, y = y, text = text, radius = radius),
                        idle = idle))
}

# The text under a plot for the pointer's position on the image (`hover$x` and
# `hover$y`, from 0 to 1), read off the panels under it from the last one
# drawn, which lies on top: the first that reads something gives the text (a
# panel of items reads nothing when no item is within its reach). Without
# any, the idle text of the last panel under it that has one, or
# .pex_readout_idle; empty without panels.
.pex_readout_text <- function(panels, hover) {
  if (length(panels) == 0L) return("")
  u <- hover$x
  v <- hover$y
  if (!is.numeric(u) || !is.numeric(v) || length(u) != 1L || length(v) != 1L ||
      !is.finite(u) || !is.finite(v)) {
    return(.pex_readout_idle)
  }
  inside <- vapply(panels, function(p) {
    r <- p$region
    u >= r[1L] && u <= r[2L] && v >= r[3L] && v <= r[4L]
  }, logical(1))
  idle <- NULL
  for (p in rev(panels[inside])) {
    if (is.null(p$items)) return(.pex_readout_curves(p, u, length(panels) > 1L))
    text <- .pex_readout_item(p, u, v)
    if (!is.null(text)) return(text)
    if (is.null(idle)) idle <- p$idle
  }
  idle %||% .pex_readout_idle
}

# A panel of curves read at the position `u` across the image: the point of
# its horizontal axis nearest to it (on the axis's scale) among the points of
# the curves not drawn as steps (of all of them when all are steps), and each
# curve's value there; with the panel's name first when the plot has
# `several` panels.
.pex_readout_curves <- function(p, u, several) {
  scale <- if (p$log[["x"]]) log10 else identity
  at <- p$usr[1L] + (u - p$region[1L]) / (p$region[2L] - p$region[1L]) * diff(p$usr[1:2])
  steps <- vapply(p$series, \(s) isTRUE(s$step), logical(1))
  xs <- unlist(lapply(p$series[if (all(steps)) steps else !steps], `[[`, "x"))
  xs <- xs[is.finite(scale(xs))]
  if (length(xs) == 0L) return(.pex_readout_idle)
  x <- xs[which.min(abs(scale(xs) - at))]
  values <- vapply(p$series, function(s) {
    y <- .pex_readout_at(s, x, scale)
    if (!is.finite(y)) return(NA_character_)
    marked <- isTRUE(s$mark[match(x, s$x)])
    paste0(s$name, " ", .pex_readout_value(y, p$format),
           if (marked) paste0(" (", p$mark_text, ")"))
  }, character(1))
  values <- values[!is.na(values)]
  point <- p$x_text(x)
  if (several && nzchar(p$name)) {
    point <- paste0(p$name, ", ", tolower(substr(point, 1L, 1L)), substring(point, 2L))
  }
  paste0(point, ": ", if (length(values) > 0L) paste(values, collapse = "; ") else "no values")
}

# The text of the item of a panel of items nearest the position (u, v) on the
# image, measured in inches along the axes its items have positions on, or
# NULL when none lies within its reach; ties go to the first item.
.pex_readout_item <- function(p, u, v) {
  it <- p$items
  d2 <- 0
  if (!is.null(it$x)) d2 <- d2 + ((.pex_readout_ndc(p, it$x, "x") - u) * p$din[1L])^2
  if (!is.null(it$y)) d2 <- d2 + ((.pex_readout_ndc(p, it$y, "y") - v) * p$din[2L])^2
  if (!any(is.finite(d2))) return(NULL)
  i <- which.min(d2)
  if (d2[i] > it$radius^2) return(NULL)
  it$text(i)
}

# A curve's value at x: for a curve with values only at its points, its value
# at a point within a rounding error of x (a target at 0.3 years is read at
# the cycle time 3 * 0.1, which is 0.30000000000000004); for a curve drawn as
# steps, its last step's at or before x; or else the line between its points
# around x, on the axis's `scale`. NA before its first point or after its
# last, or away from its points.
.pex_readout_at <- function(s, x, scale) {
  if (isTRUE(s$exact)) {
    i <- which(abs(s$x - x) <= 1e-9 * max(1, abs(x)))[1L]
    return(if (is.na(i)) NA_real_ else s$y[i])
  }
  n <- length(s$x)
  if (n == 0L || x < s$x[1L] || x > s$x[n]) return(NA_real_)
  i <- findInterval(x, s$x)
  if (isTRUE(s$step) || s$x[i] == x) return(s$y[i])
  w <- (scale(x) - scale(s$x[i])) / (scale(s$x[i + 1L]) - scale(s$x[i]))
  s$y[i] + w * (s$y[i + 1L] - s$y[i])
}

# A value read off a plot: a share as a percentage with one decimal (with two
# significant digits when these read below 1%, so that 0.25% does not read
# 0.2%, while 0.999% reads 1.0% as 1% does), money to the unit (three
# significant digits below 100), QALYs with three decimals (more for small
# ones, D120) or another number with four significant digits. A value within
# 1e-9 of 0 reads as 0, as rounding errors do in D120, not as a long run of
# zeros (a survival of 1e-60), and a value that is not a number reads "not
# defined".
.pex_readout_value <- function(v, format) {
  if (!is.finite(v)) return("not defined")
  if (abs(v) < 1e-9) v <- 0
  p <- 100 * v
  switch(format,
         percent = paste0(if (p != 0 && abs(signif(p, 2)) < 1) .pex_num_label(p, 2) else
           .pex_fmt(p, 1), "%"),
         money = if (abs(v) >= 100) .pex_fmt(v, 0) else .pex_num_label(v, 3),
         qaly = .pex_fmt_small(v),
         .pex_num_label(v, 4))
}

# "1 year", "2.5 years": a number of things, with `digits` significant digits,
# singular when it reads 1 (also 0.99996 to 4 digits).
.pex_readout_n <- function(x, one, many, digits = 4) {
  n <- .pex_num_label(x, digits)
  paste(n, if (n == "1") one else many)
}

# A willingness to pay as the plots' titles write it, with the currency or the
# number alone without one, but with six significant digits: the curves' points
# can be less than a unit of money apart (a highest threshold of 50).
.pex_wtp_label <- function(x, currency) {
  if (is.null(currency)) return(.pex_num_label(x, 6))
  paste0(currency, if (nchar(currency) <= 1L) "" else " ", .pex_num_label(x, 6))
}

# Positions on the image (from 0 to 1) of the values `at` on a panel's axis
# ("x" or "y").
.pex_readout_ndc <- function(panel, at, axis) {
  k <- if (axis == "x") 1:2 else 3:4
  if (panel$log[[axis]]) at <- log10(at)
  r <- panel$region[k]
  u <- panel$usr[k]
  r[1L] + (at - u[1L]) / (u[2L] - u[1L]) * (r[2L] - r[1L])
}

# The position on the image of the point (x, y) of a panel, as
# .pex_readout_text() reads it, with a coordinate that is missing (also when a
# caller passes on its own missing argument) or NULL in the middle of the
# panel: for checks of the text (tests, tools/check_pexeasy_web.R).
.pex_readout_position <- function(panel, x = NULL, y = NULL) {
  if (missing(x)) x <- NULL
  if (missing(y)) y <- NULL
  list(x = if (is.null(x)) mean(panel$region[1:2]) else .pex_readout_ndc(panel, x, "x"),
       y = if (is.null(y)) mean(panel$region[3:4]) else .pex_readout_ndc(panel, y, "y"))
}

#' Plot PExEasy results
#'
#' Base-graphics plots of model results:
#' * `pex_plot_trace()`: the cohort trace (share of the cohort in each state
#'   over time), one panel per strategy. A patient-level simulation has one
#'   when its setting `state_item` names the item that holds each patient's
#'   health state: the share of its patients in each value of the item, with
#'   a patient whose simulation has ended in the state of their last event if
#'   no patient spends time in it (such as a state set at death), and
#'   otherwise in Dead.
#' * `pex_plot_survival()`: the curves of [pex_survival_summary()], one panel
#'   per curve (in a partitioned survival model, each survival curve as the
#'   model used it, then overall survival; in a Markov model, overall
#'   survival; in a patient-level simulation, the step curve of the share
#'   whose simulation has not ended) and one line per strategy, with the
#'   observed survival saved with the model (see [pex_compare_observed()])
#'   as points in the strategy's colour; the time axis extends to the last
#'   observed point.
#'   Returns a data frame per strategy: `time` (years at each cycle boundary,
#'   or in a simulation at 0 and at each time a simulation ends) and one
#'   column per curve.
#' * `pex_plot_tornado()`: a tornado diagram from [pex_tornado()].
#' * `pex_plot_ce_plane()`: the cost-effectiveness plane of a PSA, with the
#'   mean and the threshold line, the share of the samples in each quadrant
#'   in its corner and the share below the line in the legend.
#' * `pex_plot_frontier()`: the discounted costs and QALYs of each strategy,
#'   with the efficiency frontier of [pex_icer()]: filled markers on the
#'   frontier, open markers off it. With more than 8 strategies the points
#'   are drawn in one colour and only those on the frontier are named.
#' * `pex_plot_ceac()`: cost-effectiveness acceptability curves from
#'   [pex_ceac()], with the strategy that is optimal on average highlighted
#'   (the acceptability frontier); for the PSAs of every scenario
#'   ([pex_run_psa_scenarios()]) or subgroup ([pex_run_psa_subgroups()]),
#'   one panel per scenario or subgroup, side by side.
#' * `pex_plot_expected_loss()`: expected loss curves from
#'   [pex_expected_loss()], per person or for a population, with the strategy
#'   that is optimal on average highlighted (its loss is the EVPI). By default
#'   the vertical axis is on a log scale, because a dominated strategy can
#'   lose a hundred times more than the strategies near the frontier; a loss
#'   of 0 cannot be drawn on it and is left out (a linear scale is used when
#'   no loss is above 0).
#' * `pex_plot_evpi()`: EVPI from [pex_evpi()], per person or for a
#'   population.
#' * `pex_plot_evppi()`: EVPPI of each parameter, and of each group of
#'   parameters in a second colour, from [pex_evppi()], per person or for a
#'   population, with the EVPI (the most any parameter can be worth) as a
#'   dashed line. With standard errors (`se = TRUE`), a line across each bar
#'   spans 1.96 standard errors either side of its EVPPI, not below 0 (none
#'   for a group of five or more, which has no standard error).
#' * `pex_plot_evsi()`: the EVSI from [pex_evsi()] against the number of
#'   people in the study (in each group of a trial), on a log scale, per
#'   person or for a population, with the EVPPI of the study's parameters
#'   (its limit for a large study) as a dashed line. With standard errors, a
#'   band spans 1.96 of them either side of each estimate, not below 0 (a
#'   bar for a size alone).
#' * `pex_plot_enbs()`: the population EVSI, the study's cost and the
#'   expected net benefit of sampling (ENBS) from [pex_enbs()] against the
#'   number of people in the study (in each group of a trial), on a log scale,
#'   with the best size circled when its ENBS is above 0. With standard
#'   errors, those of the population EVSI (the costs are known), a band spans
#'   1.96 of them either side of each ENBS. With uncertain costs, bands span
#'   1.96 standard deviations either side of the cost, not below 0, and of
#'   the ENBS.
#' * `pex_plot_convergence()`: the mean incremental net monetary benefit of
#'   each strategy against the number of PSA samples, from
#'   [pex_convergence()], with its 95% Monte Carlo interval as a band. The
#'   vertical axis covers the last 95% of the samples, so the wide interval
#'   of the first few does not flatten the rest.
#' * `pex_plot_replicate()`: each run's result from [pex_replicate()], for
#'   each number of patients, as points spread across its group in the order
#'   of the runs, with the mean as a horizontal line, the mean plus and minus
#'   one standard deviation as a vertical line and the coefficient of
#'   variation (CV) above, as in `summary()` of the runs. Returns a data frame
#'   with the `patients`, the `run` and the plotted `value` (an ICER is
#'   missing, and not drawn, in a run where both strategies have the same
#'   QALYs).
#' * `pex_plot_horizon()`: the incremental net monetary benefit, costs or
#'   QALYs of each strategy against the comparator for every time horizon,
#'   from [pex_horizon()]. The vertical axis includes 0, so a strategy pays
#'   off from the horizon where its line crosses the zero line.
#' * `pex_plot_scenarios()`: one bar per scenario from
#'   [pex_compare_scenarios()] (for one strategy), drawn from zero, with the
#'   base case in grey and marked by a dashed line. An ICER that is not
#'   defined has no bar and names the quadrant instead (for example dominant);
#'   the ICER of a strategy that is less costly and less effective is marked
#'   as a saving per QALY lost.
#' * `pex_plot_subgroups()`: one bar per subgroup from
#'   [pex_compare_subgroups()] (for one strategy), as for scenarios, with the
#'   population in grey and marked by a dashed line. Above 30 subgroups, whose
#'   bars could not be labelled, it draws the share of the population in each
#'   range of the outcome (a histogram weighted by the subgroups' shares) and
#'   the population's value as a dashed line; subgroups whose ICER is not a
#'   cost per QALY gained are left out of an ICER histogram and counted below
#'   it.
#' * `pex_plot_threshold()`: the incremental net monetary benefit over the
#'   range searched by [pex_threshold()], with the thresholds as dashed lines
#'   and the base case as a point.
#' * `pex_plot_twoway()`: the strategy with the highest net monetary benefit
#'   over the grid of [pex_twoway()], with white lines where it changes, the
#'   names inside the regions where they fit and the base case as a point.
#'   Between grid values each strategy's net benefit is interpolated
#'   bilinearly, for the drawing only. With `show = "inmb"`, the incremental
#'   net monetary benefit of `strategy` versus the comparator in bands, in
#'   tints of the comparator's colour below 0 and of the strategy's above,
#'   with a line at 0; with `show = "probability"` (a two-way PSA), the
#'   probability that `strategy` is cost-effective in bands of 20%, with a
#'   line at 50%. With samples, net benefits are expected net benefits.
#' * `pex_plot_oneway()`: with `parameter`, or with one parameter in the
#'   analysis of [pex_oneway()], every strategy's net monetary benefit over
#'   its range, the highest in a wide grey band, with dashed lines where the
#'   optimal strategy changes and a dotted line at the base case. Otherwise a
#'   bar for each parameter from its lowest to its highest value, coloured by
#'   the strategy optimal over each part, with the values where it changes
#'   above it and the base case as a point; the parameters whose range
#'   changes the optimal strategy come first.
#' * `pex_plot_budget_impact()`: the cost of each year with the current and
#'   with the new mix of treatments, from [pex_budget_impact()], with the
#'   budget impact (new minus current) over each year when the labels fit.
#'   For the budget impact of a PSA, each year's budget impact: a bar at its
#'   mean over the samples and a whisker over its 95% interval, with the
#'   means beside the whiskers when the labels fit. For the budget impact of
#'   a scenario analysis, a bar for the total budget impact of the base case
#'   (grey, with a dashed line) and of each scenario over the years of the
#'   budget, and "not computed" for a scenario whose time horizon is shorter
#'   than the budget.
#'
#' @param results A `pex_results` object from [pex_run()].
#' @param strategy Strategies to plot; all by default. For
#'   `pex_plot_replicate()` and the maps of `pex_plot_twoway()`, one strategy:
#'   by default the first that is not the comparator.
#' @param tornado A data frame from [pex_tornado()].
#' @param n Maximum number of parameters shown.
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param intervention,comparator Strategies compared on the CE plane (the
#'   comparator also by `pex_plot_replicate()`); the comparator defaults to
#'   the model setting.
#' @param wtp Threshold for the CE plane line and the INMB of
#'   `pex_plot_replicate()`; defaults to the model setting.
#' @param ceac A data frame from [pex_ceac()].
#' @param loss A data frame from [pex_expected_loss()].
#' @param log_y Draw the vertical axis on a log scale.
#' @param evpi A data frame from [pex_evpi()].
#' @param evppi A data frame from [pex_evppi()].
#' @param curve A data frame from [pex_evppi_curve()]; its plot draws the
#'   EVPPI of the `n` parameters or groups with the largest at any threshold,
#'   and the EVPI dashed.
#' @param evsi A data frame from [pex_evsi()].
#' @param enbs A data frame from [pex_enbs()].
#' @param conv A data frame from [pex_convergence()].
#' @param replicate A `pex_replicate` object from [pex_replicate()].
#' @param horizon A data frame from [pex_horizon()].
#' @param comparison A data frame from [pex_compare_scenarios()] or
#'   [pex_compare_subgroups()] with one strategy.
#' @param outcome `"inmb"` (incremental net monetary benefit, the default),
#'   `"icer"` (scenarios and subgroups only), `"inc_cost"` or `"inc_qaly"`. For
#'   `pex_plot_replicate()`, the same against the comparator, with `"icer"`
#'   the default, or `"cost"`, `"qaly"` or `"ly"` of any strategy.
#' @param threshold A `pex_threshold` object from [pex_threshold()].
#' @param twoway A `pex_twoway` object from [pex_twoway()].
#' @param show For `pex_plot_twoway()`, the map: `"optimal"` (the optimal
#'   strategy, the default), `"inmb"` or `"probability"` (of `strategy`).
#' @param oneway A `pex_oneway` object from [pex_oneway()].
#' @param parameter For `pex_plot_oneway()`, the parameter whose net
#'   benefits to draw; by default the bars of every parameter.
#' @param impact A `pex_budget_impact` or `pex_budget_scenarios` object from
#'   [pex_budget_impact()].
#' @param currency Currency label for axis titles (for the budget impact,
#'   the model's by default).
#'
#' @return The plotted data, invisibly.
#' @name pex_plots
#'
#' @examples
#' m <- pex_example("hiv")
#' pex_plot_trace(pex_run(m))
#' pex_plot_survival(pex_run(pex_example("cancer_psm")))
#' psa <- pex_run_psa(m, n_sim = 300, seed = 1)
#' pex_plot_ce_plane(psa, "Combination")
#' pex_plot_ceac(pex_ceac(psa, seq(0, 20000, 500)))
NULL

#' @rdname pex_plots
#' @export
pex_plot_trace <- function(results, strategy = NULL) {
  if (!inherits(results, "pex_results")) {
    stop("'results' must be a pex_results object from pex_run().", call. = FALSE)
  }
  model <- results$model
  .pex_assert_not_tree(model, "pex_plot_trace", "a decision tree has no cohort trace")
  # A simulation's trace counts its patients in each value of the item that
  # holds their health state (D177).
  des <- model$type == "des"
  if (des && is.null(results$state_trace)) {
    stop("pex_plot_trace() is not available for patient-level simulations unless their ",
         "setting state_item names the item that holds each patient's health state (see ",
         "pex_settings()): set it and run the model again with pex_run().", call. = FALSE)
  }
  traces <- if (des) results$state_trace$shares else results$trace
  strategies <- if (is.null(strategy)) model$strategies$name else strategy
  bad <- setdiff(strategies, names(traces))
  if (length(bad) > 0L) {
    stop("pex_plot_trace(): unknown strategy ", .pex_q(bad[1L]), ".", call. = FALSE)
  }
  states <- if (des) colnames(traces[[1L]]) else model$states$name
  S <- length(states)
  time <- if (des) {
    results$state_trace$time
  } else {
    .pex_cycle_times(model$settings)
  }
  n <- length(strategies)
  nc <- if (n <= 3L) n else 2L
  nr <- ceiling(n / nc)
  op <- .pex_par()
  on.exit(graphics::par(op))
  lg <- .pex_legend_grid(states)
  op2 <- graphics::par(mfrow = c(nr, nc),
                       oma = c(if (S > 1L) 1.8 + 1.2 * lg$nrow else 0, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size, which mfrow
  # shrinks to 66% with three panels.
  if (nr == 1L) graphics::par(cex = 1)
  for (s in strategies) {
    tr <- traces[[s]]
    .pex_frame(range(time), c(0, 1), s, "Years",
               if (des) "Share of the patients" else "Share of the cohort", ypct = TRUE)
    for (j in seq_len(S)) {
      graphics::lines(time, tr[, j], col = .pex_series_col(j),
                      lty = .pex_series_lty(j), lwd = 2)
    }
    .pex_readout_panel(lapply(seq_len(S), \(j) list(name = states[j], x = time, y = tr[, j])),
                       \(x) paste("At", .pex_readout_n(x, "year", "years")), "percent", name = s)
  }
  if (S > 1L) {
    graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0),
                  new = TRUE)
    graphics::plot.new()
    .pex_legend(legend = states, col = .pex_series_col(seq_len(S)),
                lty = .pex_series_lty(seq_len(S)), lwd = 2, ncol = lg$ncol)
  }
  invisible(traces[strategies])
}

#' @rdname pex_plots
#' @export
pex_plot_survival <- function(results, strategy = NULL) {
  curves <- .pex_survival_curves(results, "pex_plot_survival")
  all_strategies <- results$model$strategies$name
  strategies <- if (is.null(strategy)) all_strategies else strategy
  bad <- setdiff(strategies, all_strategies)
  if (length(bad) > 0L) {
    stop("pex_plot_survival(): unknown strategy ", .pex_q(bad[1L]), ".", call. = FALSE)
  }
  k <- match(strategies, all_strategies)
  n <- length(strategies)
  # A simulation's step curves have times of their own (D168).
  des <- results$model$type == "des"
  time <- lapply(curves[strategies], `[[`, "time")
  labels <- names(curves[[1L]])[-1L]
  Q <- length(labels)
  ob <- .pex_observed(results$model)
  ob <- ob[is.na(ob$problem) & ob$strategy %in% strategies, , drop = FALSE]
  observed <- nrow(ob) > 0L
  nc <- if (Q <= 3L) Q else 2L
  op <- .pex_par()
  on.exit(graphics::par(op))
  lg <- .pex_legend_grid(c(strategies, if (observed) "Observed"))
  legend <- n > 1L || observed
  op2 <- graphics::par(mfrow = c(ceiling(Q / nc), nc),
                       oma = c(if (legend) 1.8 + 1.2 * lg$nrow else 0, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size, which mfrow
  # shrinks to 66% with three panels.
  if (Q <= nc) graphics::par(cex = 1)
  for (q in seq_len(Q)) {
    # With one strategy, its name goes in the title.
    main <- if (n == 1L) paste0(labels[q], ": ", strategies) else labels[q]
    .pex_frame(range(unlist(time), ob$time), c(0, 1), main, "Years",
               if (des) "Share of the patients" else "Share of the cohort", ypct = TRUE)
    for (i in seq_len(n)) {
      graphics::lines(time[[i]], curves[[strategies[i]]][[q + 1L]], type = if (des) "s" else "l",
                      col = .pex_series_col(k[i]), lty = .pex_series_lty(k[i]), lwd = 2)
    }
    # Points on top of every line.
    for (i in seq_len(n)) {
      at <- ob$q == q & ob$strategy == strategies[i]
      graphics::points(ob$time[at], ob$survival[at], col = .pex_series_col(k[i]), pch = 1)
    }
    .pex_readout_panel(lapply(seq_len(n), function(i) {
      list(name = strategies[i], x = time[[i]], y = curves[[strategies[i]]][[q + 1L]],
           step = des)
    }), \(x) paste("At", .pex_readout_n(x, "year", "years")), "percent", name = labels[q])
  }
  if (legend) {
    graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0),
                  new = TRUE)
    graphics::plot.new()
    if (observed) {
      # Not merged: legend() would draw the point on the line keys' space and
      # pull every label closer to the key before it.
      .pex_legend(legend = c(strategies, "Observed"),
                  col = c(.pex_series_col(k), .pex_ink[["secondary"]]),
                  lty = c(.pex_series_lty(k), NA), lwd = c(rep(2, n), NA),
                  pch = c(rep(NA, n), 1), merge = FALSE, ncol = lg$ncol)
    } else {
      .pex_legend(legend = strategies, col = .pex_series_col(k), lty = .pex_series_lty(k),
                  lwd = 2, ncol = lg$ncol)
    }
  }
  invisible(curves[strategies])
}

#' @rdname pex_plots
#' @export
pex_plot_tornado <- function(tornado, n = 15L, currency = NULL) {
  outcome <- attr(tornado, "outcome")
  if (is.null(outcome)) {
    stop("'tornado' must be a data frame from pex_tornado().", call. = FALSE)
  }
  d <- tornado[is.finite(tornado$low_result) | is.finite(tornado$high_result), ,
               drop = FALSE]
  d <- utils::head(d, n)
  k <- nrow(d)
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  natural <- attr(tornado, "natural")
  per <- if (identical(attr(tornado, "better"), "more")) " gained" else " avoided"
  xlab <- switch(outcome,
                 inmb = paste0("Incremental net monetary benefit", cur),
                 icer = paste0("ICER", cur, " per QALY"),
                 inc_cost = paste0("Incremental cost", cur),
                 inc_qaly = "Incremental QALYs",
                 inc_outcome = paste0("Difference in ", natural),
                 cost_per_outcome = paste0("Incremental cost", cur, " per ", natural, per))
  main <- paste0(attr(tornado, "intervention"), " versus ",
                 attr(tornado, "comparator"))
  # Parameters moved together have no single value (item 125).
  labels <- ifelse(is.na(d$low_value), paste0(d$parameter, " (together)"),
                   paste0(d$parameter, " (", .pex_num_label(d$low_value), " to ",
                          .pex_num_label(d$high_value), ")"))
  base <- if (nrow(tornado) > 0L) tornado$base_result[1L] else 0
  keys <- c("Parameter at its low value", "Parameter at its high value")
  lab_w <- if (k > 0L) max(graphics::strwidth(labels, units = "inches", cex = 0.85)) else 0
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, lab_w / graphics::par("csi") + 1.2, 3.5, 1.5))
  on.exit(graphics::par(op))
  vals <- c(base, d$low_result, d$high_result)
  xlim <- range(vals[is.finite(vals)])
  if (diff(xlim) == 0) xlim <- xlim + c(-1, 1) * max(1, abs(xlim[1L]) * 0.1)
  .pex_frame(xlim, c(0.5, max(k, 1) + 0.5), main, xlab, "", horizontal = TRUE)
  y <- rev(seq_len(k))
  half <- 0.17
  for (i in seq_len(k)) {
    if (is.finite(d$low_result[i])) {
      graphics::rect(base, y[i] + 0.02, d$low_result[i], y[i] + 0.02 + 2 * half,
                     col = .pex_palette()[1L], border = NA)
    }
    if (is.finite(d$high_result[i])) {
      graphics::rect(base, y[i] - 0.02 - 2 * half, d$high_result[i], y[i] - 0.02,
                     col = .pex_palette()[2L], border = NA)
    }
  }
  graphics::mtext(labels, side = 2, at = y, line = 0.5, las = 1, adj = 1,
                  cex = 0.85, col = .pex_ink[["primary"]])
  graphics::abline(v = base, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  graphics::mtext(paste("Base case", .pex_tick_labels(signif(base, 4))), side = 3,
                  at = base, line = 0.1, cex = 0.75, col = .pex_ink[["secondary"]])
  kind <- if (outcome %in% c("inc_qaly", "inc_outcome")) "qaly" else "money"
  .pex_readout_items(function(i) {
    at <- function(result, value, bound) {
      where <- if (is.na(value)) paste("the", bound, "values") else .pex_num_label(value, 6)
      paste(.pex_readout_value(result, kind), "at", where)
    }
    paste0(d$parameter[i], ": ", .pex_readout_outcomes[[outcome]], " ",
           at(d$low_result[i], d$low_value[i], "low"), " and ",
           at(d$high_result[i], d$high_value[i], "high"),
           " (base case ", .pex_readout_value(base, kind), ")")
  }, y = y)
  .pex_legend(legend = keys, fill = .pex_palette()[1:2], border = NA, ncol = lg$ncol)
  invisible(tornado)
}

#' @rdname pex_plots
#' @export
pex_plot_ce_plane <- function(psa, intervention, comparator = NULL, wtp = NULL) {
  .pex_assert_psa(psa)
  model <- psa$model
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  for (s in c(intervention, comparator)) {
    if (!s %in% psa$strategies) {
      stop("pex_plot_ce_plane(): unknown strategy ", .pex_q(s), ".", call. = FALSE)
    }
  }
  if (identical(intervention, comparator)) {
    stop("pex_plot_ce_plane(): the intervention must differ from the comparator.",
         call. = FALSE)
  }
  dq <- psa$qaly[, intervention] - psa$qaly[, comparator]
  dc <- psa$cost[, intervention] - psa$cost[, comparator]
  cur <- model$settings$currency
  xlim <- range(c(0, dq))
  ylim <- range(c(0, dc))
  if (diff(xlim) == 0) xlim <- c(-1, 1) * 0.01
  if (diff(ylim) == 0) ylim <- c(-1, 1)
  below <- .pex_pct(mean(wtp * dq - dc > 0), TRUE)
  keys <- c("PSA samples", "Mean", paste0("Threshold ", .pex_money(wtp, cur), " per QALY (",
                                          below, " of samples below)"))
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(xlim, ylim, paste(intervention, "versus", comparator),
             "Incremental QALYs", paste0("Incremental cost (", cur, ")"))
  graphics::abline(h = 0, v = 0, col = .pex_ink[["axis"]], lwd = 1)
  graphics::abline(a = 0, b = wtp, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  graphics::points(dq, dc, pch = 16, cex = 0.6,
                   col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.35))
  graphics::points(mean(dq), mean(dc), pch = 21, cex = 1.6, lwd = 2, col = "white",
                   bg = .pex_ink[["primary"]])
  # The share of samples in each quadrant that the plot shows, in its outer
  # corner (D201); none when every sample has the same effect.
  shares <- .pex_quadrant_shares(dq, dc)
  if (shares[["share_same_effect"]] < 1) {
    usr <- graphics::par("usr")
    right <- c(share_ne = TRUE, share_se = TRUE, share_sw = FALSE, share_nw = FALSE)
    top <- c(share_ne = TRUE, share_se = FALSE, share_sw = FALSE, share_nw = TRUE)
    for (q in names(right)) {
      shown <- (if (right[[q]]) xlim[2L] > 0 else xlim[1L] < 0) &&
        (if (top[[q]]) ylim[2L] > 0 else ylim[1L] < 0)
      if (!shown) next
      graphics::text(if (right[[q]]) usr[2L] - 0.015 * diff(usr[1:2]) else
                       usr[1L] + 0.015 * diff(usr[1:2]),
                     if (top[[q]]) usr[4L] - 0.03 * diff(usr[3:4]) else
                       usr[3L] + 0.03 * diff(usr[3:4]),
                     paste(.pex_pct(shares[[q]], TRUE), "of samples"),
                     adj = c(if (right[[q]]) 1 else 0, if (top[[q]]) 1 else 0), cex = 0.8,
                     col = .pex_ink[["secondary"]])
    }
  }
  # Read near a point only (D123): a sample's dot has a radius of about 0.04
  # inch and the mean's disc, drawn over them and read first, about 0.1 inch.
  values <- function(q, c) {
    paste0("incremental QALYs ", .pex_readout_value(q, "qaly"), "; incremental cost ",
           .pex_readout_value(c, "money"), "; INMB ", .pex_readout_value(wtp * q - c, "money"))
  }
  idle <- "Point at a sample or at the mean to read its values."
  .pex_readout_items(\(i) paste0("Sample ", i, ": ", values(dq[i], dc[i])), dq, dc,
                     radius = 0.15, idle = idle)
  .pex_readout_items(function(i) {
    paste0("Mean of ", .pex_readout_n(length(dq), "sample", "samples", 15), ": ",
           values(mean(dq), mean(dc)))
  }, mean(dq), mean(dc), radius = 0.12, idle = idle)
  .pex_legend(legend = keys,
              col = c(.pex_palette()[1L], .pex_ink[["primary"]], .pex_ink[["secondary"]]),
              pch = c(16, 16, NA), pt.cex = c(0.8, 1.5, 1), lty = c(NA, NA, 2),
              lwd = c(NA, NA, 1.5), ncol = lg$ncol)
  invisible(data.frame(inc_qaly = dq, inc_cost = dc))
}

#' @rdname pex_plots
#' @export
pex_plot_frontier <- function(results) {
  if (!inherits(results, "pex_results")) {
    stop("'results' must be a pex_results object from pex_run().", call. = FALSE)
  }
  s <- results$summary
  fr <- pex_icer(s$cost, s$qaly, s$strategy)
  on <- fr$status %in% c("reference", "frontier")
  few <- nrow(fr) <= length(.pex_palette())
  ink <- .pex_ink[["primary"]]
  col <- if (few) .pex_series_col(match(fr$strategy, s$strategy)) else rep(ink, nrow(fr))
  # One name per point (strategies with the same costs and QALYs, which
  # pex_icer() marks identical after the first, share it, in `group`), below
  # and right of the points on the frontier, which rises to the right with
  # nothing below it, and left of the others, which have the frontier to
  # their right.
  group <- vapply(seq_len(nrow(fr)), function(k) {
    which(fr$cost == fr$cost[k] & fr$effect == fr$effect[k])[1L]
  }, 1L)
  lead <- group == seq_along(group)
  first <- lead & (few | on)
  labels <- vapply(which(first), \(k) paste(fr$strategy[group == k], collapse = ", "), "")
  x <- fr$effect[first]
  y <- fr$cost[first]
  below <- on[first]
  line <- sum(on) > 1L
  open <- !all(on)
  keys <- c(if (line) "Efficiency frontier", "On the frontier",
            if (open) "Dominated or extendedly dominated")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  # Widen the axes until every name fits inside the plot (sizes in inches).
  gap <- 0.1
  w <- gap + graphics::strwidth(labels, units = "inches", cex = 0.8)
  h <- 0.05 + graphics::strheight("M", units = "inches", cex = 0.8)
  pin <- graphics::par("pin")
  xlim <- range(fr$effect) + c(-1, 1) * 0.06 * diff(range(fr$effect))
  ylim <- range(fr$cost) + c(-1, 1) * 0.06 * diff(range(fr$cost))
  for (i in 1:5) {
    ux <- diff(xlim) / pin[1L]
    xlim <- c(min(xlim[1L], x[!below] - w[!below] * ux), max(xlim[2L], x[below] + w[below] * ux))
    ylim[1L] <- min(ylim[1L], y[below] - h * diff(ylim) / pin[2L])
  }
  .pex_frame(xlim, ylim, "Efficiency frontier", "QALYs",
             paste0("Cost (", results$model$settings$currency, ")"))
  graphics::points(fr$effect[!on], fr$cost[!on], pch = 21, cex = 1.6, lwd = 2,
                   col = col[!on], bg = "white")
  if (line) graphics::lines(fr$effect[on], fr$cost[on], col = ink, lwd = 2)
  graphics::points(fr$effect[on], fr$cost[on], pch = 21, cex = 1.6, lwd = 2,
                   col = "white", bg = col[on])
  usr <- graphics::par("usr")
  ux <- diff(usr[1:2]) / pin[1L]
  uy <- diff(usr[3:4]) / pin[2L]
  graphics::text(x[below] + gap * ux, y[below] - 0.03 * uy, labels[below], adj = c(0, 1),
                 cex = 0.8, col = ink, xpd = NA)
  if (any(!below)) {
    graphics::text(x[!below] - gap * ux, y[!below], labels[!below], adj = c(1, 0.5),
                   cex = 0.8, col = ink, xpd = NA)
  }
  pos <- which(lead)
  .pex_readout_items(function(i) {
    k <- pos[i]
    note <- sub("\\.$", "", fr$note[k])
    status <- switch(fr$status[k],
                     reference = "lowest cost on the frontier",
                     frontier = paste("on the frontier, ICER",
                                      .pex_readout_value(fr$icer[k], "money"), "against",
                                      fr$compared_to[k]),
                     paste0(tolower(substr(note, 1L, 1L)), substring(note, 2L)))
    paste0(paste(fr$strategy[group == k], collapse = ", "), ": QALYs ",
           .pex_readout_value(fr$effect[k], "qaly"), "; cost ",
           .pex_readout_value(fr$cost[k], "money"), "; ", status)
  }, fr$effect[pos], fr$cost[pos])
  .pex_legend(legend = keys, col = c(if (line) ink, "white", if (open) ink),
              pch = c(if (line) NA, 21, if (open) 21),
              pt.bg = c(if (line) NA, ink, if (open) "white"),
              pt.cex = 1.5, pt.lwd = 2, lty = c(if (line) 1, NA, if (open) NA),
              lwd = c(if (line) 2, NA, if (open) NA), ncol = lg$ncol)
  invisible(fr)
}

#' @rdname pex_plots
#' @export
pex_plot_ceac <- function(ceac, currency = NULL) {
  if (!is.data.frame(ceac) || nrow(ceac) == 0L ||
      !all(c("wtp", "strategy", "prob", "optimal") %in% names(ceac))) {
    stop("'ceac' must be a data frame from pex_ceac().", call. = FALSE)
  }
  strategies <- unique(ceac$strategy)
  K <- length(strategies)
  keys <- c(strategies, "Optimal on average")
  lg <- .pex_legend_grid(keys)
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  # One panel of curves; the PSAs of every scenario or subgroup have one
  # each, on the same axes, each strategy in its own colour in all of them.
  panel <- function(d, main, name) {
    .pex_frame(range(ceac$wtp), c(0, 1), main, paste0("Willingness to pay per QALY", cur),
               "Probability cost-effective", ypct = TRUE)
    opt <- d[d$optimal, , drop = FALSE]
    opt <- opt[order(opt$wtp), , drop = FALSE]
    graphics::lines(opt$wtp, opt$prob, col = .pex_ink[["grid"]], lwd = 9)
    curves <- lapply(seq_len(K), function(k) {
      e <- d[d$strategy == strategies[k], , drop = FALSE]
      e <- e[order(e$wtp), , drop = FALSE]
      graphics::lines(e$wtp, e$prob, col = .pex_series_col(k), lty = .pex_series_lty(k),
                      lwd = 2)
      list(name = strategies[k], x = e$wtp, y = e$prob, mark = e$optimal)
    })
    .pex_readout_panel(curves, \(x) paste("At", .pex_wtp_label(x, currency), "per QALY"),
                       "percent", name = name, mark_text = "optimal on average")
  }
  legend <- function() {
    .pex_legend(legend = keys,
                col = c(.pex_series_col(seq_len(K)), .pex_ink[["grid"]]),
                lty = c(.pex_series_lty(seq_len(K)), 1), lwd = c(rep(2, K), 9),
                ncol = lg$ncol)
  }
  key <- intersect(c("scenario", "subgroup"), names(ceac))[1L]
  if (is.na(key)) {
    op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 4.5, 2.5, 1))
    on.exit(graphics::par(op))
    panel(ceac, "Cost-effectiveness acceptability curves", "")
    legend()
    return(invisible(ceac))
  }
  runs <- unique(ceac[[key]])
  Q <- length(runs)
  nc <- if (Q <= 3L) Q else 2L
  op <- .pex_par()
  on.exit(graphics::par(op))
  op2 <- graphics::par(mfrow = c(ceiling(Q / nc), nc), oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size, which mfrow
  # shrinks to 66% with three panels.
  if (Q <= nc) graphics::par(cex = 1)
  for (s in runs) panel(ceac[ceac[[key]] == s, , drop = FALSE], s, s)
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  legend()
  invisible(ceac)
}

#' @rdname pex_plots
#' @export
pex_plot_expected_loss <- function(loss, currency = NULL, log_y = TRUE) {
  if (!is.data.frame(loss) || nrow(loss) == 0L ||
      !all(c("wtp", "strategy", "loss", "optimal") %in% names(loss))) {
    stop("'loss' must be a data frame from pex_expected_loss().", call. = FALSE)
  }
  strategies <- unique(loss$strategy)
  wtp <- sort(unique(loss$wtp))
  K <- length(strategies)
  y <- loss$loss
  ylog <- log_y && any(y > 0)
  if (ylog) y[y <= 0] <- NA
  keys <- c(strategies, "Optimal on average (its loss is the EVPI)")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  per_person <- is.null(attr(loss, "population")) || attr(loss, "population") == 1
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  .pex_frame(range(wtp), if (ylog) range(y, na.rm = TRUE) else c(0, max(y, 1e-12)),
             paste0("Expected loss curves", if (ylog) " (log scale)"),
             paste0("Willingness to pay per QALY", cur),
             paste0(if (per_person) "Expected loss per person" else "Population expected loss",
                    cur),
             ylog = ylog)
  opt <- which(loss$optimal)
  opt <- opt[order(loss$wtp[opt])]
  graphics::lines(loss$wtp[opt], y[opt], col = .pex_ink[["grid"]], lwd = 9)
  for (k in seq_along(strategies)) {
    d <- which(loss$strategy == strategies[k])
    d <- d[order(loss$wtp[d])]
    graphics::lines(loss$wtp[d], y[d], col = .pex_series_col(k), lty = .pex_series_lty(k),
                    lwd = 2)
  }
  # Read as computed, also a loss of 0, which a log axis cannot draw.
  .pex_readout_panel(lapply(seq_along(strategies), function(k) {
    d <- which(loss$strategy == strategies[k])
    d <- d[order(loss$wtp[d])]
    list(name = strategies[k], x = loss$wtp[d], y = loss$loss[d], mark = loss$optimal[d])
  }), \(x) paste("At", .pex_wtp_label(x, currency), "per QALY"), "money",
  mark_text = "optimal on average")
  .pex_legend(legend = keys,
              col = c(.pex_series_col(seq_len(K)), .pex_ink[["grid"]]),
              lty = c(.pex_series_lty(seq_len(K)), 1), lwd = c(rep(2, K), 9),
              ncol = lg$ncol)
  invisible(loss)
}

#' @rdname pex_plots
#' @export
pex_plot_evpi <- function(evpi, currency = NULL) {
  if (!is.data.frame(evpi) || nrow(evpi) == 0L || !all(c("wtp", "evpi") %in% names(evpi))) {
    stop("'evpi' must be a data frame from pex_evpi().", call. = FALSE)
  }
  op <- .pex_par()
  on.exit(graphics::par(op))
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  per_person <- is.null(attr(evpi, "population")) || attr(evpi, "population") == 1
  ylim <- c(0, max(evpi$evpi, 1e-12))
  .pex_frame(range(evpi$wtp), ylim, "Expected value of perfect information",
             paste0("Willingness to pay per QALY", cur),
             paste0(if (per_person) "EVPI per person" else "Population EVPI", cur))
  graphics::polygon(c(evpi$wtp, rev(evpi$wtp)), c(evpi$evpi, rep(0, nrow(evpi))),
                    col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.1),
                    border = NA)
  graphics::lines(evpi$wtp, evpi$evpi, col = .pex_palette()[1L], lwd = 2)
  o <- order(evpi$wtp)
  .pex_readout_panel(list(list(name = if (per_person) "EVPI per person" else "Population EVPI",
                               x = evpi$wtp[o], y = evpi$evpi[o])),
                     \(x) paste("At", .pex_wtp_label(x, currency), "per QALY"), "money")
  invisible(evpi)
}

# A band from `lower` to `upper` over `x` in `col` at 15% opacity, as
# pex_plot_convergence() draws its interval, broken where a bound is missing;
# a value alone between gaps (or the only one) gets a bar.
.pex_se_band <- function(x, lower, upper, col) {
  fill <- grDevices::adjustcolor(col, alpha.f = 0.15)
  runs <- rle(is.finite(lower) & is.finite(upper))
  last <- cumsum(runs$lengths)
  for (r in which(runs$values)) {
    i <- (last[r] - runs$lengths[r] + 1L):last[r]
    if (length(i) == 1L) {
      graphics::segments(x[i], lower[i], x[i], upper[i], col = fill, lwd = 10, lend = "butt")
    } else {
      graphics::polygon(c(x[i], rev(x[i])), c(lower[i], rev(upper[i])), col = fill, border = NA)
    }
  }
}

#' @rdname pex_plots
#' @export
pex_plot_evppi <- function(evppi, n = 15L, currency = NULL) {
  evpi <- attr(evppi, "evpi")
  if (!is.data.frame(evppi) || is.null(evpi) ||
      !all(c("parameter", "evppi") %in% names(evppi))) {
    stop("'evppi' must be a data frame from pex_evppi().", call. = FALSE)
  }
  d <- utils::head(evppi, n)
  k <- nrow(d)
  # Groups of parameters get the second colour and a legend.
  group <- if (is.null(d$n_parameters)) rep(FALSE, k) else d$n_parameters > 1L
  keys <- c("One parameter", "Group of parameters")
  lg <- .pex_legend_grid(keys)
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  money <- if (is.null(currency)) .pex_num_label(attr(evppi, "wtp"), 6) else
    .pex_money(attr(evppi, "wtp"), currency)
  per_person <- is.null(attr(evppi, "population")) || attr(evppi, "population") == 1
  lab_w <- if (k > 0L) max(graphics::strwidth(d$parameter, units = "inches", cex = 0.85)) else 0
  op <- .pex_par(c(4.3 + if (any(group)) 1.2 * lg$nrow else 0,
                   lab_w / graphics::par("csi") + 1.2, 3.5, 1.5))
  on.exit(graphics::par(op))
  hi <- max(evpi, d$evppi)
  # Standard errors (D108): a line over 1.96 of them either side of each
  # EVPPI, not below 0, which the axis reaches.
  lower <- upper <- rep(NA_real_, k)
  if (!is.null(d[["se"]])) {
    lower <- pmax(0, d$evppi - 1.96 * d$se)
    upper <- d$evppi + 1.96 * d$se
  }
  top <- max(hi, upper, na.rm = TRUE)
  .pex_frame(c(0, if (top > 0) top else 1), c(0.5, max(k, 1) + 0.5),
             paste("EVPPI at", money, "per QALY"),
             paste0(if (per_person) "EVPPI per person" else "Population EVPPI", cur), "",
             horizontal = TRUE)
  if (k > 0L) {
    y <- rev(seq_len(k))
    graphics::rect(0, y - 0.32, d$evppi, y + 0.32,
                   col = ifelse(group, .pex_palette()[2L], .pex_palette()[1L]), border = NA)
    graphics::mtext(d$parameter, side = 2, at = y, line = 0.5, las = 1, adj = 1, cex = 0.85,
                    col = .pex_ink[["primary"]])
    ok <- is.finite(upper)
    ends <- c(lower[ok], upper[ok])
    graphics::segments(lower[ok], y[ok], upper[ok], y[ok], col = .pex_ink[["primary"]],
                       lwd = 1.5)
    graphics::segments(ends, rep(y[ok], 2L) - 0.12, ends, rep(y[ok], 2L) + 0.12,
                       col = .pex_ink[["primary"]], lwd = 1.5)
    .pex_readout_items(function(i) {
      se <- d[["se"]][i]
      paste0(d$parameter[i], if (group[i]) paste0(" (group of ", d$n_parameters[i], " parameters)"),
             ": ", if (per_person) "EVPPI per person " else "Population EVPPI ",
             .pex_readout_value(d$evppi[i], "money"),
             if (isTRUE(is.finite(se))) paste0(" (standard error ", .pex_readout_value(se, "money"),
                                               ")"))
    }, y = y)
  }
  if (hi > 0) {
    graphics::abline(v = evpi, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
    graphics::mtext(paste("EVPI", .pex_tick_labels(signif(evpi, 4))), side = 3, at = evpi,
                    line = 0.1, cex = 0.75, col = .pex_ink[["secondary"]])
  } else {
    graphics::text(mean(graphics::par("usr")[1:2]), (max(k, 1) + 1) / 2,
                   if (isTRUE(attr(evppi, "population") == 0)) {
                     "The population is 0, so every value is 0."
                   } else {
                     "The EVPI is 0: no decision uncertainty."
                   },
                   cex = 0.85, col = .pex_ink[["secondary"]])
  }
  if (any(group)) {
    .pex_legend(legend = keys, fill = .pex_palette()[1:2], border = NA, ncol = lg$ncol)
  }
  invisible(evppi)
}

#' @rdname pex_plots
#' @export
pex_plot_evppi_curve <- function(curve, n = 6L, currency = NULL) {
  evpi <- attr(curve, "evpi")
  if (!inherits(curve, "pex_evppi_curve") || is.null(evpi)) {
    stop("'curve' must be the result of pex_evppi_curve().", call. = FALSE)
  }
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  per_person <- is.null(attr(curve, "population")) || attr(curve, "population") == 1
  # The parameters with the largest EVPPI at any threshold.
  top <- tapply(curve$evppi, curve$parameter, max)
  keep <- names(sort(top, decreasing = TRUE))[seq_len(min(as.integer(n), length(top)))]
  lg <- .pex_legend_grid(c(keep, "EVPI"))
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(curve$wtp), c(0, max(evpi$evpi, curve$evppi, 1e-12)),
             "Expected value of partial perfect information",
             paste0("Willingness to pay per QALY", cur),
             paste0(if (per_person) "EVPPI per person" else "Population EVPPI", cur))
  graphics::lines(evpi$wtp, evpi$evpi, col = .pex_ink[["primary"]], lty = 2, lwd = 2)
  series <- lapply(seq_along(keep), function(k) {
    d <- curve[curve$parameter == keep[k], , drop = FALSE]
    d <- d[order(d$wtp), , drop = FALSE]
    graphics::lines(d$wtp, d$evppi, col = .pex_series_col(k), lty = .pex_series_lty(k), lwd = 2)
    list(name = keep[k], x = d$wtp, y = d$evppi)
  })
  .pex_readout_panel(c(series, list(list(name = "EVPI", x = evpi$wtp, y = evpi$evpi))),
                     \(x) paste("At", .pex_wtp_label(x, currency), "per QALY"), "money")
  .pex_legend(legend = c(keep, "EVPI"), col = c(.pex_series_col(seq_along(keep)),
                                                .pex_ink[["primary"]]),
              lty = c(.pex_series_lty(seq_along(keep)), 2), lwd = 2, ncol = lg$ncol)
  invisible(curve)
}

#' @rdname pex_plots
#' @export
pex_plot_evsi <- function(evsi, currency = NULL) {
  evppi <- attr(evsi, "evppi")
  if (!is.data.frame(evsi) || is.null(evppi) || !all(c("n", "evsi") %in% names(evsi))) {
    stop("'evsi' must be a data frame from pex_evsi().", call. = FALSE)
  }
  op <- .pex_par()
  on.exit(graphics::par(op))
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  money <- if (is.null(currency)) .pex_num_label(attr(evsi, "wtp"), 6) else
    .pex_money(attr(evsi, "wtp"), currency)
  per_person <- is.null(attr(evsi, "population")) || attr(evsi, "population") == 1
  d <- evsi[order(evsi$n), , drop = FALSE]
  hi <- max(evppi, d$evsi)
  # Standard errors (D108): a band over 1.96 of them either side of each
  # estimate, not below 0, which the axis reaches.
  se <- d[["se"]]
  upper <- if (!is.null(se)) d$evsi + 1.96 * se
  # Room above the EVPPI for its label.
  top <- max(1.1 * hi, upper, na.rm = TRUE)
  .pex_frame(range(d$n), c(0, if (top > 0) top else 1), paste("EVSI at", money, "per QALY"),
             if (isTRUE(.pex_study_groups(evsi) == 2)) "People per group" else
               "People in the study",
             paste0(if (per_person) "EVSI per person" else "Population EVSI", cur), xlog = TRUE)
  if (!is.null(se)) .pex_se_band(d$n, pmax(0, d$evsi - 1.96 * se), upper, .pex_palette()[1L])
  usr <- graphics::par("usr")
  if (evppi > 0) {
    graphics::abline(h = evppi, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
    graphics::text(10^usr[1L], evppi, paste("EVPPI", .pex_tick_labels(signif(evppi, 4))),
                   adj = c(-0.05, -0.5), cex = 0.75, col = .pex_ink[["secondary"]])
  } else {
    # Also when estimates of the EVSI are above 0, which true values cannot
    # be; near the top, above the highest point. A population of 0 makes
    # every value 0 whatever the decision.
    graphics::text(10^mean(usr[1:2]), usr[4L] - 0.05 * (usr[4L] - usr[3L]),
                   if (isTRUE(attr(evsi, "population") == 0)) {
                     "The population is 0, so every value is 0."
                   } else {
                     "The EVPPI is 0: a study cannot change the decision."
                   },
                   cex = 0.85, col = .pex_ink[["secondary"]])
  }
  graphics::lines(d$n, d$evsi, col = .pex_palette()[1L], lwd = 2)
  graphics::points(d$n, d$evsi, pch = 19, cex = 0.9, col = .pex_palette()[1L])
  people <- if (isTRUE(.pex_study_groups(evsi) == 2)) "per group" else "in the study"
  .pex_readout_panel(list(list(name = if (per_person) "EVSI per person" else "Population EVSI",
                               x = d$n, y = d$evsi)),
                     \(x) paste("With", .pex_readout_n(x, "person", "people", 15), people),
                     "money")
  invisible(evsi)
}

#' @rdname pex_plots
#' @export
pex_plot_enbs <- function(enbs, currency = NULL) {
  if (!.pex_is_enbs(enbs)) {
    stop("'enbs' must be a data frame from pex_enbs().", call. = FALSE)
  }
  # A smoothed ENBS (D213) is drawn as a line through the sizes, with the
  # ENBS of each size as points, and its best size is read off the line.
  curve <- attr(enbs, "smooth")
  keys <- c("Population EVSI", "Study cost", "ENBS", if (!is.null(curve)) "ENBS smoothed")
  pal <- .pex_palette()
  cols <- c(pal[2L], .pex_ink[["secondary"]], pal[1L], pal[1L])[seq_along(keys)]
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  money <- if (is.null(currency)) .pex_num_label(attr(enbs, "wtp"), 6) else
    .pex_money(attr(enbs, "wtp"), currency)
  d <- enbs[order(enbs$n), , drop = FALSE]
  # A band over 1.96 standard deviations either side of each ENBS, those of
  # uncertain costs (D109), or else 1.96 standard errors of the population
  # EVSI (D108); and one around the cost when it is uncertain, from 0 at the
  # lowest. The axis covers them.
  spread <- if (!is.null(d[["enbs_sd"]])) d$enbs_sd else d[["se"]]
  lower <- if (!is.null(spread)) d$enbs - 1.96 * spread
  upper <- if (!is.null(spread)) d$enbs + 1.96 * spread
  cost_sd <- d[["cost_sd"]]
  cost_lower <- if (!is.null(cost_sd)) pmax(0, d$cost - 1.96 * cost_sd)
  cost_upper <- if (!is.null(cost_sd)) d$cost + 1.96 * cost_sd
  if (!is.null(curve)) {
    along <- exp(seq(log(min(d$n)), log(max(d$n)), length.out = 200L))
    smoothed <- .pex_enbs_smooth_at(curve, along)
  }
  .pex_frame(range(d$n),
             range(d$evsi, d$cost, d$enbs, 0, lower, upper, cost_upper,
                   if (!is.null(curve)) smoothed, finite = TRUE),
             paste("ENBS at", money, "per QALY"),
             if (.pex_study_groups(enbs) > 1) "People per group" else "People in the study",
             paste0("Value and cost for the population", cur), xlog = TRUE)
  if (!is.null(cost_sd)) .pex_se_band(d$n, cost_lower, cost_upper, cols[2L])
  if (!is.null(spread)) .pex_se_band(d$n, lower, upper, cols[3L])
  graphics::abline(h = 0, col = .pex_ink[["axis"]])
  graphics::lines(d$n, d$evsi, col = cols[1L], lwd = 2)
  graphics::lines(d$n, d$cost, col = cols[2L], lty = 2, lwd = 1.5)
  if (is.null(curve)) {
    graphics::lines(d$n, d$enbs, col = cols[3L], lwd = 2)
  } else {
    graphics::lines(along, smoothed, col = cols[4L], lwd = 2)
  }
  graphics::points(d$n, d$enbs, pch = 19, cex = 0.9, col = cols[3L])
  # The best size, when it is worth its cost: circled, with its label in the
  # top margin, clear of the lines, above a dotted guide.
  best <- if (is.null(curve)) .pex_enbs_best(d$n, d$enbs) else .pex_enbs_smooth_best(curve, d$n)
  if (best$enbs > 0) {
    graphics::points(best$n, best$enbs, pch = 1, cex = 2.2, lwd = 1.5,
                     col = .pex_ink[["primary"]])
    graphics::segments(best$n, best$enbs, best$n, graphics::par("usr")[4L], lty = 3,
                       col = .pex_ink[["secondary"]])
    graphics::mtext(paste("Best:", .pex_report_num(best$n)), side = 3, at = best$n,
                    line = 0.1, cex = 0.75, col = .pex_ink[["primary"]])
  }
  if (is.null(curve)) {
    .pex_legend(legend = keys, col = cols, lty = c(1, 2, 1), lwd = c(2, 1.5, 2), ncol = lg$ncol)
  } else {
    .pex_legend(legend = keys, col = cols, lty = c(1, 2, 0, 1), lwd = c(2, 1.5, 2, 2),
                pch = c(NA, NA, 19, NA), ncol = lg$ncol)
  }
  people <- if (.pex_study_groups(enbs) > 1) "per group" else "in the study"
  .pex_readout_panel(c(list(list(name = keys[1L], x = d$n, y = d$evsi),
                            list(name = keys[2L], x = d$n, y = d$cost),
                            list(name = keys[3L], x = d$n, y = d$enbs)),
                       if (!is.null(curve)) list(list(name = keys[4L], x = along, y = smoothed))),
                     \(x) paste("With", .pex_readout_n(x, "person", "people", 15), people),
                     "money")
  invisible(enbs)
}

#' @rdname pex_plots
#' @export
pex_plot_convergence <- function(conv, currency = NULL) {
  strategies <- attr(conv, "strategies")
  if (!is.data.frame(conv) || is.null(strategies) ||
      !all(c("n", "strategy", "inmb", "lower", "upper") %in% names(conv))) {
    stop("'conv' must be a data frame from pex_convergence().", call. = FALSE)
  }
  shown <- intersect(strategies, conv$strategy)
  k <- match(shown, strategies)
  lg <- if (length(shown) > 1L) .pex_legend_grid(shown) else list(nrow = 0L, ncol = 1L)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  money <- if (is.null(currency)) .pex_num_label(attr(conv, "wtp"), 6) else
    .pex_money(attr(conv, "wtp"), currency)
  main <- paste(if (length(shown) == 1L) paste(shown, "versus") else "Mean INMB against",
                attr(conv, "comparator"), "at", money, "per QALY")
  n_max <- max(conv$n, 1)
  # The interval of the first samples is wide: the vertical axis covers the
  # last 95% of the samples, and the bands are clipped to the plot.
  late <- conv$n >= max(2, ceiling(0.05 * n_max))
  y <- c(conv$inmb[late], conv$lower[late], conv$upper[late])
  if (!any(is.finite(y))) y <- conv$inmb
  ylim <- if (any(is.finite(y))) range(y, na.rm = TRUE) else c(-1, 1)
  .pex_frame(c(1, n_max), ylim, main, "Number of samples", paste0("Mean INMB", cur))
  if (length(shown) == 0L) {
    graphics::text(mean(graphics::par("usr")[1:2]), mean(ylim),
                   "Add a second strategy to compare.", cex = 0.85,
                   col = .pex_ink[["secondary"]])
    return(invisible(conv))
  }
  if (ylim[1L] < 0 && ylim[2L] > 0) graphics::abline(h = 0, col = .pex_ink[["axis"]])
  for (j in seq_along(shown)) {
    d <- conv[conv$strategy == shown[j], , drop = FALSE]
    ok <- !is.na(d$lower)
    if (any(ok)) {
      graphics::polygon(c(d$n[ok], rev(d$n[ok])), c(d$lower[ok], rev(d$upper[ok])),
                        col = grDevices::adjustcolor(.pex_series_col(k[j]), alpha.f = 0.15),
                        border = NA)
    }
    graphics::lines(d$n, d$inmb, col = .pex_series_col(k[j]), lty = .pex_series_lty(k[j]),
                    lwd = 2)
  }
  .pex_readout_panel(lapply(seq_along(shown), function(j) {
    d <- conv[conv$strategy == shown[j], , drop = FALSE]
    list(name = shown[j], x = d$n, y = d$inmb)
  }), \(x) paste("After", .pex_readout_n(x, "sample", "samples", 15)), "money")
  if (length(shown) > 1L) {
    .pex_legend(legend = shown, col = .pex_series_col(k), lty = .pex_series_lty(k),
                lwd = 2, ncol = lg$ncol)
  }
  invisible(conv)
}

#' @rdname pex_plots
#' @export
pex_plot_replicate <- function(replicate, outcome = "icer", strategy = NULL, comparator = NULL,
                               wtp = NULL) {
  fn <- "pex_plot_replicate"
  if (!inherits(replicate, "pex_replicate")) {
    stop(fn, "(): 'replicate' must be the result of pex_replicate().", call. = FALSE)
  }
  labels <- c(icer = "ICER", inmb = "INMB", inc_cost = "Incremental cost",
              inc_qaly = "Incremental QALYs", cost = "Cost", qaly = "QALYs", ly = "Life years")
  if (!is.character(outcome) || length(outcome) != 1L || !outcome %in% names(labels)) {
    stop(fn, "(): the outcome must be one of ",
         paste0("\"", names(labels), "\"", collapse = ", "), ".", call. = FALSE)
  }
  model <- replicate$model
  st <- model$settings
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  strategy <- strategy %||% c(setdiff(strategies, comparator), comparator)[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  versus <- outcome %in% c("icer", "inmb", "inc_cost", "inc_qaly")
  if (versus && strategy == comparator) {
    what <- c(icer = "ICER", inmb = "INMB", inc_cost = "incremental cost",
              inc_qaly = "incremental QALYs")[[outcome]]
    stop(fn, "(): the ", what, " of a strategy is against the comparator, ", comparator,
         ": choose another strategy, or its cost, QALYs or life years.", call. = FALSE)
  }
  wtp <- wtp %||% st$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp)) {
    stop(fn, "(): 'wtp' must be one number.", call. = FALSE)
  }
  runs <- replicate$runs
  rows <- runs$strategy == strategy
  out <- data.frame(patients = runs$patients[rows], run = runs$run[rows],
                    value = .pex_replicate_values(runs, outcome, strategy, comparator, wtp))
  # The mean, SD and CV of each number of patients, as summary() gives them.
  s <- summary(replicate, comparator = comparator, wtp = wtp)
  s <- s[s$strategy == strategy & s$measure == outcome, , drop = FALSE]
  patients <- replicate$patients
  groups <- seq_along(patients)
  cur <- if (nzchar(st$currency)) paste0(" (", st$currency, ")") else ""
  ylab <- switch(outcome,
                 icer = if (nzchar(st$currency)) paste0("ICER (", st$currency, " per QALY)") else
                   "ICER (per QALY)",
                 qaly = , inc_qaly = , ly = paste(labels[[outcome]], "per patient"),
                 paste0(labels[[outcome]], " per patient", cur))
  main <- paste0(labels[[outcome]], " of ", strategy,
                 if (versus) paste(" versus", comparator),
                 if (outcome == "inmb") paste(" at", .pex_money(wtp, st$currency), "per QALY"))
  ok <- is.finite(out$value)
  y <- c(out$value, s$mean - s$sd, s$mean + s$sd)
  y <- y[is.finite(y)]
  # Room at the top for the coefficients of variation.
  ylim <- if (length(y) > 0L) .pex_widen(range(y)) else c(-1, 1)
  ylim[2L] <- ylim[2L] + 0.12 * diff(ylim)
  op <- .pex_par(c(4.3, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(c(0.5, length(patients) + 0.5), ylim, main, "Patients per run", ylab,
             xat = groups, xlabels = format(patients, big.mark = ",", trim = TRUE))
  usr <- graphics::par("usr")
  if (!any(ok)) {
    graphics::text(mean(usr[1:2]), mean(usr[3:4]),
                   "Not defined in any run: both strategies have the same QALYs.", cex = 0.85,
                   col = .pex_ink[["secondary"]])
    return(invisible(out))
  }
  if (ylim[1L] < 0 && ylim[2L] > 0) graphics::abline(h = 0, col = .pex_ink[["axis"]])
  # Each group's runs spread over half its width, in the order of the runs.
  x <- match(out$patients, patients) + 0.5 * ((out$run - 1) / (replicate$n - 1) - 0.5)
  col <- .pex_series_col(match(strategy, strategies))
  graphics::points(x[ok], out$value[ok], pch = 21, cex = 1.4, col = "white",
                   bg = grDevices::adjustcolor(col, alpha.f = 0.75))
  ink <- .pex_ink[["primary"]]
  m <- is.finite(s$mean)
  graphics::segments(groups[m] - 0.32, s$mean[m], groups[m] + 0.32, s$mean[m], col = ink,
                     lwd = 2)
  m <- m & is.finite(s$sd) & s$sd > 0
  if (any(m)) {
    graphics::arrows(groups[m], s$mean[m] - s$sd[m], groups[m], s$mean[m] + s$sd[m],
                     angle = 90, code = 3, length = 0.04, col = ink, lwd = 2)
  }
  cv <- ifelse(is.na(s$cv), "-", paste0(.pex_fmt(s$cv, 1), "%"))
  graphics::text(groups, usr[4L], paste("CV", cv), adj = c(0.5, 1.3), cex = 0.8,
                 col = .pex_ink[["secondary"]])
  kind <- if (outcome %in% c("qaly", "inc_qaly", "ly")) "qaly" else "money"
  .pex_readout_items(function(i) {
    paste0(.pex_readout_n(patients[i], "patient", "patients", 15), " per run (",
           .pex_readout_n(replicate$n, "run", "runs", 15), "): mean ",
           .pex_readout_value(s$mean[i], kind), "; SD ", .pex_readout_value(s$sd[i], kind),
           "; CV ", .pex_readout_value(s$cv[i] / 100, "percent"))
  }, x = groups)
  invisible(out)
}

#' @rdname pex_plots
#' @export
pex_plot_horizon <- function(horizon, outcome = c("inmb", "inc_cost", "inc_qaly"),
                             currency = NULL) {
  outcome <- match.arg(outcome)
  strategies <- attr(horizon, "strategies")
  if (!is.data.frame(horizon) || is.null(strategies) ||
      !all(c("years", "strategy", "inmb", "inc_cost", "inc_qaly") %in% names(horizon))) {
    stop("'horizon' must be a data frame from pex_horizon().", call. = FALSE)
  }
  comparator <- attr(horizon, "comparator")
  shown <- setdiff(strategies, comparator)
  k <- match(shown, strategies)
  lg <- if (length(shown) > 1L) .pex_legend_grid(shown) else list(nrow = 0L, ncol = 1L)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  ylab <- switch(outcome, inmb = paste0("INMB", cur),
                 inc_cost = paste0("Incremental cost", cur), inc_qaly = "Incremental QALYs")
  at_wtp <- ""
  if (outcome == "inmb") {
    money <- if (is.null(currency)) .pex_num_label(attr(horizon, "wtp"), 6) else
      .pex_money(attr(horizon, "wtp"), currency)
    at_wtp <- paste(" at", money, "per QALY")
  }
  main <- paste0(if (length(shown) == 1L) paste(shown, "versus ") else "Compared with ",
                 comparator, at_wtp)
  rows <- horizon$strategy %in% shown
  # The vertical axis always includes 0, so the horizon where a strategy
  # starts to pay off is where its line crosses the zero line.
  ylim <- range(0, horizon[[outcome]][rows])
  .pex_frame(range(0, horizon$years), ylim, main, "Time horizon (years)", ylab)
  if (length(shown) == 0L) {
    graphics::text(mean(graphics::par("usr")[1:2]), mean(graphics::par("usr")[3:4]),
                   "Add a second strategy to compare.", cex = 0.85,
                   col = .pex_ink[["secondary"]])
    return(invisible(horizon))
  }
  graphics::abline(h = 0, col = .pex_ink[["axis"]])
  for (j in seq_along(shown)) {
    d <- horizon[horizon$strategy == shown[j], , drop = FALSE]
    graphics::lines(d$years, d[[outcome]], type = if (nrow(d) == 1L) "p" else "l",
                    pch = 16, col = .pex_series_col(k[j]), lty = .pex_series_lty(k[j]),
                    lwd = 2)
  }
  .pex_readout_panel(lapply(seq_along(shown), function(j) {
    d <- horizon[horizon$strategy == shown[j], , drop = FALSE]
    list(name = shown[j], x = d$years, y = d[[outcome]])
  }), \(x) paste("Over", .pex_readout_n(x, "year", "years")),
  if (outcome == "inc_qaly") "qaly" else "money")
  if (length(shown) > 1L) {
    .pex_legend(legend = shown, col = .pex_series_col(k), lty = .pex_series_lty(k),
                lwd = 2, ncol = lg$ncol)
  }
  invisible(horizon)
}

# The axis title of an incremental outcome.
.pex_outcome_label <- function(outcome, currency) {
  cur <- if (is.null(currency)) "" else paste0(" (", currency, ")")
  switch(outcome,
         inmb = paste0("Incremental net monetary benefit", cur),
         icer = paste0("ICER", cur, " per QALY"),
         inc_cost = paste0("Incremental cost", cur),
         inc_qaly = "Incremental QALYs")
}

.pex_readout_outcomes <- c(inmb = "INMB", icer = "ICER", inc_cost = "incremental cost",
                           inc_qaly = "incremental QALYs")

# One horizontal bar per row of a comparison of one strategy, drawn from
# zero and labelled with `labels`; the reference row (the base case of
# scenarios, the population of subgroups) is grey and marked by a dashed line
# named `reference`. The line under the plot (D123) reads a row with its
# `share` of the population after its label, unless it is "".
.pex_outcome_bars <- function(d, labels, is_ref, reference, outcome, currency, share = NULL) {
  v <- d[[outcome]]
  ok <- is.finite(v)
  # A row without a bar names its quadrant, and an ICER of a strategy that is
  # less costly and less effective is a saving per QALY lost, not a cost per
  # QALY gained.
  note <- ifelse(ok, "", sub(" \\(.*", "", d$quadrant))
  if (outcome == "icer") {
    note[ok & d$quadrant == "less costly, less effective"] <- "saving per QALY lost"
  }
  kind <- if (outcome == "inc_qaly") "qaly" else "money"
  text <- function(i) {
    paste0(labels[i], if (!is.null(share) && nzchar(share[i])) {
      paste0(" (", share[i], " of the population)")
    }, ": ", .pex_readout_outcomes[[outcome]], " ", .pex_readout_value(v[i], kind),
    if (nzchar(note[i])) paste0(" (", note[i], ")"))
  }
  .pex_bars(v, labels, is_ref, reference, note, paste0(d$strategy[1L], " versus ",
                                                       d$comparator[1L]),
            .pex_outcome_label(outcome, currency), text)
}

# Horizontal bars of the values `v`, labelled `labels`, with the reference's
# (`is_ref`) in grey and a dashed line named `reference` at its value; a
# `note` is written after its bar, or at 0 for a value that is not finite. The
# line under the plot reads a bar's row with `text`, a function of its index.
.pex_bars <- function(v, labels, is_ref, reference, note, main, xlab, text) {
  k <- length(v)
  ok <- is.finite(v)
  lab_w <- max(graphics::strwidth(labels, units = "inches", cex = 0.85))
  op <- .pex_par(c(4.3, lab_w / graphics::par("csi") + 1.2, 3.5, 1.5))
  on.exit(graphics::par(op))
  xlim <- range(0, v[ok])
  # A note goes after its bar, or at 0 when there is none: widen the axis so
  # that the notes stay inside the plot, also when every bar is below 0.
  at <- ifelse(ok, v, 0)
  noted <- note != ""
  if (any(noted)) {
    f <- max(graphics::strwidth(note[noted], units = "inches", cex = 0.75)) /
      graphics::par("pin")[1L] + 0.02
    xlim[2L] <- max(xlim[2L], xlim[1L] + (max(at[noted]) - xlim[1L]) / (1 - min(f, 0.5)))
  }
  .pex_frame(xlim, c(0.5, k + 0.5), main, xlab, "", horizontal = TRUE)
  y <- rev(seq_len(k))
  graphics::abline(v = 0, col = .pex_ink[["axis"]], lwd = 1)
  graphics::rect(0, y[ok] - 0.32, v[ok], y[ok] + 0.32, border = NA,
                 col = ifelse(is_ref[ok], .pex_ink[["secondary"]], .pex_palette()[1L]))
  if (any(noted)) {
    graphics::text(at[noted], y[noted], note[noted], pos = 4, cex = 0.75,
                   col = .pex_ink[["secondary"]])
  }
  graphics::mtext(labels, side = 2, at = y, line = 0.5, las = 1, adj = 1, cex = 0.85,
                  col = .pex_ink[["primary"]])
  ref <- v[is_ref]
  if (length(ref) == 1L && is.finite(ref)) {
    graphics::abline(v = ref, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
    graphics::mtext(paste(reference, .pex_tick_labels(signif(ref, 4))), side = 3,
                    at = ref, line = 0.1, cex = 0.75, col = .pex_ink[["secondary"]])
  }
  .pex_readout_items(text, y = y)
}

#' @rdname pex_plots
#' @export
pex_plot_scenarios <- function(comparison, outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
                               currency = NULL) {
  outcome <- match.arg(outcome)
  if (!is.data.frame(comparison) ||
      !all(c("scenario", "strategy", "comparator", "quadrant", "inmb_change") %in%
           names(comparison))) {
    stop("'comparison' must be a data frame from pex_compare_scenarios().", call. = FALSE)
  }
  if (length(unique(comparison$strategy)) != 1L) {
    stop("pex_plot_scenarios() shows one strategy: choose it with the 'intervention' ",
         "argument of pex_compare_scenarios().", call. = FALSE)
  }
  .pex_outcome_bars(comparison, comparison$scenario, comparison$scenario == .pex_base_label,
                    "Base case", outcome, currency)
  invisible(comparison)
}

#' @rdname pex_plots
#' @export
pex_plot_subgroups <- function(comparison, outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
                               currency = NULL) {
  outcome <- match.arg(outcome)
  if (!is.data.frame(comparison) ||
      !all(c("subgroup", "weight", "strategy", "comparator", "quadrant", outcome) %in%
           names(comparison))) {
    stop("'comparison' must be a data frame from pex_compare_subgroups().", call. = FALSE)
  }
  if (length(unique(comparison$strategy)) != 1L) {
    stop("pex_plot_subgroups() shows one strategy: choose it with the 'intervention' ",
         "argument of pex_compare_subgroups().", call. = FALSE)
  }
  # The population is the reference; the base case stays in the table.
  d <- comparison[comparison$subgroup != .pex_base_label, , drop = FALSE]
  is_pop <- d$subgroup == .pex_population_label
  if (sum(!is_pop) <= 30L) {
    .pex_outcome_bars(d, d$subgroup, is_pop, "Population", outcome, currency,
                      share = ifelse(is_pop, "", .pex_share(d$weight)))
    return(invisible(comparison))
  }
  # Above 30 subgroups the bars could not be labelled: the share of the
  # population in each range of the outcome, and the population's value. An
  # ICER is shown only where it is a cost per QALY gained.
  v <- d[[outcome]]
  gained <- if (outcome == "icer") d$quadrant == "more costly, more effective" else TRUE
  shown <- is.finite(v) & gained
  pop <- v[is_pop]
  has_pop <- length(pop) == 1L
  pop_shown <- has_pop && shown[is_pop]
  shown <- shown & !is_pop
  vals <- c(v[shown], if (pop_shown) pop)
  breaks <- pretty(.pex_widen(range(if (length(vals) > 0L) vals else 0)), n = 12)
  bin <- findInterval(v[shown], breaks, rightmost.closed = TRUE, all.inside = TRUE)
  share <- vapply(seq_len(length(breaks) - 1L), \(b) sum(d$weight[shown][bin == b]),
                  numeric(1))
  left_out <- !shown & !is_pop
  op <- .pex_par(c(4.3 + if (any(left_out)) 1.2 else 0, 4.5, 3.5, 1.5))
  on.exit(graphics::par(op))
  .pex_frame(range(breaks), c(0, max(share, 0.01)), "", .pex_outcome_label(outcome, currency),
             "Share of the population", ypct = TRUE)
  graphics::title(main = paste0(d$strategy[1L], " versus ", d$comparator[1L]), adj = 0,
                  line = 1.5)
  # White borders leave a gap between neighbouring bars.
  graphics::rect(breaks[-length(breaks)], 0, breaks[-1L], share, border = "white", lwd = 2,
                 col = .pex_palette()[1L])
  count <- tabulate(bin, length(share))
  name <- .pex_readout_outcomes[[outcome]]
  .pex_readout_items(function(i) {
    paste0(toupper(substr(name, 1L, 1L)), substring(name, 2L), " from ",
           .pex_num_label(breaks[i], 6), " to ", .pex_num_label(breaks[i + 1L], 6), ": ",
           if (count[i] == 0L) "no subgroups" else {
             paste0(count[i], if (count[i] == 1L) " subgroup, " else " subgroups, ",
                    .pex_share(share[i]), " of the population")
           })
  }, x = (breaks[-1L] + breaks[-length(breaks)]) / 2)
  if (pop_shown) {
    graphics::abline(v = pop, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
    graphics::mtext(paste("Population", .pex_tick_labels(signif(pop, 4))), side = 3, at = pop,
                    line = 0.1, cex = 0.75, col = .pex_ink[["secondary"]])
  } else if (has_pop) {
    pop_note <- if (is.finite(pop) && d$quadrant[is_pop] == "less costly, less effective")
      paste(.pex_tick_labels(signif(pop, 4)), "saving per QALY lost") else
        sub(" \\(.*", "", d$quadrant[is_pop])
    graphics::mtext(paste0("Population: ", pop_note), side = 3, line = 0.1, adj = 0,
                    cex = 0.75, col = .pex_ink[["secondary"]])
  }
  if (any(left_out)) {
    graphics::mtext(paste0("Not shown: ", sum(left_out), " subgroup",
                           if (sum(left_out) != 1L) "s", " whose ICER is not a cost per ",
                           "QALY gained (", .pex_share(sum(d$weight[left_out])),
                           " of the population)"),
                    side = 1, line = 4.2, adj = 0, cex = 0.75, col = .pex_ink[["secondary"]])
  }
  invisible(comparison)
}

#' @rdname pex_plots
#' @export
pex_plot_threshold <- function(threshold) {
  if (!inherits(threshold, "pex_threshold")) {
    stop("'threshold' must be the result of pex_threshold().", call. = FALSE)
  }
  d <- threshold$curve
  th <- threshold$thresholds
  base <- threshold$base
  cur <- threshold$model$settings$currency
  base_shown <- base$value >= threshold$range[1L] && base$value <= threshold$range[2L]
  th_label <- if (length(th) > 0L) {
    paste0(if (length(th) == 1L) "Threshold (" else "Thresholds (",
           paste(.pex_tick_labels(signif(th, 4)), collapse = ", "), ")")
  } else {
    ""
  }
  keep <- c(TRUE, base_shown, length(th) > 0L)
  keys <- c("Net monetary benefit",
            paste0("Base case (", .pex_tick_labels(signif(base$value, 4)), ")"),
            th_label)[keep]
  # The curve alone needs no legend: the axis title names it.
  lg <- if (length(keys) > 1L) .pex_legend_grid(keys) else list(nrow = 0L)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(threshold$range, range(0, d$inmb, if (base_shown) base$inmb),
             paste0(threshold$intervention, " versus ", threshold$comparator, " at ",
                    .pex_money(threshold$wtp, cur), " per QALY"),
             threshold$parameter, paste0("Incremental net monetary benefit (", cur, ")"))
  graphics::abline(h = 0, col = .pex_ink[["secondary"]], lwd = 1)
  if (length(th) > 0L) {
    graphics::abline(v = th, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  }
  graphics::lines(d$value, d$inmb, col = .pex_palette()[1L], lwd = 2)
  if (base_shown) {
    graphics::points(base$value, base$inmb, pch = 21, cex = 1.6, lwd = 2, col = "white",
                     bg = .pex_ink[["primary"]])
  }
  .pex_readout_panel(list(list(name = "INMB", x = d$value, y = d$inmb)),
                     \(x) paste0("When ", threshold$parameter, " is ", .pex_num_label(x, 4)),
                     "money")
  if (length(keys) > 1L) {
    .pex_legend(legend = keys,
                col = c(.pex_palette()[1L], .pex_ink[["primary"]], .pex_ink[["secondary"]])[keep],
                pch = c(NA, 16, NA)[keep], pt.cex = c(1, 1.5, 1)[keep],
                lty = c(1, NA, 2)[keep], lwd = c(2, NA, 1.5)[keep], ncol = lg$ncol)
  }
  invisible(threshold)
}

#' @rdname pex_plots
#' @export
pex_plot_twoway <- function(twoway, show = c("optimal", "inmb", "probability"),
                            strategy = NULL) {
  if (!inherits(twoway, "pex_twoway")) {
    stop("'twoway' must be the result of pex_twoway().", call. = FALSE)
  }
  show <- match.arg(show)
  tw <- twoway
  strategies <- tw$model$strategies$name
  K <- length(strategies)
  psa <- isTRUE(tw$n_sim > 0L)
  if (show == "probability" && !psa) {
    stop("pex_plot_twoway(): the map of the probability of being cost-effective needs a ",
         "two-way PSA: run pex_twoway() with 'n_sim' samples.", call. = FALSE)
  }
  comp <- .pex_comparator(tw$model)
  if (show != "optimal") {
    strategy <- strategy %||% setdiff(strategies, comp)[1L]
    .pex_assert_strategy(strategy, strategies, "pex_plot_twoway", "strategy")
    if (show == "inmb" && strategy == comp) {
      stop("pex_plot_twoway(): the strategy must differ from the comparator ('", comp, "').",
           call. = FALSE)
    }
  }
  ink <- .pex_ink[["primary"]]
  money <- .pex_money(tw$wtp, tw$model$settings$currency)
  # Colours mixed with white: weight w of the colour, both recycled.
  mix <- function(col, w) {
    n <- max(length(col), length(w))
    rgb01 <- grDevices::col2rgb(rep_len(col, n)) / 255
    grDevices::rgb(t(1 - (1 - rgb01) * rep(rep_len(w, n), each = 3L)))
  }
  # Each strategy's net benefit on a finer grid of m x m points, interpolated
  # bilinearly between the model's grid values: Ax %*% N %*% t(Ay).
  m <- 201L
  fine_axis <- function(v) {
    at <- seq(v[1L], v[length(v)], length.out = m)
    i <- findInterval(at, v, rightmost.closed = TRUE, all.inside = TRUE)
    w <- (at - v[i]) / (v[i + 1L] - v[i])
    A <- matrix(0, m, length(v))
    A[cbind(seq_len(m), i)] <- 1 - w
    A[cbind(seq_len(m), i + 1L)] <- w
    list(at = at, A = A)
  }
  fx <- fine_axis(tw$x_values)
  fy <- fine_axis(tw$y_values)
  nmb <- tw$wtp * tw$qaly - tw$cost
  nx <- length(tw$x_values)
  fine_of <- function(v) fx$A %*% matrix(v, nx) %*% t(fy$A)
  base_shown <- tw$base$x >= tw$x_values[1L] && tw$base$x <= tw$x_values[nx] &&
    tw$base$y >= tw$y_values[1L] && tw$base$y <= tw$y_values[length(tw$y_values)]
  if (show != "optimal") {
    return(invisible(.pex_plot_twoway_bands(tw, show, strategy, comp, fx, fy,
                                            fine_of, nmb, mix, money, base_shown)))
  }
  fine <- vapply(seq_len(K), \(k) fine_of(nmb[, k]), matrix(0, m, m))
  best <- matrix(.pex_nmb_best(matrix(fine, m * m, K)), m, m)
  shown <- sort(unique(c(best)))
  # Opaque tints of the strategies' colours, so they read as areas.
  tint <- mix(.pex_series_col(seq_len(K)), 0.45)
  keys <- c(strategies[shown], if (base_shown) "Base case")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  op2 <- graphics::par(xaxs = "i", yaxs = "i")
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  .pex_frame(range(tw$x_values), range(tw$y_values),
             paste(if (psa) "Strategy with the highest expected net benefit at" else
                     "Optimal strategy at", money, "per QALY"), tw$x, tw$y)
  graphics::image(fx$at, fy$at, best, col = tint, breaks = seq(0.5, K + 0.5),
                  useRaster = TRUE, add = TRUE)
  # Where the optimal strategy changes: each strategy's net benefit minus the
  # best of the others crosses 0.
  for (k in shown) {
    lead <- fine[, , k] - do.call(pmax, lapply(seq_len(K)[-k], \(j) fine[, , j]))
    if (max(lead) > 0 && min(lead) < 0) {
      graphics::contour(fx$at, fy$at, lead, levels = 0, drawlabels = FALSE, add = TRUE,
                        col = "white", lwd = 2)
    }
  }
  # Each name at the point of its region nearest the region's centre where a
  # rectangle the size of the name lies inside the region: the region's cells
  # in the window around each point are counted from cumulative sums.
  pin <- graphics::par("pin")
  cell <- pin / (m - 1L)
  for (k in shown) {
    a <- ceiling((graphics::strwidth(strategies[k], units = "inches", cex = 0.85) / 2 + 0.05) /
                   cell[1L])
    b <- ceiling((graphics::strheight(strategies[k], units = "inches", cex = 0.85) / 2 + 0.05) /
                   cell[2L])
    if (2L * a >= m || 2L * b >= m) next
    inside <- best == k
    S <- matrix(0, m + 1L, m + 1L)
    S[-1L, -1L] <- t(apply(apply(inside, 2L, cumsum), 1L, cumsum))
    i <- (a + 1L):(m - a)
    j <- (b + 1L):(m - b)
    count <- S[i + a + 1L, j + b + 1L, drop = FALSE] - S[i - a, j + b + 1L, drop = FALSE] -
      S[i + a + 1L, j - b, drop = FALSE] + S[i - a, j - b, drop = FALSE]
    fits <- which(count == (2 * a + 1) * (2 * b + 1), arr.ind = TRUE)
    if (nrow(fits) == 0L) next
    region <- which(inside, arr.ind = TRUE)
    center <- colMeans(region)
    pick <- which.min(((i[fits[, 1L]] - center[1L]) * cell[1L])^2 +
                        ((j[fits[, 2L]] - center[2L]) * cell[2L])^2)
    graphics::text(fx$at[i[fits[pick, 1L]]], fy$at[j[fits[pick, 2L]]], strategies[k],
                   cex = 0.85, col = ink)
  }
  if (base_shown) {
    graphics::points(tw$base$x, tw$base$y, pch = 21, cex = 1.6, lwd = 2, col = "white",
                     bg = ink)
  }
  .pex_readout_items(.pex_twoway_readout(tw), tw$grid$x, tw$grid$y)
  .pex_legend(legend = keys, pch = c(rep(22, length(shown)), if (base_shown) 21),
              pt.bg = c(tint[shown], if (base_shown) ink),
              col = c(.pex_series_col(shown), if (base_shown) "white"),
              pt.cex = c(rep(2, length(shown)), if (base_shown) 1.5), pt.lwd = 1.5,
              ncol = lg$ncol)
  invisible(twoway)
}

# The maps of pex_plot_twoway() in bands (D203): the incremental net benefit
# of `strategy` versus `comp` ("inmb"), in tints of the comparator's colour
# below 0 and of the strategy's above, deeper the further from 0, with a line
# at 0; or the probability that `strategy` is cost-effective ("probability",
# a two-way PSA), in five bands of its colour, with a line at 50%. The fine
# grid, `nmb`, `mix()`, `money` and `base_shown` are pex_plot_twoway()'s.
.pex_plot_twoway_bands <- function(tw, show, strategy, comp, fx, fy, fine_of, nmb, mix,
                                   money, base_shown) {
  strategies <- tw$model$strategies$name
  psa <- isTRUE(tw$n_sim > 0L)
  ink <- .pex_ink[["primary"]]
  k <- match(strategy, strategies)
  if (show == "inmb") {
    z <- fine_of(nmb[, k] - nmb[, match(comp, strategies)])
    breaks <- pretty(range(z), 7L)
    if (length(breaks) < 2L) breaks <- breaks + c(-1, 1)
    mid <- (breaks[-1L] + breaks[-length(breaks)]) / 2
    col <- mix(.pex_series_col(ifelse(mid > 0, k, match(comp, strategies))),
               0.12 + 0.78 * abs(mid) / max(abs(breaks)))
    labels <- .pex_tick_labels(breaks)
    keys <- paste(labels[-length(labels)], "to", labels[-1L])
    line_at <- 0
    line_key <- "No difference"
    title <- paste0(if (psa) "Expected INMB" else "INMB", " of ", strategy, " versus ", comp,
                    " at ", money, " per QALY")
  } else {
    # Bilinear interpolation stays within 0 and 1 but for rounding.
    z <- pmin(pmax(fine_of(tw$prob[, k]), 0), 1)
    breaks <- seq(0, 1, 0.2)
    col <- mix(.pex_series_col(k), c(0.1, 0.28, 0.46, 0.64, 0.82))
    keys <- c("0 to 20%", "20 to 40%", "40 to 60%", "60 to 80%", "80 to 100%")
    line_at <- 0.5
    line_key <- "50%"
    title <- paste0("Probability that ", strategy, " is cost-effective at ", money,
                    " per QALY")
  }
  nb <- length(col)
  line_shown <- min(z) < line_at && max(z) > line_at
  keys <- c(keys, if (line_shown) line_key, if (base_shown) "Base case")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  op2 <- graphics::par(xaxs = "i", yaxs = "i")
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  .pex_frame(range(tw$x_values), range(tw$y_values), title, tw$x, tw$y)
  graphics::image(fx$at, fy$at, z, col = col, breaks = breaks, useRaster = TRUE, add = TRUE)
  if (line_shown) {
    graphics::contour(fx$at, fy$at, z, levels = line_at, drawlabels = FALSE, add = TRUE,
                      col = ink, lwd = 2)
  }
  if (base_shown) {
    graphics::points(tw$base$x, tw$base$y, pch = 21, cex = 1.6, lwd = 2, col = "white",
                     bg = ink)
  }
  .pex_readout_items(.pex_twoway_readout(tw), tw$grid$x, tw$grid$y)
  .pex_legend(legend = keys, pch = c(rep(22, nb), if (line_shown) NA, if (base_shown) 21),
              pt.bg = c(col, if (line_shown) NA, if (base_shown) ink),
              col = c(col, if (line_shown) ink, if (base_shown) "white"),
              pt.cex = c(rep(2, nb), if (line_shown) 1, if (base_shown) 1.5), pt.lwd = 1.5,
              lty = c(rep(NA, nb), if (line_shown) 1, if (base_shown) NA),
              lwd = c(rep(NA, nb), if (line_shown) 2, if (base_shown) NA), ncol = lg$ncol)
  tw
}

#' @rdname pex_plots
#' @export
pex_plot_oneway <- function(oneway, parameter = NULL) {
  if (!inherits(oneway, "pex_oneway")) {
    stop("'oneway' must be the result of pex_oneway().", call. = FALSE)
  }
  pars <- oneway$parameters$parameter
  if (is.null(parameter) && length(pars) == 1L) parameter <- pars
  if (is.null(parameter)) return(.pex_plot_oneway_bars(oneway))
  if (!is.character(parameter) || length(parameter) != 1L || !parameter %in% pars) {
    stop("pex_plot_oneway(): 'parameter' must be one of the parameters of the analysis.",
         call. = FALSE)
  }
  x <- oneway
  strategies <- x$model$strategies$name
  K <- length(strategies)
  cur <- x$model$settings$currency
  lim <- x$parameters[match(parameter, pars), ]
  d <- x$curve[x$curve$parameter == parameter, , drop = FALSE]
  ch <- x$changes$value[x$changes$parameter == parameter]
  reg <- x$regions[x$regions$parameter == parameter, , drop = FALSE]
  base_shown <- lim$base >= lim$low && lim$base <= lim$high
  has_ch <- length(ch) > 0L
  keys <- c(strategies, "Optimal",
            if (has_ch) {
              paste0("Where the optimal strategy changes (",
                     paste(.pex_tick_labels(signif(ch, 4)), collapse = "; "), ")")
            })
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(c(lim$low, lim$high), range(d$nmb),
             paste("Net monetary benefit at", .pex_money(x$wtp, cur), "per QALY"), parameter,
             paste0("Net monetary benefit (", cur, ")"))
  # The highest net benefit: each region's optimal strategy, interpolated
  # linearly to the values where it changes.
  for (r in seq_len(nrow(reg))) {
    e <- d[d$strategy == reg$optimal[r], , drop = FALSE]
    at <- c(reg$from[r], e$value[e$value > reg$from[r] & e$value < reg$to[r]], reg$to[r])
    graphics::lines(at, stats::approx(e$value, e$nmb, at)$y, col = .pex_ink[["grid"]], lwd = 9)
  }
  if (has_ch) graphics::abline(v = ch, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  if (base_shown) {
    graphics::abline(v = lim$base, lty = 3, lwd = 1.5, col = .pex_ink[["primary"]])
    graphics::mtext(paste("Base case", .pex_tick_labels(signif(lim$base, 4))), side = 3,
                    at = lim$base, line = 0.1, cex = 0.75, col = .pex_ink[["secondary"]])
  }
  curves <- lapply(seq_len(K), function(k) {
    e <- d[d$strategy == strategies[k], , drop = FALSE]
    graphics::lines(e$value, e$nmb, col = .pex_series_col(k), lty = .pex_series_lty(k),
                    lwd = 2)
    list(name = strategies[k], x = e$value, y = e$nmb, mark = e$optimal)
  })
  .pex_readout_panel(curves, \(v) paste0("When ", parameter, " is ", .pex_num_label(v, 4)),
                     "money", mark_text = "optimal")
  .pex_legend(legend = keys,
              col = c(.pex_series_col(seq_len(K)), .pex_ink[["grid"]],
                      if (has_ch) .pex_ink[["secondary"]]),
              lty = c(.pex_series_lty(seq_len(K)), 1, if (has_ch) 2),
              lwd = c(rep(2, K), 9, if (has_ch) 1.5), ncol = lg$ncol)
  invisible(oneway)
}

# The optimal strategy over each parameter's range of pex_oneway(): a bar for
# each parameter from its lowest to its highest value, in the colour of the
# strategy optimal over each part, the parameters whose range changes it
# first.
.pex_plot_oneway_bars <- function(x) {
  strategies <- x$model$strategies$name
  cols <- .pex_series_col(seq_along(strategies))
  pars <- x$parameters[order(!x$parameters$parameter %in% x$changes$parameter), , drop = FALSE]
  k <- nrow(pars)
  sentences <- .pex_oneway_sentences(x)[-1L][match(pars$parameter, x$parameters$parameter)]
  labels <- paste0(pars$parameter, " (", .pex_num_label(pars$low), " to ",
                   .pex_num_label(pars$high), ")")
  shown <- sort(unique(match(x$regions$optimal, strategies)))
  inside <- pars$base >= pars$low & pars$base <= pars$high
  keys <- c(strategies[shown], if (any(inside)) "Base case")
  lab_w <- max(graphics::strwidth(labels, units = "inches", cex = 0.85))
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, lab_w / graphics::par("csi") + 1.2, 3, 1.5))
  on.exit(graphics::par(op))
  .pex_frame(c(0, 1), c(0.5, k + 0.5),
             paste("Optimal strategy at", .pex_money(x$wtp, x$model$settings$currency),
                   "per QALY"), "", "", horizontal = TRUE, xat = c(0, 1),
             xlabels = c("Lowest value", "Highest value"))
  y <- rev(seq_len(k))
  half <- 0.28
  for (i in seq_len(k)) {
    pos <- function(v) (v - pars$low[i]) / (pars$high[i] - pars$low[i])
    r <- x$regions[x$regions$parameter == pars$parameter[i], , drop = FALSE]
    # White borders leave a gap where the optimal strategy changes.
    graphics::rect(pos(r$from), y[i] - half, pos(r$to), y[i] + half,
                   col = cols[match(r$optimal, strategies)], border = "white", lwd = 2)
    if (nrow(r) > 1L) {
      at <- r$from[-1L]
      graphics::text(pos(at), y[i] + half, .pex_tick_labels(signif(at, 3)), pos = 3,
                     offset = 0.15, cex = 0.7, col = .pex_ink[["secondary"]], xpd = NA)
    }
    if (inside[i]) {
      graphics::points(pos(pars$base[i]), y[i], pch = 21, cex = 1.3, lwd = 1.5, col = "white",
                       bg = .pex_ink[["primary"]])
    }
  }
  graphics::mtext(labels, side = 2, at = y, line = 0.5, las = 1, adj = 1, cex = 0.85,
                  col = .pex_ink[["primary"]])
  .pex_readout_items(function(i) sentences[i], y = y)
  .pex_legend(legend = keys, pch = c(rep(22, length(shown)), if (any(inside)) 21),
              pt.bg = c(cols[shown], if (any(inside)) .pex_ink[["primary"]]),
              col = c(cols[shown], if (any(inside)) "white"),
              pt.cex = c(rep(2, length(shown)), if (any(inside)) 1.5), pt.lwd = 1.5,
              ncol = lg$ncol)
  invisible(x)
}

# The text of each run of a two-way analysis under its plot (D123): each
# strategy's net monetary benefit there, the highest marked as on the map. A
# function apart from pex_plot_twoway(), whose frame holds the finer grid of
# the map, so that the plot's record keeps only the analysis.
.pex_twoway_readout <- function(tw) {
  nmb <- tw$wtp * tw$qaly - tw$cost
  psa <- isTRUE(tw$n_sim > 0L)
  function(i) {
    best <- .pex_nmb_best(nmb[i, , drop = FALSE])
    values <- vapply(nmb[i, ], .pex_readout_value, "", format = "money")
    paste0(if (psa) "Expected net" else "Net", " monetary benefit when ", tw$x, " is ",
           .pex_num_label(tw$grid$x[i], 4), " and ", tw$y, " is ",
           .pex_num_label(tw$grid$y[i], 4), ": ",
           paste0(colnames(nmb), " ", values, ifelse(seq_along(values) == best, " (optimal)", ""),
                  collapse = "; "),
           if (psa) {
             paste0(". Probability cost-effective: ",
                    paste(colnames(nmb), .pex_pct(tw$prob[i, ]), collapse = "; "))
           })
  }
}

#' @rdname pex_plots
#' @export
pex_plot_budget_impact <- function(impact, currency = NULL) {
  scenarios <- inherits(impact, "pex_budget_scenarios")
  if (!inherits(impact, "pex_budget_impact") && !scenarios) {
    stop("'impact' must be the result of pex_budget_impact().", call. = FALSE)
  }
  if (is.null(currency)) currency <- attr(impact, "currency")
  if (scenarios) return(invisible(.pex_plot_budget_scenarios(impact$totals, currency,
                                                             max(impact$years$year))))
  y <- impact$years
  n <- nrow(y)
  years <- if (n <= 12L) y$year else {
    p <- pretty(c(1, n))
    p[p >= 1 & p <= n & p == round(p)]
  }
  if (!is.null(attr(impact, "n_sim"))) return(invisible(.pex_plot_budget_psa(y, years, currency)))
  keys <- c("Current mix", "New mix")
  cols <- c(.pex_ink[["secondary"]], .pex_palette()[1L])
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  lo <- min(0, y$cost_current, y$cost_new)
  hi <- max(0, y$cost_current, y$cost_new)
  # Room above the bars for the labels of the budget impact.
  ylim <- c(lo, hi + 0.08 * (hi - lo))
  .pex_frame(c(0.5, n + 0.5), ylim, "", "Year", paste0("Cost per year (", currency, ")"),
             xat = years)
  graphics::abline(h = 0, col = .pex_ink[["axis"]])
  width <- 0.38
  gap <- 0.02
  graphics::rect(y$year - gap - width, 0, y$year - gap, y$cost_current, col = cols[1L],
                 border = NA)
  graphics::rect(y$year + gap, 0, y$year + gap + width, y$cost_new, col = cols[2L],
                 border = NA)
  .pex_readout_items(function(i) {
    paste0("Year ", y$year[i], ": current mix ", .pex_readout_value(y$cost_current[i], "money"),
           "; new mix ", .pex_readout_value(y$cost_new[i], "money"), "; budget impact ",
           .pex_readout_value(y$impact[i], "money"))
  }, x = y$year)
  label <- paste0(ifelse(y$impact > 0, "+", ""), .pex_num_label(y$impact, 3))
  fits <- max(graphics::strwidth(label, cex = 0.75)) < 0.95
  if (fits) {
    graphics::text(y$year, pmax(y$cost_current, y$cost_new, 0), label, pos = 3, offset = 0.3,
                   cex = 0.75, col = .pex_ink[["primary"]], xpd = NA)
  }
  graphics::title(main = if (fits) "Cost of each year, with the budget impact over it" else
    "Cost of each year with the current and the new mix", adj = 0, line = 1)
  .pex_legend(legend = keys, fill = cols, border = NA, ncol = lg$ncol)
  invisible(y)
}

# The budget impact of the samples of a PSA (D94): a bar per year at the mean
# impact and a whisker over its 95% interval, with the mean beside the whisker
# when the labels fit. `years` are the years with a tick.
.pex_plot_budget_psa <- function(y, years, currency) {
  n <- nrow(y)
  op <- .pex_par(c(4.3, 5, 2.5, 1))
  on.exit(graphics::par(op))
  # A mean can lie outside its interval when the costs are skewed.
  lo <- min(0, y$impact, y$impact_lower)
  hi <- max(0, y$impact, y$impact_upper)
  # Room beyond the whiskers for the labels of the means.
  pad <- 0.08 * (hi - lo)
  ylim <- c(lo - if (lo < 0) pad else 0, hi + if (hi > 0 || lo == 0) pad else 0)
  .pex_frame(c(0.5, n + 0.5), ylim, "", "Year", paste0("Budget impact per year (", currency, ")"),
             xat = years)
  graphics::abline(h = 0, col = .pex_ink[["axis"]])
  width <- 0.3
  graphics::rect(y$year - width, 0, y$year + width, y$impact, col = .pex_palette()[1L], border = NA)
  .pex_readout_items(function(i) {
    paste0("Year ", y$year[i], ": mean budget impact ", .pex_readout_value(y$impact[i], "money"),
           " (95% interval ", .pex_readout_value(y$impact_lower[i], "money"), " to ",
           .pex_readout_value(y$impact_upper[i], "money"), ")")
  }, x = y$year)
  # Whiskers as segments: arrows() warns about an interval of length 0.
  cap <- 0.08
  graphics::segments(c(y$year, y$year - cap, y$year - cap), c(y$impact_lower, y$impact_lower,
                                                            y$impact_upper),
                     c(y$year, y$year + cap, y$year + cap), c(y$impact_upper, y$impact_lower,
                                                            y$impact_upper),
                     lwd = 1.5, col = .pex_ink[["primary"]])
  label <- paste0(ifelse(y$impact > 0, "+", ""), .pex_num_label(y$impact, 3))
  if (max(graphics::strwidth(label, cex = 0.75)) < 0.95) {
    up <- y$impact >= 0
    at <- ifelse(up, pmax(y$impact, y$impact_upper), pmin(y$impact, y$impact_lower))
    graphics::text(y$year, at, label, pos = ifelse(up, 3, 1), offset = 0.3, cex = 0.75,
                   col = .pex_ink[["primary"]], xpd = NA)
  }
  graphics::title(main = "Budget impact of each year: mean and 95% interval", adj = 0, line = 1)
  y
}

# The total budget impact of the base case and of each scenario over the
# `years` of the budget (D95), from the `totals` of pex_budget_impact().
.pex_plot_budget_scenarios <- function(totals, currency, years) {
  v <- totals$total_impact
  .pex_bars(v, totals$scenario, totals$scenario == .pex_base_label, "Base case",
            ifelse(is.na(v), "not computed", ""),
            paste0("Total budget impact over ", years, if (years == 1L) " year" else " years"),
            paste0("Total budget impact (", currency, ")"), function(i) {
              paste0(totals$scenario[i], ": ", if (is.na(v[i])) "not computed" else {
                paste("total budget impact", .pex_readout_value(v[i], "money"))
              })
            })
  totals
}

# State diagram -----------------------------------------------------------------------

.pex_xml <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("\"", "&quot;", x, fixed = TRUE)
  gsub("'", "&#39;", x, fixed = TRUE)
}

# Escaped text, shortened to n characters with an ellipsis entity.
.pex_svg_text <- function(x, n) {
  long <- nchar(x) > n
  out <- .pex_xml(x)
  out[long] <- paste0(.pex_xml(substr(x[long], 1L, n - 1L)), "&#8230;")
  out
}

#' State-transition, event or tree diagram as SVG
#'
#' Draws the states of a model and the transitions of one strategy: alive
#' states in rows, dead states below, an arrow for every transition that is
#' not 0, labelled with its formula (hover to see long formulas in full).
#' States that track the time spent in them (their formulas use
#' `cycle_in_state` or `time_in_state`) are marked "time in state". For a
#' partitioned survival model the arrows, without formulas, join each alive
#' state to the next one and to death.
#'
#' For a patient-level simulation it draws the events instead, with what the
#' reactions of one strategy change: a box for the start of each patient's
#' simulation, one for each event in the order of the events table and one
#' for the end when a reaction ends the simulation. An arrow joins the start
#' or an event to each event its reactions schedule, change the time of
#' (labelled "changes time") or remove (labelled "removes"), to the event a
#' release of a resource gives the next patient in its queue (labelled "next
#' in the queue"), and to the end; it is dashed when each reaction it stands
#' for has a condition. Hover over
#' an arrow to see its reactions, and over an event to see its description
#' and the items it sets. Reactions that name an event or an action the model
#' does not have are left out.
#'
#' For a decision tree it draws the tree of one strategy from left to right:
#' a square for the decision, with the strategy's name on its branch to the
#' root, a circle for each chance node and a triangle for each end node. Each
#' branch has the name of the node it leads to above it and the formula of
#' its probability below; it is grey and dashed where the probability is
#' missing or 0. End nodes are a row apart, and a chance node is level with
#' the middle of its children. Hover over a node to see its description and
#' its values in the strategy.
#'
#' @param model A `pex_model`.
#' @param strategy Strategy whose transitions, reactions or tree are drawn;
#'   the first by default. All strategies of a partitioned survival model
#'   have the same diagram, as do those of a simulation when no reaction is
#'   for one strategy.
#' @param values For a decision tree, `TRUE` writes each node's expected cost
#'   and QALYs under it, from [pex_tree_rollback()] (D270).
#' @param interactive For a Markov model, `TRUE` marks each state and arrow
#'   with its name (`data-state`, `data-from`, `data-to`) and gives each arrow
#'   a wider invisible stroke, so that the app knows which was clicked (D312).
#'
#' @param collapse For a decision tree, names of nodes whose branches are
#'   hidden, each drawn with a plus (item 186), for a large tree.
#' @param reduce For a decision tree, `TRUE` hides the branches whose
#'   probability is 0 in the strategy, and the nodes after them: the reduced
#'   tree of a policy from [pex_tree_policies()], with the chosen branches
#'   only (item 183).
#' @param labels For a decision tree, `"name"` (the default) writes each
#'   node's name on its branch, `"description"` its description, in which
#'   `{name}` shows the base value of a parameter or a calculation (item 186).
#' @param shares For a Markov or partitioned survival model, each state's
#'   share of the cohort, named by state, such as a row of the trace of
#'   [pex_run()]: written under the state's name and filling its box from the
#'   bottom (item 196).
#' @param rules For a simulation, `TRUE` writes under each event the items its
#'   reactions set and gives its hover text each rule, `item = formula` and
#'   its condition (item 243).
#' @return A string with an SVG image, whose `width` and `height` give its
#'   natural size in pixels (that of its `viewBox`). Arrowheads are drawn
#'   with each arrow rather than as markers, so the image defines no ids and
#'   several images can share a page.
#' @seealso [pex_event_effects()] lists what each event of a simulation
#'   changes.
#' @export
#'
#' @examples
#' svg <- pex_diagram_svg(pex_example("sick_sicker"), strategy = "B")
#' substr(svg, 1, 60)
#' events <- pex_diagram_svg(pex_example("ipd_sim"), strategy = "int")
#' tree <- pex_diagram_svg(pex_example("migraine_tree"),
#'                         strategy = "Sumatriptan")
pex_diagram_svg <- function(model, strategy = NULL, values = FALSE, interactive = FALSE,
                            collapse = NULL, reduce = FALSE, labels = c("name", "description"),
                            shares = NULL, rules = FALSE) {
  model <- .pex_read_model(model, "pex_diagram_svg")
  labels <- match.arg(labels)
  if (is.null(strategy)) strategy <- model$strategies$name[1L]
  if (model$type == "des") return(.pex_event_diagram_svg(model, strategy, isTRUE(rules)))
  if (model$type == "decision_tree") {
    # A tree's expected values at each node (D270), where the tree runs.
    rb <- if (isTRUE(values) && strategy %in% model$strategies$name) {
      tryCatch(pex_tree_rollback(model, strategy), error = function(e) NULL)
    }
    return(.pex_tree_diagram_svg(model, strategy, rb, collapse = collapse, reduce = reduce,
                                 labels = labels))
  }
  st <- model$states
  S <- nrow(st)
  if (S == 0L) return(.pex_svg_note("Add health states to see the diagram."))
  alive <- which(!st$dead)
  dead <- which(st$dead)
  n_alive_rows <- if (length(alive)) (length(alive) - 1L) %/% 5L + 1L else 0L
  lay <- rbind(.pex_diagram_rows(alive, 0L), .pex_diagram_rows(dead, n_alive_rows))
  lay <- lay[order(lay[, "i"]), , drop = FALSE]
  if (model$type == "psm") {
    # A partitioned survival model has curves, not transitions: the cohort
    # moves forwards through the alive states, and from each of them to death.
    a <- st$name[alive]
    d <- st$name[dead]
    from <- c(utils::head(a, -1L), rep(a, each = length(d)))
    to <- c(a[-1L], rep(d, times = length(a)))
    tr <- data.frame(from = from, to = to, expression = rep("", length(from)))
  } else {
    tr <- model$transitions
    tr <- tr[tr$strategy == strategy & tr$from %in% st$name & tr$to %in% st$name &
               trimws(tr$expression) != "0", , drop = FALSE]
  }
  # States that track the time spent in them get a second line.
  tunnel <- .pex_tracked_states(model)
  tracked <- vapply(seq_len(S), \(i) isTRUE(tunnel[i] > 1L), logical(1))
  boxes <- data.frame(
    x = lay[, "x"], y = lay[, "y"], row = lay[, "row"], col = lay[, "col"], below = st$dead,
    text = st$name,
    title = paste0(st$name, ifelse(nzchar(st$description), paste0(": ", st$description), ""),
                   ifelse(tracked, paste0("\nTracks the time spent in the state (", tunnel,
                                          " cycles)."), "")),
    class = ifelse(st$dead, "sd", "sa"), second = ifelse(tracked, "time in state", ""),
    rx = 8, id = st$name)
  # Each state's share of the cohort (item 196), written and shown as a fill.
  if (!is.null(shares)) {
    if (!is.numeric(shares) || is.null(names(shares))) {
      stop("pex_diagram_svg(): 'shares' must be numbers named by state.", call. = FALSE)
    }
    v <- unname(shares[st$name])
    boxes$fill <- ifelse(is.finite(v), pmax(0, v), NA_real_)
    boxes$second <- ifelse(is.finite(v), paste0(format(round(100 * v, 1), nsmall = 1), "%"),
                           boxes$second)
  }
  arrows <- data.frame(from = match(tr$from, st$name), to = match(tr$to, st$name),
                       label = tr$expression, class = rep("e", nrow(tr)),
                       hover = rep("", nrow(tr)))
  .pex_svg_diagram(boxes, arrows, paste0("State diagram", if (model$type != "psm") {
    paste(" for strategy", strategy)
  }), interactive = isTRUE(interactive) && model$type == "markov")
}

# A grey line of text in place of a diagram, at least 300 pixels wide and
# wider for a longer text.
.pex_svg_note <- function(text) {
  w <- max(300, round(20 + 7.5 * nchar(text)))
  paste0("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 ", w, " 60\" width=\"", w,
         "\" height=\"60\">",
         "<text x=\"10\" y=\"35\" font-family=\"sans-serif\" font-size=\"14\" ",
         "fill=\"#666666\">", .pex_xml(text), "</text></svg>")
}

# Places boxes `idx` of a diagram in rows of five from `first_row`, each row
# centered: their row, column and centre.
.pex_diagram_rows <- function(idx, first_row) {
  rows <- (seq_along(idx) - 1L) %/% 5L
  cols <- (seq_along(idx) - 1L) %% 5L
  n_in_row <- tabulate(rows + 1L)[rows + 1L]
  cbind(i = idx, row = first_row + rows, col = cols,
        x = (cols - (n_in_row - 1) / 2) * 296, y = (first_row + rows) * 160)
}

# Boxes joined by arrows, as an SVG image: the state and event diagrams.
# `boxes` has a row per box: its centre (x, y), its row and column in the
# layout, `below` (TRUE: an arrow from the box to itself loops under it),
# its text, hover text, class, second line ("" for none) and corner radius.
# `arrows` has a row per arrow: the boxes it joins (row numbers of `boxes`),
# its label ("" for none), class ("e", or "ec" for a dashed arrow) and hover
# text ("" for none). With `interactive`, boxes carry their `id` and arrows
# the ids of the boxes they join, and each arrow a wider invisible stroke
# under it, for the app's clicks (D312).
.pex_svg_diagram <- function(boxes, arrows, aria, interactive = FALSE) {
  bw <- 152
  bh <- 50
  pos <- cbind(boxes$x, boxes$y)
  row_of <- boxes$row
  col_of <- boxes$col
  fi <- arrows$from
  ti <- arrows$to
  pair <- paste(fi, ti)
  ink <- .pex_ink
  # How far arcs over and under the rows reach, so that the image holds them.
  top <- Inf
  bottom <- -Inf
  # Point where the segment from the centre of box i towards (x, y) leaves it.
  border_pt <- function(i, x, y) {
    c0 <- pos[i, ]
    d <- c(x, y) - c0
    s <- min(if (d[1L] != 0) (bw / 2) / abs(d[1L]) else Inf,
             if (d[2L] != 0) (bh / 2) / abs(d[2L]) else Inf)
    c0 + d * s
  }
  label <- function(x, y, text) {
    if (!nzchar(text)) return("")
    paste0("<text x=\"", round(x, 1), "\" y=\"", round(y, 1), "\" class=\"el\">",
           "<title>", .pex_xml(text), "</title>", .pex_svg_text(text, 18L),
           "</text>")
  }
  # A triangle 10 long and 10 wide whose tip is `tip`, pointing along `dir`;
  # the arrow itself ends 8 short of the tip, under it (D96).
  arrowhead <- function(tip, dir) {
    u <- dir / sqrt(sum(dir^2))
    base <- tip - 10 * u
    side <- 5 * c(-u[2L], u[1L])
    sprintf("<path d=\"M %.1f %.1f L %.1f %.1f L %.1f %.1f Z\" class=\"ah\"/>", tip[1L], tip[2L],
            base[1L] + side[1L], base[2L] + side[2L], base[1L] - side[1L], base[2L] - side[2L])
  }
  short_of <- function(tip, dir) tip - 8 * dir / sqrt(sum(dir^2))
  # A generous width in pixels of a text as drawn, cut to n characters, at px
  # pixels: East Asian wide characters take 1 em and the others 0.7 (most
  # capitals; lower-case letters take about 0.55).
  text_px <- function(text, n, px) {
    shown <- ifelse(nchar(text) > n, paste0(substr(text, 1L, n - 1L), "\u2026"), text)
    chars <- nchar(shown)
    wide <- pmax(0, nchar(shown, type = "width") - chars)
    px * (0.7 * (chars - wide) + wide)
  }
  edges <- character(nrow(arrows))
  for (k in seq_len(nrow(arrows))) {
    i <- fi[k]
    j <- ti[k]
    x <- pos[i, 1L]
    cls <- arrows$class[k]
    if (i == j) {
      # Loops sit above boxes, or below those that ask for it.
      sgn <- if (boxes$below[i]) 1 else -1
      y <- pos[i, 2L] + sgn * bh / 2
      tip <- c(x + 16, y)
      dir <- tip - c(x + 30, y + sgn * 40)
      end <- short_of(tip, dir)
      d <- sprintf("M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f", x - 16, y, x - 30,
                   y + sgn * 40, x + 30, y + sgn * 40, end[1L], end[2L])
      edges[k] <- paste0("<path d=\"", d, "\" class=\"", cls, "\"/>", arrowhead(tip, dir),
                         label(x, y + sgn * 40 + if (sgn < 0) -4 else 14, arrows$label[k]))
    } else if (row_of[i] == row_of[j] && abs(col_of[i] - col_of[j]) > 1L) {
      # Arcs over (forwards) or under (backwards) the boxes in between.
      sgn <- if (j > i) -1 else 1
      x2 <- pos[j, 1L]
      y <- pos[i, 2L] + sgn * bh / 2
      # The widest arc in a row of five, and its label, stay clear of the
      # boxes of the rows above and below.
      peak <- 62 + 14 * (abs(col_of[i] - col_of[j]) - 2)
      if (sgn < 0) top <- min(top, y - peak - 20) else bottom <- max(bottom, y + peak + 20)
      # Ends offset from the box centres, clear of the self-loops.
      off <- 40 * sign(x2 - x)
      tip <- c(x2 - off, y)
      dir <- tip - c((x + x2) / 2, y + sgn * 2 * peak)
      end <- short_of(tip, dir)
      d <- sprintf("M %.1f %.1f Q %.1f %.1f %.1f %.1f", x + off, y, (x + x2) / 2,
                   y + sgn * 2 * peak, end[1L], end[2L])
      edges[k] <- paste0("<path d=\"", d, "\" class=\"", cls, "\"/>", arrowhead(tip, dir),
                         label((x + x2) / 2, y + sgn * peak + if (sgn < 0) -4 else 12,
                               arrows$label[k]))
    } else {
      p1 <- border_pt(i, pos[j, 1L], pos[j, 2L])
      p2 <- border_pt(j, pos[i, 1L], pos[i, 2L])
      dir <- p2 - p1
      nrm <- c(dir[2L], -dir[1L]) / sqrt(sum(dir^2))
      if (nrm[2L] > 0 || (nrm[2L] == 0 && nrm[1L] < 0)) nrm <- -nrm
      # Two-way pairs: each arrow on its own side; forwards arrows above.
      if (paste(j, i) %in% pair) {
        side <- if (j > i) 1 else -1
        p1 <- p1 + side * 7 * nrm
        p2 <- p2 + side * 7 * nrm
      } else {
        side <- 1
      }
      mid <- (p1 + p2) / 2 + side * 11 * nrm
      end <- short_of(p2, p2 - p1)
      edges[k] <- paste0(sprintf("<line x1=\"%.1f\" y1=\"%.1f\" x2=\"%.1f\" y2=\"%.1f\" class=\"%s\"/>",
                                 p1[1L], p1[2L], end[1L], end[2L], cls),
                         arrowhead(p2, p2 - p1), label(mid[1L], mid[2L] + 4, arrows$label[k]))
    }
    if (nzchar(arrows$hover[k])) {
      edges[k] <- paste0("<g><title>", .pex_xml(arrows$hover[k]), "</title>", edges[k], "</g>")
    }
    if (interactive) {
      first <- sub("^(<g><title>.*?</title>)?(<(path|line)[^>]*/>).*$", "\\2", edges[k],
                   perl = TRUE)
      hit <- sub("class=\"[^\"]*\"", "class=\"hit\"", first)
      edges[k] <- paste0("<g class=\"pex-edge\" data-from=\"", .pex_xml(boxes$id[i]),
                         "\" data-to=\"", .pex_xml(boxes$id[j]), "\">", hit, edges[k], "</g>")
    }
  }
  shapes <- vapply(seq_len(nrow(boxes)), function(i) {
    x <- pos[i, 1L] - bw / 2
    y <- pos[i, 2L] - bh / 2
    two <- nzchar(boxes$second[i])
    paste0(if (interactive) {
             paste0("<g class=\"pex-node\" data-state=\"", .pex_xml(boxes$id[i]), "\">")
           } else {
             "<g>"
           }, "<title>", .pex_xml(boxes$title[i]),
           "</title><rect x=\"", x, "\" y=\"", y, "\" width=\"", bw, "\" height=\"",
           bh, "\" rx=\"", boxes$rx[i], "\" class=\"", boxes$class[i], "\"/>",
           if (!is.null(boxes$fill) && isTRUE(boxes$fill[i] > 0)) {
             f <- min(1, boxes$fill[i])
             sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"%.1f\" class=\"sf\"/>",
                     x + 2, y + 2 + (bh - 4) * (1 - f), bw - 4, (bh - 4) * f)
           },
           "<text x=\"",
           pos[i, 1L], "\" y=\"", pos[i, 2L] + if (two) -3 else 5, "\" class=\"sl\">",
           .pex_svg_text(boxes$text[i], 17L), "</text>",
           if (two) paste0("<text x=\"", pos[i, 1L], "\" y=\"", pos[i, 2L] + 15,
                           "\" class=\"st\">", .pex_xml(boxes$second[i]), "</text>"),
           "</g>")
  }, character(1))
  # Labels are centred on their arrows and loops, so only names and the
  # labels of loops wider than a box reach beyond the boxes at the sides,
  # and loops and their labels above and below them.
  half <- pmax(bw / 2, text_px(boxes$text, 17L, 15) / 2)
  for (k in which(fi == ti & nzchar(arrows$label))) {
    half[fi[k]] <- max(half[fi[k]], text_px(arrows$label[k], 18L, 13) / 2)
  }
  xr <- range(pos[, 1L] - half, pos[, 1L] + half) + c(-24, 24)
  yr <- range(pos[, 2L]) + c(-bh / 2 - 64, bh / 2 + 64)
  yr <- c(min(yr[1L], top), max(yr[2L], bottom))
  line <- paste0("fill:none;stroke:", ink[["secondary"]], ";stroke-width:1.5")
  style <- paste0(
    "<style>",
    ".e{", line, "}",
    ".ec{", line, ";stroke-dasharray:5 4}",
    ".ah{fill:", ink[["secondary"]], "}",
    ".el{font:13px system-ui,sans-serif;fill:", ink[["primary"]],
    ";text-anchor:middle;paint-order:stroke;stroke:#ffffff;stroke-width:4px}",
    ".sa{fill:#eaf2fc;stroke:", .pex_palette()[1L], ";stroke-width:2}",
    # A state's share of the cohort, filling its box from the bottom (item 196).
    ".sf{fill:", .pex_palette()[1L], ";fill-opacity:0.28;stroke:none}",
    ".sd{fill:#f2f2f2;stroke:", ink[["secondary"]], ";stroke-width:2}",
    ".sl{font:15px system-ui,sans-serif;fill:", ink[["primary"]], ";text-anchor:middle}",
    ".st{font:12px system-ui,sans-serif;fill:", ink[["secondary"]], ";text-anchor:middle}",
    if (interactive) {
      paste0(".hit{fill:none;stroke:transparent;stroke-width:14;cursor:pointer}",
             ".pex-node{cursor:pointer}.pex-from rect{stroke:", .pex_palette()[2L],
             ";stroke-width:4}")
    },
    "</style>")
  paste0(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"",
    paste(round(c(xr[1L], yr[1L], diff(xr), diff(yr)), 1), collapse = " "),
    "\" width=\"", round(diff(xr)), "\" height=\"", round(diff(yr)),
    "\" role=\"img\" aria-label=\"", .pex_xml(aria), "\">",
    style, paste(edges, collapse = ""), paste(shapes, collapse = ""), "</svg>")
}

# A simulation's patients in each health state at one time (item 240): a
# box per state, filled from the bottom by its share and labelled with it,
# from a row of the state trace of pex_run()'s results (`shares`, named by
# state), at `time` years.
.pex_state_shares_svg <- function(shares, time, strategy) {
  states <- names(shares)
  if (length(states) == 0L) return(.pex_svg_note("The simulation has no health states."))
  lay <- .pex_diagram_rows(seq_along(states), 0L)
  v <- unname(shares)
  boxes <- data.frame(
    x = lay[, "x"], y = lay[, "y"], row = lay[, "row"], col = lay[, "col"],
    below = FALSE, text = states,
    title = paste0(states, ": ", format(round(100 * v, 1), nsmall = 1), "% of the patients at ",
                   format(signif(time, 3)), " years"),
    class = ifelse(tolower(states) %in% c("dead", "death"), "sd", "sa"),
    second = paste0(format(round(100 * v, 1), nsmall = 1), "%"), rx = 8,
    fill = pmax(0, v), stringsAsFactors = FALSE)
  arrows <- data.frame(from = integer(0), to = integer(0), label = character(0),
                       class = character(0), hover = character(0))
  .pex_svg_diagram(boxes, arrows, paste0("Patients in each health state, ", strategy, ", at ",
                                         format(signif(time, 3)), " years"))
}

# The events of a simulation and what the reactions of a strategy change:
# boxes for the start, each event and the end, and an arrow for each pair of
# them that rows join (pex_diagram_svg()); with `rules`, the items each sets
# under it and each rule in its hover text (item 243).
.pex_event_diagram_svg <- function(model, strategy, rules = FALSE) {
  events <- model$events$name
  E <- length(events)
  if (E == 0L) return(.pex_svg_note("Add events to see the diagram."))
  all_rows <- pex_event_effects(model)
  fx <- all_rows[all_rows$strategy %in% c("", strategy), , drop = FALSE]
  # Rows that join two boxes: schedules at the start, and at events the
  # rows that schedule, move or remove an event, release a resource with an
  # event for the next patient in its queue, or end the simulation.
  at_start <- !nzchar(fx$event)
  resumes <- fx$action %in% "release" & fx$definition %in% events
  ar <- fx[(at_start & fx$action %in% "schedule" & fx$name %in% events) |
             (fx$event %in% events & ((fx$type %in% "event" & fx$name %in% events) |
                                        fx$type %in% "end" | resumes)), , drop = FALSE]
  has_end <- any(ar$type == "end")
  from <- ifelse(nzchar(ar$event), match(ar$event, events) + 1L, 1L)
  to <- ifelse(ar$type == "end", E + 2L,
               match(ifelse(ar$action == "release", ar$definition, ar$name), events) + 1L)
  says <- vapply(seq_len(nrow(ar)), function(k) {
    what <- switch(ar$action[k],
                   schedule = paste0("schedules ", ar$name[k], " at ", ar$definition[k]),
                   change_time = paste0("changes the time of ", ar$name[k], " to ",
                                        ar$definition[k]),
                   remove = paste0("removes ", ar$name[k]),
                   release = paste0("releases ", ar$name[k], "; the next patient in its ",
                                    "queue has ", ar$definition[k]),
                   end = "ends the patient's simulation")
    paste0(if (nzchar(ar$event[k])) ar$event[k] else "At the start", ": ", what,
           if (nzchar(ar$condition[k])) paste0(" if ", ar$condition[k]))
  }, character(1))
  marks <- c(schedule = "", change_time = "changes time", remove = "removes", end = "",
             release = "next in the queue")
  key <- paste(from, to)
  pairs <- unique(key)
  arrows <- data.frame(
    from = from[match(pairs, key)], to = to[match(pairs, key)],
    label = vapply(pairs, function(p) {
      m <- unique(marks[ar$action[key == p]])
      paste(m[nzchar(m)], collapse = ", ")
    }, character(1), USE.NAMES = FALSE),
    class = vapply(pairs, \(p) if (all(nzchar(ar$condition[key == p]))) "ec" else "e",
                   character(1), USE.NAMES = FALSE),
    hover = vapply(pairs, \(p) paste(says[key == p], collapse = "\n"), character(1),
                   USE.NAMES = FALSE))
  lay <- .pex_diagram_rows(seq_len(E + 1L), 0L)
  if (has_end) lay <- rbind(lay, c(E + 2L, max(lay[, "row"]) + 1L, 0, 0,
                                   (max(lay[, "row"]) + 1L) * 160))
  sets <- .pex_event_summary(model, strategy)$Sets
  title <- c("At the start", paste0(events, ifelse(nzchar(model$events$description),
                                                   paste0(": ", model$events$description),
                                                   "")))
  title <- paste0(title, ifelse(nzchar(sets), paste0("\nSets ", sets, "."), ""))
  second <- rep("", E + 1L)
  if (rules) {
    groups <- c("", events)
    sets_rows <- fx$action %in% c("set", "set_random_n")
    for (g in seq_along(groups)) {
      k <- which(fx$event == groups[g] & sets_rows)
      if (length(k) == 0L) next
      targets <- unique(fx$name[k])
      line <- paste(targets, collapse = ", ")
      second[g] <- if (nchar(line) > 26L) paste0(substr(line, 1L, 24L), "...") else line
      title[g] <- paste0(title[g], "\nRules:\n", paste0(
        "  ", fx$name[k], " = ", fx$definition[k],
        ifelse(nzchar(fx$condition[k]), paste0(" (if ", fx$condition[k], ")"), ""),
        collapse = "\n"))
    }
  }
  n <- nrow(lay)
  boxes <- data.frame(
    x = lay[, "x"], y = lay[, "y"], row = lay[, "row"], col = lay[, "col"],
    below = rep(FALSE, n),
    text = c("At the start", events, if (has_end) "End"),
    title = c(title, if (has_end) "End of the patient's simulation"),
    class = c("sd", rep("sa", E), if (has_end) "sd"),
    second = c(second, if (has_end) ""),
    rx = c(25, rep(8, E), if (has_end) 25))
  .pex_svg_diagram(boxes, arrows, paste0("Event diagram", if (any(nzchar(all_rows$strategy))) {
    paste(" for strategy", strategy)
  }))
}

#' Patient histories of a simulation
#'
#' A swimmer plot of a simulation's first patients (D305): each patient is a
#' line from time 0 to their last event, with a mark at each event, so that
#' the model's course for single patients can be checked and explained. A
#' simulation keeps the events of its first 50 patients of each strategy.
#'
#' @param results The results of [pex_run()] for a simulation (`type =
#'   "des"`).
#' @param strategy The strategy; by default the first.
#' @param n The number of patients drawn, at most 50.
#' @return The data drawn, invisibly.
#' @seealso [pex_patient_spread()]
#' @export
pex_plot_histories <- function(results, strategy = NULL, n = 20L) {
  h <- results$histories
  if (!is.data.frame(h) || nrow(h) == 0L) {
    stop("pex_plot_histories(): the results keep no patient histories: run a simulation ",
         "(type \"des\").", call. = FALSE)
  }
  strategy <- strategy %||% h$strategy[1L]
  if (!strategy %in% h$strategy) {
    stop("pex_plot_histories(): ", .pex_q(strategy), " is not a strategy of the results.",
         call. = FALSE)
  }
  n <- min(max(1L, as.integer(n)), 50L)
  h <- h[h$strategy == strategy & h$patient <= n, , drop = FALSE]
  pts <- sort(unique(h$patient))
  y <- match(h$patient, pts)
  events <- unique(h$event)
  cols <- rep_len(.pex_palette(), length(events))
  shapes <- rep_len(c(16, 17, 15, 18, 1, 2, 0, 5), length(events))
  ends <- tapply(h$time, h$patient, max)[as.character(pts)]
  old <- graphics::par(mar = c(4.5, 4.5, 2.5, 1))
  on.exit(graphics::par(old), add = TRUE)
  graphics::plot(c(0, max(h$time, 1e-9)), c(0.5, length(pts) + 0.5), type = "n",
                 xlab = "Time (years)", ylab = "Patient", yaxt = "n", bty = "l",
                 main = paste0(strategy, ": the first ", length(pts), " patients"))
  graphics::axis(2, at = seq_along(pts), labels = pts, las = 1, cex.axis = 0.7)
  graphics::segments(0, seq_along(pts), ends, seq_along(pts), col = "grey70", lwd = 2)
  graphics::points(h$time, y, pch = shapes[match(h$event, events)],
                   col = cols[match(h$event, events)], cex = 1.1)
  graphics::legend("bottomright", legend = events, pch = shapes, col = cols, bty = "n",
                   cex = 0.8)
  .pex_readout_items(\(i) paste0("Patient ", h$patient[i], ": ", h$event[i], " at ",
                                 format(signif(h$time[i], 3)), " years"), h$time, y)
  invisible(h)
}


#' A title and axis ranges for the plots
#'
#' Gives the plots drawn afterwards a title and axis ranges of your own (L45),
#' as for a figure in a report: the ranges apply to every panel of a plot,
#' the title to its first panel. The ranges are in the plot's own units, such
#' as probabilities from 0 to 1 on an axis labelled in per cent. The app's
#' *Downloaded plots* setting does the same for its downloads. Plots that
#' draw no axes, such as the model's diagram, keep their own.
#'
#' @param title A title, or `NULL` for each plot's own.
#' @param xlim,ylim Two numbers, the lower and the upper end of the axis, or
#'   `NULL` for each plot's own.
#' @return The settings before, invisibly, to restore them with
#'   `do.call(pex_plot_frame, old)`.
#' @seealso [pex_plot_style()] for the colours.
#' @export
#' @examples
#' old <- pex_plot_frame(title = "Figure 2. Acceptability", xlim = c(0, 50000))
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 100, seed = 1)
#' pex_plot_ceac(pex_ceac(psa, seq(0, 50000, 1000)))
#' do.call(pex_plot_frame, old)
pex_plot_frame <- function(title = NULL, xlim = NULL, ylim = NULL) {
  range_ok <- function(x) {
    is.null(x) || (is.numeric(x) && length(x) == 2L && all(is.finite(x)) && x[1L] < x[2L])
  }
  if (!is.null(title) && !(is.character(title) && length(title) == 1L && !is.na(title))) {
    stop("pex_plot_frame(): 'title' must be one piece of text, or NULL.", call. = FALSE)
  }
  if (!range_ok(xlim) || !range_ok(ylim)) {
    stop("pex_plot_frame(): 'xlim' and 'ylim' must each be two numbers from lower to upper, ",
         "or NULL.", call. = FALSE)
  }
  old <- getOption("pexeasy.plot_frame") %||% list()
  own <- list(title = title, xlim = xlim, ylim = ylim)
  own <- own[!vapply(own, is.null, logical(1))]
  options(pexeasy.plot_frame = if (length(own)) own)
  invisible(old)
}

#' Colors of the plots
#'
#' Sets the colors that every plot of PExEasy draws its series in (D306): the
#' default palette, a color-blind safe one (Okabe and Ito's) or greys for
#' printing, or colors of your own. Past as many series as colors, the
#' colors repeat with another line type. The app's setting *Plot colors*
#' does the same for its plots and their downloads.
#'
#' @param palette `"default"`, `"colorblind"`, `"grey"`, or two or more colours
#'   (names or hex codes).
#' @return The palette before, invisibly, to restore it with
#'   `pex_plot_style(old)`.
#' @export
#' @examples
#' old <- pex_plot_style("colorblind")
#' pex_plot_style(old)
pex_plot_style <- function(palette = "default") {
  cols <- if (is.character(palette) && length(palette) == 1L &&
              palette %in% names(.pex_palettes)) {
    .pex_palettes[[palette]]
  } else if (is.character(palette) && length(palette) >= 2L &&
             !anyNA(palette) && is.matrix(tryCatch(grDevices::col2rgb(palette),
                                                   error = function(e) NULL))) {
    palette
  } else {
    stop("pex_plot_style(): 'palette' must be \"default\", \"colorblind\", \"grey\" or two ",
         "or more colours.", call. = FALSE)
  }
  old <- .pex_palette()
  options(pexeasy.palette = cols)
  invisible(old)
}

#' One-page summary of the cost-effectiveness results
#'
#' The main results on one page (item 133): the cost-effectiveness plane of a
#' strategy against the comparator, the acceptability curves, the tornado of
#' a one-way analysis (the distribution of the incremental net monetary
#' benefit without one) and the expected value of perfect information, for a
#' slide or a report.
#'
#' @param psa The result of [pex_run_psa()].
#' @param dsa Optional result of [pex_run_dsa()] for the tornado.
#' @param intervention,comparator The strategies compared on the plane and in
#'   the tornado: the model's comparator and the first other strategy by
#'   default.
#' @param wtp_max The highest threshold of the curves; twice the model's
#'   threshold by default.
#'
#' @return `NULL`, invisibly; called to draw.
#' @seealso [pex_plot_ce_plane()], [pex_plot_ceac()], [pex_plot_tornado()],
#'   [pex_plot_evpi()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' pex_plot_summary(pex_run_psa(m, n_sim = 200, seed = 1), pex_run_dsa(m))
pex_plot_summary <- function(psa, dsa = NULL, intervention = NULL, comparator = NULL,
                             wtp_max = NULL) {
  fn <- "pex_plot_summary"
  .pex_assert_psa(psa)
  if (!is.null(dsa) && !inherits(dsa, "pex_dsa")) {
    stop(fn, "(): 'dsa' must come from pex_run_dsa().", call. = FALSE)
  }
  model <- psa$model
  cur <- model$settings$currency
  pair <- .pex_plot_pair(model, intervention, comparator, fn)
  wtp_max <- wtp_max %||% (2 * model$settings$wtp)
  if (!is.numeric(wtp_max) || length(wtp_max) != 1L || !is.finite(wtp_max) || wtp_max <= 0) {
    stop(fn, "(): 'wtp_max' must be a number above 0.", call. = FALSE)
  }
  grid <- seq(0, wtp_max, length.out = 41L)
  op <- graphics::par(mfrow = c(2L, 2L))
  on.exit(graphics::par(op))
  # mfrow shrinks text; the panels keep the size of a plot alone.
  graphics::par(cex = 1)
  pex_plot_ce_plane(psa, pair[["intervention"]], pair[["comparator"]])
  pex_plot_ceac(pex_ceac(psa, grid), currency = cur)
  if (is.null(dsa)) {
    pex_plot_psa_distribution(psa, "inmb", pair[["intervention"]], pair[["comparator"]])
  } else {
    pex_plot_tornado(pex_tornado(dsa, pair[["intervention"]], pair[["comparator"]]), n = 8L,
                     currency = cur)
  }
  pex_plot_evpi(pex_evpi(psa, grid), currency = cur)
  invisible(NULL)
}
