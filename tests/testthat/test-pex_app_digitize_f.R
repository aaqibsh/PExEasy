# The digitizer of page 6a: a Kaplan-Meier curve read off its figure (D128)

dg_clicks <- function() {
  rbind(c(100, 400), c(600, 400), c(100, 400), c(100, 0))
}

test_that(".pex_dg_map() reads an affine map from the axes' clicks", {
  th <- 3 * pi / 180
  A <- matrix(c(cos(th), sin(th), -sin(th), cos(th)), 2) %*% diag(c(8.5, -380))
  o <- c(120.3, 450.7)
  px <- function(t, s) as.vector(A %*% c(t, s) + o)
  ax <- rbind(px(0, -0.04), px(60, -0.04), px(-2.4, 0), px(-2.4, 1))
  map <- .pex_dg_map(ax, c("0", "60", "0", "1"))
  expect_equal(map$a, A)
  expect_equal(map$origin, o)
  expect_equal(map$inverse, solve(A))
  expect_equal(map$digits, c(2, 4))
  expect_equal(map$top, 1)
  expect_equal(map$time_range, 60)
  expect_equal(.pex_dg_values(map, rbind(px(12, 0.5), px(30, 0.25))),
               rbind(c(12, 0.5), c(30, 0.25)))
  swapped <- .pex_dg_map(ax[c(2, 1, 4, 3), ], c("60", "0", "1", "0"))
  expect_equal(swapped[c("a", "origin", "digits")], map[c("a", "origin", "digits")])
  pct <- .pex_dg_map(ax, c("0", "60", "0", "100"))
  expect_equal(pct$top, 100)
  expect_equal(pct$digits, c(2, 2))
  expect_equal(.pex_dg_values(pct, rbind(px(12, 0.5))), rbind(c(12, 50)))
})

test_that(".pex_dg_map() refuses axes it cannot use, saying what to do", {
  ok <- c("0", "60", "0", "1")
  ax <- dg_clicks()
  missing <- ax
  missing[1, ] <- NA
  expect_error(.pex_dg_map(missing, ok),
               "Set the axes first: click the time axis at the first time.", fixed = TRUE)
  missing <- ax
  missing[3:4, ] <- NA
  expect_error(.pex_dg_map(missing, ok),
               "Set the axes first: click the survival axis at the first survival.",
               fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("0", "", "0", "1")), "Type the second time.", fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("0", "6,5", "0", "1")),
               paste("The second time, '6,5', is not a number: write numbers with a decimal",
                     "point and no thousands separators."), fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("60", "60", "0", "1")),
               paste("The first and second times are the same: type two different times, such",
                     "as the first and last labels of the time axis."), fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("0", "60", "1", "1")),
               paste("The first and second survivals are the same: type two different",
                     "survivals, such as the first and last labels of the survival axis."),
               fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("0", "60", "0", "120")),
               paste("Survival goes from 0 to 1, or 0 to 100 for percentages: the second",
                     "survival, 120, is outside."), fixed = TRUE)
  expect_error(.pex_dg_map(ax, c("0", "60", "-1", "1")),
               "the first survival, -1, is outside.", fixed = TRUE)
  close <- ax
  close[2, ] <- c(103, 400)
  expect_error(.pex_dg_map(close, ok),
               paste("The two clicks on the time axis are 3 pixels apart: click points further",
                     "apart, such as its first and last labels."), fixed = TRUE)
  close <- ax
  close[4, ] <- c(100, 395)
  expect_error(.pex_dg_map(close, ok), "The two clicks on the survival axis are 5 pixels apart",
               fixed = TRUE)
  slanted <- ax
  slanted[4, ] <- c(100 + 400 * cos(pi / 6), 400 - 400 * sin(pi / 6))
  expect_error(.pex_dg_map(slanted, ok),
               paste("The axes as clicked are at 30 degrees to each other, not at right angles:",
                     "click the time axis at two times and the survival axis at two",
                     "survivals."), fixed = TRUE)
})

