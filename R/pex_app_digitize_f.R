# The digitiser of page 6a: a Kaplan-Meier curve read off its figure (D128).
# The figure stays in the browser (pex-digitize.js), which sends the
# positions clicked, in the image's pixels; R keeps the axes and the points,
# works out times and survival, and tells the browser what to draw.

# The four clicks that set the axes, and the four boxes of their values.
.pex_dg_clicks <- c("the time axis at the first time", "the time axis at the second time",
                    "the survival axis at the first survival",
                    "the survival axis at the second survival")
.pex_dg_boxes <- c("the first time", "the second time", "the first survival",
                   "the second survival")

# The section of the card Data for a published curve. It has no input of
# type file: Shiny would send its image to the server, so pex-digitize.js
# makes one when asked and keeps the image in the browser.
.pex_dg_ui <- function() {
  number <- \(id, label, value) shiny::textInput(id, label, value, width = "9rem")
  bar_button <- function(action, label, title) {
    shiny::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm",
                       `data-pex-dg` = action, title = title, label)
  }
  shiny::tagList(
    shiny::h5(class = "mt-3", "Read the curve off its figure"),
    shiny::p(class = "text-muted",
             "Choose the figure's image, drop it on the box below or paste a screenshot of",
             "it. Set the axes: click the time axis at the two times typed below, then the",
             "survival axis at the two survivals. Then trace the curve with one click, or",
             "click it at both ends of each drop, and put its points in the box."),
    shiny::radioButtons("dg_mode", NULL,
                        c("Set the axes" = "axes", "Trace a curve" = "trace",
                          "Click points" = "add", "Remove points" = "remove"), inline = TRUE),
    shiny::div(class = "pex-inline",
               number("dg_t1", "First time", "0"), number("dg_t2", "Second time", ""),
               number("dg_s1", "First survival", "0"),
               number("dg_s2", "Second survival", "1")),
    shiny::div(id = "dg_prompt", class = "shiny-text-output pex-dg-prompt",
               `aria-live` = "polite"),
    shiny::div(class = "pex-digitizer",
               shiny::div(class = "pex-dg-bar",
                          bar_button("choose", "Choose a figure", "Choose the figure's image"),
                          bar_button("fit", "Fit", "Show the whole figure"),
                          bar_button("out", "-", "Zoom out"),
                          bar_button("in", "+", "Zoom in"),
                          shiny::span(class = "pex-dg-zoom")),
               shiny::div(class = "pex-dg-view",
                          shiny::div(class = "pex-dg-empty",
                                     "Drop the figure's image here, or paste a screenshot of it."),
                          shiny::div(class = "pex-dg-stage",
                                     shiny::tags$img(class = "pex-dg-img", alt = "",
                                                     draggable = "false"),
                                     shiny::tags$svg(class = "pex-dg-overlay"))),
               shiny::div(class = "pex-readout pex-dg-readout")),
    shiny::div(class = "pex-actions",
               shiny::actionButton("dg_undo", "Undo"),
               shiny::actionButton("dg_clear", "Clear the points"),
               shiny::actionButton("dg_put", "Put the points in the box", class = "btn-primary")),
    shiny::uiOutput("dg_note"))
}

