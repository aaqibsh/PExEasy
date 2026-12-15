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