test_that(".pex_dg_box() writes the points in order, rounded and moved onto the axes", {
  map <- .pex_dg_map(dg_clicks(), c("0", "60", "0", "1"))
  expect_equal(map$digits, c(2, 4))
  px <- rbind(c(350, 200), c(100.5, 1), c(95, 2), c(225, 100), c(225, 160), c(350, 200),
              c(600, 404))
  box <- .pex_dg_box(px, map)
  expect_equal(box$text, paste("0.00\t1.0000", "0.06\t0.9975", "15.00\t0.7500", "15.00\t0.6000",
                               "30.00\t0.5000", "60.00\t0.0000", sep = "\n"))
  expect_equal(box[c("n", "moved", "repeated", "percent")],
               list(n = 6L, moved = 2L, repeated = 1L, percent = FALSE))
  pct <- .pex_dg_map(dg_clicks(), c("0", "60", "0", "100"))
  box <- .pex_dg_box(rbind(c(300, 200), c(300, -4)), pct)
  expect_equal(box$text, "24.00\t100.00\n24.00\t50.00")
  expect_equal(box[c("n", "moved", "percent")], list(n = 2L, moved = 1L, percent = TRUE))
})

test_that(".pex_dg_box() refuses points far outside the axes and names the point", {
  map <- .pex_dg_map(dg_clicks(), c("0", "60", "0", "1"))
  refused <- function(px) tryCatch(.pex_dg_box(px, map), error = function(e) e)
  err <- refused(rbind(c(350, 200), c(40, 200)))
  expect_equal(conditionMessage(err), paste("A point reads time -7.2, left of time 0: remove it",
                                            "(it is shown in red) or set the axes again."))
  expect_equal(err$point, 2L)
  err <- refused(rbind(c(300, -32)))
  expect_equal(conditionMessage(err), paste("A point reads survival 1.08, above 1: remove it",
                                            "(it is shown in red) or set the axes again."))
  expect_equal(err$point, 1L)
  err <- refused(rbind(c(350, 200), c(300, 420), c(300, 100)))
  expect_equal(conditionMessage(err), paste("A point reads survival -0.05, below 0: remove it",
                                            "(it is shown in red) or set the axes again."))
  expect_equal(err$point, 2L)
  err <- refused(rbind(c(350, 200), c(100, 80)))
  expect_equal(conditionMessage(err),
               paste("A point at time 0 reads survival 0.8: a Kaplan-Meier curve starts at 1.",
                     "Remove it (it is shown in red) or set the axes again."))
  expect_equal(err$point, 2L)
  err <- refused(matrix(numeric(0), 0, 2))
  expect_equal(conditionMessage(err),
               "There are no points to put in the box: click the curve first.")
  expect_null(err$point)
})