# The map from the image's pixels to time and survival. `axes` holds the four
# clicks (rows, as `.pex_dg_clicks`; columns x and y, down the image; NA when
# not clicked) and `values` the four boxes' text. The map is affine, as in
# WebPlotDigitizer: the clicks on each axis give its direction and scale, and
# the axes meet where the figure's axes meet, so a slanted scan reads right.
# `a` holds the pixels per unit of time and of survival (columns), `origin`
# the pixel of time 0 and survival 0, `pixel` a pixel's size on each axis
# (along it), `digits` one decimal more than that, `top` 100 for survival in
# percentages, `time_axis` the survival where the time axis lies.
.pex_dg_map <- function(axes, values) {
  missing <- which(!stats::complete.cases(axes))
  if (length(missing) > 0L) {
    stop("Set the axes first: click ", .pex_dg_clicks[missing[1L]], ".", call. = FALSE)
  }
  v <- vapply(1:4, \(i) .pex_read_number(values[[i]], .pex_dg_boxes[i]), 0)
  same <- function(what, axis) {
    stop("The first and second ", what, " are the same: type two different ", what,
         ", such as the first and last labels of the ", axis, " axis.", call. = FALSE)
  }
  if (v[1L] == v[2L]) same("times", "time")
  if (v[3L] == v[4L]) same("survivals", "survival")
  outside <- which(v[3:4] < 0 | v[3:4] > 100)
  if (length(outside) > 0L) {
    k <- 2L + outside[1L]
    stop("Survival goes from 0 to 1, or 0 to 100 for percentages: ", .pex_dg_boxes[k], ", ",
         format(v[k]), ", is outside.", call. = FALSE)
  }
  steps <- list(time = axes[2L, ] - axes[1L, ], survival = axes[4L, ] - axes[3L, ])
  pixels <- vapply(steps, \(d) sqrt(sum(d^2)), 0)
  for (axis in names(steps)) {
    if (pixels[[axis]] < 10) {
      apart <- floor(pixels[[axis]])
      stop("The two clicks on the ", axis, " axis are ", apart,
           if (apart == 1) " pixel" else " pixels",
           " apart: click points further apart, such as its first and last labels.",
           call. = FALSE)
    }
  }
  cosine <- abs(sum(steps$time * steps$survival)) / prod(pixels)
  angle <- acos(min(1, cosine)) * 180 / pi
  if (angle < 80) {
    stop("The axes as clicked are at ", round(angle), " degrees to each other, not at right ",
         "angles: click the time axis at two times and the survival axis at two survivals.",
         call. = FALSE)
  }
  a <- cbind(steps$time / (v[2L] - v[1L]), steps$survival / (v[4L] - v[3L]))
  inverse <- solve(a)
  # The first time's click is on the time axis, at the survival where that
  # axis lies, and the first survival's on the survival axis, at its time.
  apart <- as.vector(inverse %*% (axes[1L, ] - axes[3L, ]))
  axis_survival <- v[3L] + apart[2L]
  per_pixel <- unname(c(abs(v[2L] - v[1L]), abs(v[4L] - v[3L])) / pixels)
  list(a = a, inverse = inverse, origin = axes[1L, ] - as.vector(a %*% c(v[1L], axis_survival)),
       pixel = per_pixel, digits = pmax(0, pmin(10, ceiling(-log10(per_pixel)) + 1)),
       top = if (max(v[3:4]) > 1) 100 else 1, time_range = abs(v[2L] - v[1L]),
       time_axis = axis_survival)
}

# The time and survival (a matrix of two columns) of points in pixels.
.pex_dg_values <- function(map, px) {
  t(map$inverse %*% (t(matrix(px, ncol = 2L)) - map$origin))
}

# The text of the box of points, from the points in pixels: times and
# survivals in order, rounded to the axes' digits, without repeated lines. A
# point outside the axes by less than 2% of their range is moved onto them,
# and a point at time 0 has survival 1 (or 100), the start of every
# Kaplan-Meier curve. A point further out stops with its row as `point`.
# `moved` counts the points outside by more than half a pixel: nearer ones
# are on the axes as far as a click can tell.
.pex_dg_box <- function(px, map) {
  if (NROW(px) == 0L) {
    stop("There are no points to put in the box: click the curve first.", call. = FALSE)
  }
  values <- .pex_dg_values(map, px)
  time <- values[, 1L]
  survival <- values[, 2L]
  top <- map$top
  shown <- \(x, axis) format(round(x, map$digits[axis]))
  refuse <- function(i, ...) {
    stop(structure(class = c("error", "condition"),
                   list(message = paste0(..., "remove it (it is shown in red) or set the axes ",
                                         "again."), call = NULL, point = i)))
  }
  i <- which(time < -0.02 * map$time_range)[1L]
  if (!is.na(i)) refuse(i, "A point reads time ", shown(time[i], 1L), ", left of time 0: ")
  i <- which(survival > top * 1.02)[1L]
  if (!is.na(i)) {
    refuse(i, "A point reads survival ", shown(survival[i], 2L), ", above ", top, ": ")
  }
  i <- which(survival < -0.02 * top)[1L]
  if (!is.na(i)) refuse(i, "A point reads survival ", shown(survival[i], 2L), ", below 0: ")
  half <- map$pixel / 2
  moved <- time < -half[1L] | survival < -half[2L] | survival > top + half[2L]
  time <- round(pmax(time, 0), map$digits[1L])
  survival <- round(pmin(pmax(survival, 0), top), map$digits[2L])
  # Rounding can leave -0, which would be written "-0.00".
  time[time == 0] <- 0
  survival[survival == 0] <- 0
  i <- which(time == 0 & survival < top * 0.98)[1L]
  if (!is.na(i)) {
    stop(structure(class = c("error", "condition"), list(
      message = paste0("A point at time 0 reads survival ", format(survival[i]), ": a ",
                       "Kaplan-Meier curve starts at ", top, ". Remove it (it is shown in red) ",
                       "or set the axes again."), call = NULL, point = i)))
  }
  survival[time == 0] <- top
  o <- order(time, -survival)
  time <- time[o]
  survival <- survival[o]
  repeated <- duplicated(cbind(time, survival))
  time <- time[!repeated]
  survival <- survival[!repeated]
  list(text = paste(formatC(time, format = "f", digits = map$digits[1L]),
                    formatC(survival, format = "f", digits = map$digits[2L]),
                    sep = "\t", collapse = "\n"),
       n = length(time), moved = sum(moved), repeated = sum(repeated), percent = top == 100,
       values = cbind(time = time, survival = survival))
}

