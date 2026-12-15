# The digitizer of page 6a: a Kaplan-Meier curve read off its figure (D128).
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
             "survival axis at the two survivals. Then click the curve at both ends of each",
             "drop, and put the points in the box."),
    shiny::radioButtons("dg_mode", NULL,
                        c("Set the axes" = "axes", "Click points" = "add",
                          "Remove points" = "remove"), inline = TRUE),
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
# percentages.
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
       top = if (max(v[3:4]) > 1) 100 else 1, time_range = abs(v[2L] - v[1L]))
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

# The digitizer's logic. Returns the state for tests: the image's size, the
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
    }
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
  # (counted from 0) and the map for the line under the figure.
  shiny::observe({
    s <- state()
    m <- map()
    session$sendCustomMessage("pex-digitize", list(
      axes = lapply(1:4, \(i) if (anyNA(s$axes[i, ])) NULL else s$axes[i, ]),
      points = s$points,
      bad = if (is.null(s$bad)) NULL else s$bad - 1L,
      map = if (is.character(m)) NULL else {
        list(m = as.vector(t(m$inverse)), o = m$origin, digits = m$digits)
      }))
  })

  list(state = state)
}