test_that("the digitizer's server keeps the axes and points and puts them in the box", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    sent <- list()
    drawn <- NULL
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$sendCustomMessage <- function(type, message) {
      if (identical(type, "pex-digitize")) drawn <<- message
    }
    state <- fit_page$digitizer$state
    session$flushReact()
    expect_equal(output$dg_prompt, paste("Choose the figure's image, drop it on the box below or",
                                         "paste a screenshot of it."))
    session$setInputs(dg_image = list(width = 800, height = 500), dg_mode = "axes",
                      dg_t1 = "0", dg_t2 = "60", dg_s1 = "0", dg_s2 = "1")
    expect_equal(output$dg_prompt, "Click the time axis at the first time.")
    session$setInputs(dg_click = list(x = 100, y = 400, r = 8))
    expect_equal(output$dg_prompt, "Click the time axis at the second time.")
    session$setInputs(dg_click = list(x = 600, y = 400, r = 8))
    expect_equal(output$dg_prompt, "Click the survival axis at the first survival.")
    session$setInputs(dg_click = list(x = 100, y = 400, r = 8))
    expect_equal(output$dg_prompt, "Click the survival axis at the second survival.")
    expect_null(sent$dg_mode)
    session$setInputs(dg_click = list(x = 100, y = 0, r = 8))
    expect_equal(state()$axes, dg_clicks(), ignore_attr = TRUE)
    expect_equal(sent$dg_mode$value, "add")
    expect_equal(output$dg_prompt,
                 paste("The axes are set: check them with the pointer, whose time and survival",
                       "show under the figure. Another click sets them anew."))
    expect_equal(drawn$map$digits, c(2, 4))
    expect_equal(drawn$map$o, c(100, 400))
    session$setInputs(dg_t2 = "")
    expect_equal(output$dg_prompt, "Type the second time.")
    expect_null(drawn$map)
    session$setInputs(dg_t2 = "60", dg_mode = "add", dg_click = list(x = 350, y = 200, r = 8))
    expect_equal(output$dg_prompt, "Click the curve at both ends of each drop: 1 point.")
    session$setInputs(dg_click = list(x = 225, y = 100, r = 8))
    session$setInputs(dg_click = list(x = "a", y = 100, r = 8))
    session$setInputs(dg_click = list(x = 900, y = 100, r = 8))
    expect_equal(state()$points, rbind(c(350, 200), c(225, 100)), ignore_attr = TRUE)
    expect_equal(output$dg_prompt, "Click the curve at both ends of each drop: 2 points.")
    session$setInputs(dg_mode = "remove", dg_click = list(x = 352, y = 201, r = 4))
    expect_equal(state()$points, rbind(c(225, 100)), ignore_attr = TRUE)
    expect_equal(output$dg_prompt, "Click a point to remove it: 1 point.")
    session$setInputs(dg_click = list(x = 500, y = 300, r = 4))
    expect_match(output$dg_note$html, "No point within reach of the click.", fixed = TRUE)
    session$setInputs(dg_undo = 1)
    expect_equal(state()$points, rbind(c(350, 200), c(225, 100)), ignore_attr = TRUE)
    session$setInputs(dg_clear = 1)
    expect_equal(nrow(state()$points), 0L)
    expect_equal(output$dg_prompt, "Click a point to remove it: no points.")
    session$setInputs(dg_undo = 2)
    session$setInputs(dg_put = 1)
    expect_equal(sent$rb_points$value, "15.00\t0.7500\n30.00\t0.5000")
    expect_false(sent$rb_percent$value)
    expect_match(output$dg_note$html,
                 paste("Put 2 points in the box: times 15 to 30, survival 0.5 to 0.75.",
                       "Percentages is unticked, as the survival axis goes to 1."), fixed = TRUE)
    session$setInputs(dg_mode = "add", dg_click = list(x = 40, y = 200, r = 8))
    session$setInputs(dg_put = 2)
    expect_match(output$dg_note$html, "A point reads time -7.2, left of time 0", fixed = TRUE)
    expect_equal(state()$bad, 3L)
    expect_equal(drawn$bad, 2L)
    session$setInputs(dg_click = list(x = 300, y = 100, r = 8))
    expect_null(state()$bad)
    expect_null(drawn$bad)
    session$setInputs(dg_mode = "axes", dg_click = list(x = 110, y = 410, r = 8))
    expect_equal(state()$next_axis, 2L)
    expect_equal(state()$axes[1, ], c(110, 410), ignore_attr = TRUE)
    expect_true(all(is.na(state()$axes[2:4, ])))
    session$setInputs(dg_image = list(width = 640, height = 480))
    expect_equal(state()$image, c(640, 480))
    expect_equal(nrow(state()$points), 0L)
    expect_equal(length(state()$undo), 0L)
    expect_true(all(is.na(state()$axes)))
    session$setInputs(dg_image = list(width = -1, height = 480))
    expect_equal(state()$image, c(640, 480))
  })
})

test_that("the digitizer is in the card Data for published curves, with no file input", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_dg_ui())
  for (id in c("dg_mode", "dg_t1", "dg_t2", "dg_s1", "dg_s2", "dg_prompt", "dg_undo", "dg_clear",
               "dg_put", "dg_note")) {
    expect_match(html, paste0('id="', id, '"'), fixed = TRUE)
  }
  expect_match(html, 'class="pex-digitizer"', fixed = TRUE)
  expect_match(html, 'data-pex-dg="choose"', fixed = TRUE)
  expect_false(grepl('type="file"', html, fixed = TRUE))
  fit <- as.character(.pex_fit_ui())
  pos <- function(x) regexpr(x, fit, fixed = TRUE)
  expect_true(pos('id="fit_file"') < pos('class="pex-digitizer"'))
  expect_true(pos('class="pex-digitizer"') < pos('id="rb_name"'))
  expect_match(fit, "Read the curve off its figure below, or with a digitizer", fixed = TRUE)
  expect_true("pexeasy/pex-digitize.js" %in% unlist(.pex_ui()))
  expect_match(paste(.pex_guided_text$fit, collapse = " "), "Read the curve off its figure",
               fixed = TRUE)
})

dg_trace_axes <- function() {
  rbind(c(10, 222.5), c(191, 222.5), c(7, 222.5), c(7, 26.5))
}