# The note of points put in the box.
.pex_dg_put_note <- function(box) {
  span <- function(x, one, many) {
    if (min(x) == max(x)) return(paste(one, format(min(x))))
    paste(many, format(min(x)), "to", format(max(x)))
  }
  counted <- \(n, one, many) if (n == 1L) paste("1", one) else paste(n, many)
  paste0("Put ", counted(box$n, "point", "points"), " in the box: ",
         span(box$values[, "time"], "time", "times"), ", ",
         span(box$values[, "survival"], "survival", "survival"), ". Percentages is ",
         if (box$percent) "ticked, as the survival axis goes to 100." else
           "unticked, as the survival axis goes to 1.",
         if (box$moved > 0L) {
           paste0(" ", counted(box$moved, "point just outside the axes was",
                               "points just outside the axes were"), " moved onto them.")
         },
         if (box$repeated > 0L) {
           paste0(" ", counted(box$repeated, "repeated point was", "repeated points were"),
                  " left out.")
         })
}

# The pixels a trace looks at, inside the axes: c(x0, y0, x1, y1), the first
# and last column and row, counted from 0. It starts 3 pixels right of the
# survival axis and ends 3 pixels above the time axis, so that the axes'
# lines are left out, and it reaches 10% past the second time and 3% above
# the top of survival, where a curve can still be. Tracing goes along the
# columns, so time must go right and survival up, and the figure must be
# upright within half a degree: the flats of a turned figure cross rows of
# pixels, which would read as drops of a pixel.
.pex_dg_region <- function(map, axes, image) {
  time <- map$a[, 1L]
  survival <- map$a[, 2L]
  if (time[1L] <= abs(time[2L]) || -survival[2L] <= abs(survival[1L])) {
    stop("Tracing needs the time axis across the figure, from left to right, and the survival ",
         "axis up it: click the points of this figure instead.", call. = FALSE)
  }
  turn <- abs(atan(time[2L] / time[1L])) * 180 / pi
  if (turn > 0.5) {
    stop("Tracing needs an upright figure, and the time axis as set is turned by ",
         formatC(turn, format = "f", digits = if (turn < 1) 2L else 1L), " degrees. If the ",
         "figure is upright, zoom in and set the axes again; else click the points of this ",
         "figure.", call. = FALSE)
  }
  # The survival axis at its top, 1 or 100, which may be above its clicks.
  top <- axes[3L, 2L] + survival[2L] * (map$top - .pex_dg_values(map, axes[3L, ])[2L])
  time_pixels <- sqrt(sum((axes[2L, ] - axes[1L, ])^2))
  x0 <- floor(max(axes[3:4, 1L]) + 3)
  x1 <- min(image[1L] - 1, floor(max(axes[1:2, 1L]) + 0.1 * time_pixels))
  y0 <- max(0, floor(min(axes[3:4, 2L], top) - 0.03 * abs(survival[2L]) * map$top))
  y1 <- min(image[2L] - 1, floor(max(axes[1:2, 2L]) - 3))
  if (x1 - x0 + 1 < 20 || y1 - y0 + 1 < 20) {
    stop("The axes leave too small a part of the figure to trace: set them again.", call. = FALSE)
  }
  c(x0, y0, x1, y1)
}

