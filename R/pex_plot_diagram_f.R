# PExEasy plots: state diagrams, histories, frame and style --------------------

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
#' @param open For a decision tree, how many levels of linked subtrees (item
#'   106) are drawn open, copied where they are linked (survey L13): `Inf`
#'   (the default) all, `0` none, each linked node then drawn as a circle with
#'   an arrow whose hover text names the node whose branches it takes.
#' @param front For a Markov model with a tree in front ([pex_tree_front()]),
#'   `TRUE` (the default) draws the tree and the states as one picture: the
#'   tree from the left, each end node leading to its state in a column of
#'   the states, and the transitions between the states as arcs beside the
#'   column; `FALSE` draws the state diagram alone.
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
                            shares = NULL, rules = FALSE, open = Inf, front = TRUE) {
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
                                 labels = labels, open = open))
  }
  # A tree in front of the Markov model, drawn with its states (survey L13).
  if (identical(model$type, "markov") && isTRUE(front) && NROW(model$front) > 0L &&
      nrow(model$states) > 0L) {
    return(.pex_front_svg(model, strategy))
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