# Pixels drawn in a matrix (rows and columns counted from 0), and the runs
# of each column of a region, as the browser sends them.
dg_draw <- function(img, rows, cols) {
  img[rows + 1, cols + 1] <- TRUE
  img
}

dg_runs <- function(img, region) {
  lapply(region[1]:region[3], function(col) {
    r <- rle(img[region[2]:region[4] + 1, col + 1])
    ends <- cumsum(r$lengths)
    as.vector(rbind(ends - r$lengths + 1, ends)[, r$values, drop = FALSE]) + region[2] - 1
  })
}

# Three steps 3 pixels thick, with drops at columns 60 and 120, a mark of
# censoring at 80, a bump at 85 and 86, a gap from 100 to 104, and an end
# at 159.
dg_curve <- function() {
  img <- matrix(FALSE, 250, 250)
  img <- dg_draw(img, 40:42, 10:59)
  img <- dg_draw(img, 40:92, 60:61)
  img <- dg_draw(img, 90:92, setdiff(62:119, c(85:86, 100:104)))
  img <- dg_draw(img, 89:91, 85:86)
  img <- dg_draw(img, 86:96, 80)
  img <- dg_draw(img, 90:142, 120:121)
  dg_draw(img, 140:142, 122:159)
}

test_that(".pex_dg_region() gives the pixels a trace looks at, or says why it cannot trace", {
  ax <- dg_trace_axes()
  map <- .pex_dg_map(ax, c("0", "60", "0", "1"))
  expect_equal(.pex_dg_region(map, ax, c(250, 250)), c(10, 20, 209, 219))
  expect_equal(.pex_dg_region(map, ax, c(200, 250)), c(10, 20, 199, 219))
  pct <- .pex_dg_map(ax, c("0", "60", "0", "50"))
  expect_equal(.pex_dg_region(pct, ax, c(250, 250)), c(10, 0, 209, 219))
  across <- paste("Tracing needs the time axis across the figure, from left to right, and the",
                  "survival axis up it: click the points of this figure instead.")
  expect_error(.pex_dg_region(.pex_dg_map(ax, c("60", "0", "0", "1")), ax, c(250, 250)),
               across, fixed = TRUE)
  expect_error(.pex_dg_region(.pex_dg_map(ax, c("0", "60", "1", "0")), ax, c(250, 250)),
               across, fixed = TRUE)
  up <- rbind(c(100, 400), c(100, 0), c(100, 400), c(600, 400))
  expect_error(.pex_dg_region(.pex_dg_map(up, c("0", "60", "0", "1")), up, c(800, 500)),
               across, fixed = TRUE)
  small <- ax
  small[2, ] <- c(25, 222.5)
  expect_error(.pex_dg_region(.pex_dg_map(small, c("0", "60", "0", "1")), small, c(250, 250)),
               "The axes leave too small a part of the figure to trace: set them again.",
               fixed = TRUE)
})

test_that(".pex_dg_trace() follows a curve through marks, gaps and drops to both sides", {
  region <- c(10, 20, 209, 219)
  runs <- dg_runs(dg_curve(), region)
  traced <- .pex_dg_trace(runs, region, c(70.4, 91.2))
  expect_equal(traced$steps, data.frame(x0 = c(10.5, 62.5, 87.5, 122.5),
                                        x1 = c(59.5, 86.5, 119.5, 159.5),
                                        y = c(41.5, 2194 / 24, 91.5, 141.5)))
  expect_equal(traced$stopped, c(FALSE, TRUE))
  expect_equal(.pex_dg_trace(lapply(runs, as.list), region, c(70.4, 91.2)), traced)
  expect_equal(.pex_dg_trace(runs, region, c(70.4, 97)), traced)
  img <- matrix(FALSE, 250, 250)
  img <- dg_draw(img, 40:42, 30:59)
  img <- dg_draw(img, 40:92, 60:61)
  img <- dg_draw(img, 90:92, 62:209)
  traced <- .pex_dg_trace(dg_runs(img, region), region, c(60.5, 70))
  expect_equal(traced$steps, data.frame(x0 = c(30.5, 62.5), x1 = c(59.5, 209.5),
                                        y = c(41.5, 91.5)))
  expect_equal(traced$stopped, c(TRUE, FALSE))
})