# The step function of a curve traced from a click, in pixels. `runs` holds,
# for each column of the region, the rows of the curve's colour as
# c(top, bottom, top, bottom, ...), from the browser; a run covers its rows
# from `top` to `bottom + 1`. From the click, the trace follows the run at
# the curve's level column by column, right and then left: a run longer than
# the line is a drop when the curve goes on at its bottom, and a mark of
# censoring when it goes on at the same level. Gaps of a few columns, as
# where another curve crosses on top, are crossed, and so are those in a
# drop where another curve's line crosses it. The levels are made to go
# down only (up in rows) by isotonic regression, and each run of equal
# levels is a step: `steps` holds its first and last columns' centres and
# its level, and `stopped` (left, right) is TRUE where the trace lost the
# curve rather than reaching the region's edge. `foot` is the x of the
# drop where the curve, going right, last left the region through its
# bottom row, as a drop to the time axis does (NA if it did not).
.pex_dg_trace <- function(runs, region, click) {
  width <- region[3L] - region[1L] + 1
  unread <- function() {
    stop("The figure's pixels could not be read: choose the image again.", call. = FALSE)
  }
  if (!is.list(runs) || length(runs) != width) unread()
  tops <- bottoms <- vector("list", width)
  for (k in seq_len(width)) {
    r <- unlist(runs[[k]])
    if (is.null(r)) r <- numeric(0)
    if (!is.numeric(r) || anyNA(r) || length(r) %% 2L == 1L || any(r != round(r)) ||
        any(r < region[2L] | r > region[4L])) {
      unread()
    }
    ends <- matrix(r, nrow = 2L)
    if (any(diff(r) < 0) || any(ends[1L, -1L] == ends[2L, -ncol(ends)])) unread()
    tops[[k]] <- ends[1L, ]
    bottoms[[k]] <- ends[2L, ]
  }

  x <- click[1L]
  y <- click[2L]
  if (x < region[1L] || x >= region[3L] + 1 || y < region[2L] || y >= region[4L] + 1) {
    stop("Click the curve inside the dashed box: tracing looks only there.", call. = FALSE)
  }
  kc <- floor(x) - region[1L] + 1
  t <- tops[[kc]]
  b <- bottoms[[kc]]
  away <- pmax(0, t - y, y - (b + 1))
  if (length(t) == 0L || min(away) > 4) {
    stop("There is no curve at the click: click on the curve's line.", call. = FALSE)
  }
  # The line's width: the runs of the curve's flat parts, which are most
  # of those near the click, even beside a drop.
  near <- max(1, kc - 5):min(width, kc + 5)
  w <- stats::median(unlist(lapply(near, \(k) bottoms[[k]] - tops[[k]] + 1)))
  w <- min(20, max(1, w))
  short <- \(t, b) b - t + 1 <= w + 2
  # The trace starts at the level of the run clicked, its centre if short.
  # A long run is a drop or a mark of censoring, which may stand on one
  # side of the line, as a tick: the trace starts at the level that most
  # of the short runs beside it that reach its rows share, within a row,
  # as the line's does and a fragment of a mark's does not (the nearest
  # such run), or at its centre if there is none. On a drop, both ways
  # take it for a drop and go on at its ends.
  i <- which.min(away)
  level <- (t[i] + b[i] + 1) / 2
  if (!short(t[i], b[i])) {
    beside <- do.call(rbind, lapply(near, function(k) {
      on <- short(tops[[k]], bottoms[[k]]) & tops[[k]] <= b[i] + 1 + w &
        bottoms[[k]] + 1 >= t[i] - w
      if (any(on)) cbind(abs(k - kc), (tops[[k]][on] + bottoms[[k]][on] + 1) / 2)
    }))
    if (!is.null(beside)) {
      shared <- vapply(beside[, 2L], \(at) sum(abs(beside[, 2L] - at) <= 1), 0)
      level <- beside[order(-shared, beside[, 1L], abs(beside[, 2L] - y))[1L], 2L]
    }
  }

  most_gap <- max(5, round(0.03 * width))
  # One way along the columns, with rows growing down the figure: the level
  # of each column on a short run (NA elsewhere), up to the last column with
  # a run of the curve. `drop` is where a long run that went below the level
  # ends, where the curve may go on. `foot` holds the first and last columns
  # of a long run from the level down to row `edge` that no short run
  # followed: the curve left the region there.
  follow <- function(tops, bottoms, level, edge) {
    n <- length(tops)
    levels <- rep(NA_real_, n)
    drop <- NA_real_
    since_drop <- 0L
    gap <- 0L
    last <- 0L
    foot <- c(NA_integer_, NA_integer_)
    for (k in seq_len(n)) {
      if (!is.na(drop)) {
        since_drop <- since_drop + 1L
        if (since_drop > most_gap) drop <- NA_real_
      }
      t <- tops[[k]]
      b <- bottoms[[k]]
      within <- \(at, reach) which(t <= at + reach & b + 1 >= at - reach)
      at <- level
      hit <- within(level, w)
      if (length(hit) == 0L && !is.na(drop)) {
        # The curve goes on between the level and the drop: at the drop, or
        # above it where a mark at the drop's foot made the drop too long.
        at <- drop
        hit <- which(t <= drop + w & b + 1 >= level - w)
        if (length(hit) > 0L) drop <- NA_real_
      }
      if (length(hit) == 0L) {
        gap <- gap + 1L
        if (gap > most_gap) {
          return(list(levels = levels[seq_len(last)], stopped = TRUE, foot = foot))
        }
        next
      }
      # The curve only goes down the figure as walked: a run above the level
      # is taken only when no other is within reach, as at a flat's noise.
      centres <- (t[hit] + b[hit] + 1) / 2
      j <- hit[order(centres < at - 0.5, abs(centres - at))[1L]]
      gap <- 0L
      last <- k
      if (short(t[j], b[j])) {
        level <- (t[j] + b[j] + 1) / 2
        levels[k] <- level
        foot <- c(NA_integer_, NA_integer_)
      }
      # A long run within reach of the level, or of a drop already seen,
      # that goes below them: the curve may go on at its bottom. Drops side
      # by side, as in a steep part, take the drop on to the lowest, and so
      # does the rest of a drop that another curve's line crosses.
      reach <- unique(c(hit, within(level, w), if (!is.na(drop)) within(drop, 2 * w + 2)))
      reach <- reach[!short(t[reach], b[reach])]
      if (any(b[reach] == edge & t[reach] >= level - w)) {
        foot <- c(if (anyNA(foot)) k else foot[1L], k)
      }
      ends <- b[reach] + 1 - w / 2
      ends <- ends[ends > max(level + w, drop, na.rm = TRUE)]
      if (length(ends) > 0L) {
        drop <- max(ends)
        since_drop <- 0L
      }
    }
    list(levels = levels[seq_len(last)], stopped = FALSE, foot = foot)
  }
  right <- follow(tops[kc:width], bottoms[kc:width], level, region[4L])
  # Going left is going right on the figure turned over: row r becomes -r - 1.
  left <- follow(lapply(bottoms[kc:1], \(b) rev(-b - 1)), lapply(tops[kc:1], \(t) rev(-t - 1)),
                 -level, Inf)
  n_left <- length(left$levels)
  columns <- c(kc - rev(seq_len(n_left - 1L)), kc + seq_along(right$levels) - 1L)
  levels <- c(rev(-left$levels[-1L]), right$levels)
  found <- !is.na(levels)
  if (!any(found)) {
    stop("Click on a flat part of the curve, not on a drop or a mark.", call. = FALSE)
  }
  centres <- region[1L] + columns[found] - 0.5
  fitted <- stats::isoreg(centres, levels[found])$yf
  step <- cumsum(c(TRUE, diff(fitted) != 0))
  list(steps = data.frame(x0 = as.vector(tapply(centres, step, min)),
                          x1 = as.vector(tapply(centres, step, max)),
                          y = fitted[!duplicated(step)]),
       stopped = c(left$stopped, right$stopped),
       foot = if (anyNA(right$foot)) NA_real_ else region[1L] + kc + mean(right$foot) - 1.5)
}

# The points of a traced step function, in pixels: the first step's start,
# both ends of each drop, half way between two steps, and the last step's
# end. A step ends at its drop: steps that end at or before time 0 are left
# out, and a step reaching past time 0 starts there. `foot` is the x of a
# last drop to survival 0, as `.pex_dg_trace()` gives it, or NA: the last
# step ends there, and a last point at survival 0 is under it.
.pex_dg_steps_points <- function(steps, map, foot = NA_real_) {
  m <- map$inverse
  o <- map$origin
  time_at <- \(x, y) m[1L, 1L] * (x - o[1L]) + m[1L, 2L] * (y - o[2L])
  k <- nrow(steps)
  drop <- (steps$x1[-k] + steps$x0[-1L]) / 2
  start <- c(steps$x0[1L], drop)
  end <- c(drop, if (is.na(foot)) steps$x1[k] else foot)
  level <- steps$y
  kept <- time_at(end, level) > 0
  start <- start[kept]
  end <- end[kept]
  level <- level[kept]
  k <- length(level)
  if (k == 0L) return(matrix(numeric(0), 0L, 2L))
  if (time_at(start[1L], level[1L]) < 0) {
    start[1L] <- o[1L] - m[1L, 2L] * (level[1L] - o[2L]) / m[1L, 1L]
  }
  points <- cbind(c(start[1L], rep(end[-k], each = 2L), end[k]),
                  c(level[1L], as.vector(rbind(level[-k], level[-1L])), level[k]))
  if (is.na(foot)) return(points)
  a <- map$a
  rbind(points, c(foot, o[2L] + a[2L, 1L] * (foot - o[1L]) / a[1L, 1L]))
}