test_that(".pex_dg_trace() refuses runs it cannot read and clicks off the curve", {
  region <- c(10, 20, 209, 219)
  runs <- dg_runs(dg_curve(), region)
  unread <- "The figure's pixels could not be read: choose the image again."
  expect_error(.pex_dg_trace(runs[-1], region, c(70.4, 91.2)), unread, fixed = TRUE)
  for (column in list(c(40, 42, 50), c(10, 12), c(42, 40), c(40, 42, 42, 45), c(40.5, 42),
                      list("a", "b"))) {
    bad <- runs
    bad[[5]] <- column
    expect_error(.pex_dg_trace(bad, region, c(70.4, 91.2)), unread, fixed = TRUE)
  }
  expect_error(.pex_dg_trace(runs, region, c(5, 50)),
               "Click the curve inside the dashed box: tracing looks only there.", fixed = TRUE)
  expect_error(.pex_dg_trace(runs, region, c(70.4, 97.5)),
               "There is no curve at the click: click on the curve's line.", fixed = TRUE)
  line <- dg_draw(matrix(FALSE, 250, 250), 30:200, 100:101)
  expect_error(.pex_dg_trace(dg_runs(line, region), region, c(100.5, 120)),
               "Click on a flat part of the curve, not on a drop or a mark.", fixed = TRUE)
})

test_that(".pex_dg_steps_points() gives both ends of each drop, from time 0", {
  map <- .pex_dg_map(dg_clicks(), c("0", "60", "0", "1"))
  steps <- data.frame(x0 = c(60.5, 88.5, 140.5, 260.5), x1 = c(80.5, 138.5, 258.5, 400.5),
                      y = c(0.5, 1.5, 100.5, 200.5))
  expect_equal(.pex_dg_steps_points(steps, map),
               rbind(c(100, 1.5), c(139.5, 1.5), c(139.5, 100.5), c(259.5, 100.5),
                     c(259.5, 200.5), c(400.5, 200.5)), ignore_attr = TRUE)
  expect_equal(.pex_dg_steps_points(steps[4, ], map), rbind(c(260.5, 200.5), c(400.5, 200.5)),
               ignore_attr = TRUE)
  expect_equal(nrow(.pex_dg_steps_points(steps[1, ], map)), 0L)
  th <- 3 * pi / 180
  A <- matrix(c(cos(th), sin(th), -sin(th), cos(th)), 2) %*% diag(c(8.5, -380))
  o <- c(120.3, 450.7)
  px <- function(t, s) as.vector(A %*% c(t, s) + o)
  slanted <- .pex_dg_map(rbind(px(0, -0.04), px(60, -0.04), px(-2.4, 0), px(-2.4, 1)),
                         c("0", "60", "0", "1"))
  points <- .pex_dg_steps_points(data.frame(x0 = 100.5, x1 = 300.5, y = 80.5), slanted)
  expect_equal(.pex_dg_values(slanted, points)[1, 1], 0)
  expect_equal(points[, 2], c(80.5, 80.5))
  expect_equal(points[2, 1], 300.5)
})

test_that(".pex_dg_trace_note() says what was traced and where it stopped", {
  map <- .pex_dg_map(dg_clicks(), c("0", "60", "0", "1"))
  traced <- rbind(c(100, 0), c(225, 0), c(225, 100), c(350, 100), c(350, 200), c(485.5, 200))
  expect_equal(.pex_dg_trace_note(traced, 6L, c(FALSE, FALSE), map),
               "Traced the curve from time 0 to 46.3: 2 drops, 6 points added.")
  again <- "If the curve goes on after time 46.3, click it there to trace on, or click its points."
  expect_equal(.pex_dg_trace_note(traced, 4L, c(TRUE, TRUE), map),
               paste("Traced the curve from time 0 to 46.3: 2 drops, 4 points added (2 already",
                     "there).", again))
  expect_equal(.pex_dg_trace_note(traced, 0L, c(FALSE, TRUE), map),
               paste("Traced the curve from time 0 to 46.3: 2 drops, no points added (6 already",
                     "there).", again))
  hidden <- rbind(c(150, 100), c(225, 100), c(225, 200), c(300, 200))
  expect_equal(.pex_dg_trace_note(hidden, 4L, c(TRUE, FALSE), map),
               paste("Traced the curve from time 6 to 24: 1 drop, 4 points added. It stopped at",
                     "time 6 going left, where the curve is hidden or broken: click the curve",
                     "before that time to trace on, or click its points."))
  expect_equal(.pex_dg_trace_note(hidden[1:2, ], 1L, c(FALSE, FALSE), map),
               "Traced the curve from time 6 to 15: no drops, 1 point added (1 already there).")
})