# The note of a trace: `traced` holds the points traced (pixels, as
# `.pex_dg_steps_points()` gives them), of which `added` were added, and
# `stopped` where the trace lost the curve (left, right). A curve lost going
# left at its top needs nothing more: the rebuild starts every curve at
# survival 1. Going right, the curve may simply have ended. The points are
# the first, both ends of each drop and the last, which may be the foot of a
# drop to survival 0.
.pex_dg_trace_note <- function(traced, added, stopped, map) {
  values <- .pex_dg_values(map, traced)
  n <- nrow(values)
  at <- \(x) format(round(max(0, x), max(0, map$digits[1L] - 1)))
  counted <- function(n, one, many) {
    if (n == 0L) paste("no", many) else if (n == 1L) paste("1", one) else paste(n, many)
  }
  there <- n - added
  paste0("Traced the curve from time ", at(values[1L, 1L]), " to ", at(values[n, 1L]), ": ",
         counted((n - 1L) %/% 2L, "drop", "drops"), ", ", counted(added, "point", "points"),
         " added",
         if (there > 0L) paste0(" (", there, " already there)"), ".",
         if (stopped[1L] && values[1L, 2L] < 0.98 * map$top) {
           paste0(" It stopped at time ", at(values[1L, 1L]), " going left, where the curve is ",
                  "hidden or broken: click the curve before that time to trace on, or click its ",
                  "points.")
         },
         if (stopped[2L]) {
           paste0(" If the curve goes on after time ", at(values[n, 1L]), ", click it there to ",
                  "trace on, or click its points.")
         })
}

# A click from the browser: its x and y within the image, and `r`, the
# pixels of the image within reach of it (8 when not a positive number).
# NULL for anything else, as the values come from the browser.
.pex_dg_click <- function(click, image) {
  if (!is.list(click)) return(NULL)
  number <- \(v) if (is.numeric(v) && length(v) == 1L && is.finite(v)) v else NA_real_
  x <- number(click$x)
  y <- number(click$y)
  r <- number(click$r)
  if (is.na(x) || is.na(y) || x < 0 || y < 0 || x > image[1L] || y > image[2L]) return(NULL)
  list(xy = c(x, y), r = if (!is.na(r) && r > 0) r else 8)
}

# An image's width and height from the browser, or NULL unless both are
# positive whole numbers.
.pex_dg_size <- function(image) {
  if (!is.list(image)) return(NULL)
  size <- c(image$width, image$height)
  if (!is.numeric(size) || length(size) != 2L || any(!is.finite(size)) || any(size <= 0) ||
      any(size != round(size))) {
    return(NULL)
  }
  as.numeric(size)
}

# The digitiser's logic. Returns the state for tests: the image's size, the
# axes' clicks, the next of them, the points (pixels), the points before
# each change (the last 100, for Undo) and the row of a refused point.
.pex_dg_server <- function(input, output, session) {
  no_axes <- matrix(NA_real_, 4L, 2L)
  no_points <- matrix(numeric(0), 0L, 2L)
  state <- shiny::reactiveVal(list(image = NULL, axes = no_axes, next_axis = 1L,
                                   points = no_points, undo = list(), bad = NULL))
  note <- shiny::reactiveVal(NULL)
  change <- function(...) {
    s <- shiny::isolate(state())
    new <- list(...)
    s[names(new)] <- new
    state(s)
  }
  # The points as they were before a change, for Undo.
  saved <- \(s) utils::tail(c(s$undo, list(s$points)), 100L)
  values <- \() list(input$dg_t1, input$dg_t2, input$dg_s1, input$dg_s2)
  # The map, or its error as text.
  map_of <- function(axes) {
    tryCatch(.pex_dg_map(axes, values()), error = \(e) conditionMessage(e))
  }
  map <- shiny::reactive(map_of(state()$axes))
  # The region a trace looks at, or the map's or the region's error as text.
  region_of <- function(s, m) {
    if (is.character(m)) return(m)
    tryCatch(.pex_dg_region(m, s$axes, s$image), error = \(e) conditionMessage(e))
  }

  shiny::observeEvent(input$dg_image, {
    size <- .pex_dg_size(input$dg_image)
    if (is.null(size)) return()
    state(list(image = size, axes = no_axes, next_axis = 1L, points = no_points,
               undo = list(), bad = NULL))
    note(NULL)
    # A new figure needs its own axes before any point.
    if (!identical(input$dg_mode, "axes")) {
      shiny::updateRadioButtons(session, "dg_mode", selected = "axes")
    }
  })

  shiny::observeEvent(input$dg_click, {
    s <- state()
    if (is.null(s$image)) return()
    click <- .pex_dg_click(input$dg_click, s$image)
    if (is.null(click)) return()
    mode <- input$dg_mode
    if (identical(mode, "axes")) {
      axes <- s$axes
      k <- s$next_axis
      if (k > 4L) {
        axes <- no_axes
        k <- 1L
      }
      axes[k, ] <- click$xy
      change(axes = axes, next_axis = k + 1L, bad = NULL)
      note(NULL)
    } else if (identical(mode, "add")) {
      change(points = rbind(s$points, click$xy), undo = saved(s), bad = NULL)
      note(NULL)
    } else if (identical(mode, "remove")) {
      reach <- sqrt((s$points[, 1L] - click$xy[1L])^2 + (s$points[, 2L] - click$xy[2L])^2)
      if (length(reach) == 0L || min(reach) > click$r) {
        note(.pex_fit_note("No point within reach of the click."))
        return()
      }
      change(points = s$points[-which.min(reach), , drop = FALSE], undo = saved(s), bad = NULL)
      note(NULL)
    } else if (identical(mode, "trace")) {
      # The browser sends a click in place of a trace when it has no region:
      # when the axes do not allow one, or before the region it was sent.
      region <- region_of(s, map())
      note(.pex_fit_note(error = if (is.character(region)) region else {
        "Click the curve again, inside the dashed box: tracing looks only there."
      }))
    }
  })

  # A trace from the runs of the curve's colour that the browser read in the
  # region: its points are added, as one change, but those within a pixel
  # of a point there. A drop out of the region's bottom is a drop to
  # survival 0 where the time axis lies at 0, within 2 pixels.
  shiny::observeEvent(input$dg_trace, {
    s <- state()
    if (is.null(s$image) || !identical(input$dg_mode, "trace")) return()
    click <- .pex_dg_click(input$dg_trace, s$image)
    if (is.null(click)) return()
    m <- map()
    region <- region_of(s, m)
    trace <- if (is.character(region)) region else {
      tryCatch(.pex_dg_trace(input$dg_trace$runs, region, click$xy),
               error = \(e) conditionMessage(e))
    }
    if (is.character(trace)) {
      note(.pex_fit_note(error = trace))
      return()
    }
    foot <- if (abs(m$time_axis) <= 2 * m$pixel[2L]) trace$foot else NA_real_
    traced <- .pex_dg_steps_points(trace$steps, m, foot)
    if (nrow(traced) == 0L) {
      note(.pex_fit_note(error = paste("The line traced ends before time 0: click on the",
                                       "curve's line, after time 0.")))
      return()
    }
    points <- s$points
    for (i in seq_len(nrow(traced))) {
      reach <- (points[, 1L] - traced[i, 1L])^2 + (points[, 2L] - traced[i, 2L])^2
      if (length(reach) == 0L || min(reach) > 1) points <- rbind(points, traced[i, ])
    }
    added <- nrow(points) - nrow(s$points)
    if (added > 0L) change(points = points, undo = saved(s), bad = NULL)
    stopped <- trace$stopped & c(TRUE, is.na(foot))
    note(.pex_fit_note(.pex_dg_trace_note(traced, added, stopped, m)))
  })

  shiny::observeEvent(input$dg_undo, {
    s <- state()
    n <- length(s$undo)
    if (n == 0L) return()
    change(points = s$undo[[n]], undo = s$undo[-n], bad = NULL)
    note(NULL)
  })

  shiny::observeEvent(input$dg_clear, {
    s <- state()
    if (nrow(s$points) == 0L) return()
    change(points = no_points, undo = saved(s), bad = NULL)
    note(NULL)
  })

  # Each Put shows in red the point it refuses, and no other.
  shiny::observeEvent(input$dg_put, {
    m <- map()
    if (is.character(m)) {
      note(.pex_fit_note(error = m))
      change(bad = NULL)
      return()
    }
    box <- tryCatch(.pex_dg_box(state()$points, m), error = \(e) e)
    if (inherits(box, "error")) {
      note(.pex_fit_note(error = conditionMessage(box)))
      change(bad = box$point)
      return()
    }
    change(bad = NULL)
    shiny::updateTextAreaInput(session, "rb_points", value = box$text)
    shiny::updateCheckboxInput(session, "rb_percent", value = box$percent)
    note(.pex_fit_note(.pex_dg_put_note(box)))
  })

  output$dg_prompt <- shiny::renderText({
    s <- state()
    if (is.null(s$image)) {
      return("Choose the figure's image, drop it on the box below or paste a screenshot of it.")
    }
    n <- nrow(s$points)
    points <- if (n == 0L) "no points" else if (n == 1L) "1 point" else paste(n, "points")
    mode <- input$dg_mode
    if (identical(mode, "add")) {
      return(paste0("Click the curve at both ends of each drop: ", points, "."))
    }
    if (identical(mode, "remove")) return(paste0("Click a point to remove it: ", points, "."))
    if (identical(mode, "trace")) {
      region <- region_of(s, map())
      if (is.character(region)) return(region)
      return(paste0("Click a curve to trace it: ", points, "."))
    }
    if (s$next_axis <= 4L) return(paste0("Click ", .pex_dg_clicks[s$next_axis], "."))
    m <- map()
    if (is.character(m)) return(m)
    paste("The axes are set: check them with the pointer, whose time and survival show under",
          "the figure. Another click sets them anew.")
  })
  output$dg_note <- shiny::renderUI(note())

  # Once the four clicks and the boxes give a map, by the last click or by a
  # box typed after it, the points come next.
  usable <- FALSE
  shiny::observe({
    now <- !is.character(map())
    if (now && !usable && identical(shiny::isolate(input$dg_mode), "axes")) {
      shiny::updateRadioButtons(session, "dg_mode", selected = "add")
    }
    usable <<- now
  })

  # What the browser draws: the axes' clicks, the points, the refused point
  # (counted from 0), the map for the line under the figure and, to trace a
  # curve, the region a trace looks at, whose pixels the browser reads.
  shiny::observe({
    s <- state()
    m <- map()
    region <- if (identical(input$dg_mode, "trace")) region_of(s, m)
    session$sendCustomMessage("pex-digitize", list(
      axes = lapply(1:4, \(i) if (anyNA(s$axes[i, ])) NULL else s$axes[i, ]),
      points = s$points,
      bad = if (is.null(s$bad)) NULL else s$bad - 1L,
      map = if (is.character(m)) NULL else {
        list(m = as.vector(t(m$inverse)), o = m$origin, digits = m$digits)
      },
      region = if (is.numeric(region)) region))
  })

  list(state = state)
}