test_that("the digitizer's server traces a curve from the runs the browser sends", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  html <- as.character(.pex_dg_ui())
  pos <- function(x) regexpr(x, html, fixed = TRUE)
  expect_true(pos('value="axes"') < pos('value="trace"'))
  expect_true(pos('value="trace"') < pos('value="add"'))
  expect_match(html, "Trace a curve", fixed = TRUE)
  region <- c(10, 20, 209, 219)
  runs <- dg_runs(dg_curve(), region)
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    drawn <- NULL
    session$sendCustomMessage <- function(type, message) {
      if (identical(type, "pex-digitize")) drawn <<- message
    }
    state <- fit_page$digitizer$state
    session$setInputs(dg_image = list(width = 250, height = 250), dg_mode = "trace",
                      dg_t1 = "0", dg_t2 = "60", dg_s1 = "0", dg_s2 = "1")
    first <- "Set the axes first: click the time axis at the first time."
    expect_equal(output$dg_prompt, first)
    session$setInputs(dg_click = list(x = 70.4, y = 91.2, r = 8))
    expect_match(output$dg_note$html, first, fixed = TRUE)
    session$setInputs(dg_mode = "remove", dg_click = list(x = 70.4, y = 91.2, r = 8))
    expect_match(output$dg_note$html, "No point within reach of the click.", fixed = TRUE)
    session$setInputs(dg_mode = "trace", dg_trace = list(x = 70.4, y = 91.2, runs = runs))
    expect_match(output$dg_note$html, first, fixed = TRUE)
    expect_equal(nrow(state()$points), 0L)
    session$setInputs(dg_mode = "axes")
    for (i in 1:4) {
      ax <- dg_trace_axes()[i, ]
      session$setInputs(dg_click = list(x = ax[1], y = ax[2], r = 8))
    }
    expect_null(drawn$region)
    session$setInputs(dg_mode = "trace")
    expect_equal(drawn$region, region)
    expect_equal(output$dg_prompt, "Click a curve to trace it: no points.")
    session$setInputs(dg_trace = list(x = 70.4, y = 91.2, runs = lapply(runs, as.list)))
    expect_equal(state()$points,
                 rbind(c(10.5, 41.5), c(61, 41.5), c(61, 2194 / 24), c(87, 2194 / 24),
                       c(121, 91.5), c(121, 141.5), c(159.5, 141.5)), ignore_attr = TRUE)
    expect_match(output$dg_note$html,
                 paste("Traced the curve from time 0.2 to 49.6: 3 drops, 7 points added (1",
                       "already there). If the curve goes on after time 49.6, click it there",
                       "to trace on, or click its points."), fixed = TRUE)
    expect_equal(output$dg_prompt, "Click a curve to trace it: 7 points.")
    expect_equal(nrow(drawn$points), 7L)
    session$setInputs(dg_trace = list(x = 70.4, y = 91.2, runs = runs))
    expect_equal(nrow(state()$points), 7L)
    expect_match(output$dg_note$html, "3 drops, no points added (8 already there).",
                 fixed = TRUE)
    expect_equal(length(state()$undo), 1L)
    session$setInputs(dg_undo = 1)
    expect_equal(nrow(state()$points), 0L)
    session$setInputs(dg_trace = list(x = 70.4, y = 91.2, runs = runs[-1]))
    expect_match(output$dg_note$html, "pixels could not be read: choose the image again.",
                 fixed = TRUE)
    session$setInputs(dg_t1 = "60", dg_t2 = "0")
    across <- "Tracing needs the time axis across the figure, from left to right"
    expect_match(output$dg_prompt, across, fixed = TRUE)
    expect_null(drawn$region)
    session$setInputs(dg_trace = list(x = 70.4, y = 91.2, runs = runs))
    expect_match(output$dg_note$html, across, fixed = TRUE)
    expect_equal(nrow(state()$points), 0L)
    session$setInputs(dg_t1 = "0", dg_t2 = "60", dg_mode = "add")
    expect_null(drawn$region)
  })
})
