# A decision tree in front of a Markov model (item 248) ---------------------------

#' Put a decision tree in front of a Markov model
#'
#' A submodel at another level (item 248): the decision tree `tree` comes
#' first, and each of its end nodes hands its patients to a state of the
#' Markov model `markov`, as a tree with a Markov model at its ends. The
#' result is one Markov model: each strategy's starting shares are the
#' chances of reaching the end nodes that lead to each state, written as
#' the products of the branches' probabilities along their paths, and the
#' tree's costs, QALYs and outcomes in their own units, each node's value
#' times the chance of reaching it, are counted once at the start. As
#' formulas of the tree's parameters, which the model takes, the DSA, the
#' PSA and every other analysis vary the tree and the Markov model together.
#'
#' The tree's branches are chances or labels (a node's single branch);
#' summation and logic nodes are refused, as are trees whose strategies are
#' not the Markov model's. Linked subtrees are copied first. A probability
#' written `C` (or `#`) is one minus its siblings'. The tree's life years
#' are not carried: the Markov model counts life years from its trace. The
#' Markov model's own starting shares are replaced. Parameters,
#' calculations, tables and functions of the same name in both models must
#' be the same. The tree is kept as joined in the model's section `front`,
#' which changes no result, so that [pex_diagram_svg()] draws the tree and the
#' states as one picture (survey L13).
#'
#' @param markov A `pex_model` of type `"markov"`.
#' @param tree A `pex_model` of type `"decision_tree"` with the same
#'   strategies.
#' @param leaves Where each end node of the tree leads: a named character
#'   vector, end node = state, such as `c(Cured = "Well", Relapse = "Sick")`.
#'   Every end node must lead to a state.
#'
#' @return The Markov model with the tree in front.
#' @export
#' @examples
#' t <- pex_example("migraine_tree")
#' ends <- setdiff(t$nodes$name, t$nodes$parent)
#' ends
pex_tree_front <- function(markov, tree, leaves) {
  fn <- "pex_tree_front(): "
  markov <- .pex_read_model(markov, "pex_tree_front")
  tree <- .pex_read_model(tree, "pex_tree_front")
  if (!identical(markov$type, "markov")) {
    stop(fn, "'markov' must be a Markov model.", call. = FALSE)
  }
  if (!identical(tree$type, "decision_tree")) {
    stop(fn, "'tree' must be a decision tree.", call. = FALSE)
  }
  strategies <- markov$strategies$name
  if (!setequal(strategies, tree$strategies$name)) {
    stop(fn, "the tree and the Markov model must have the same strategies.", call. = FALSE)
  }
  tree <- .pex_tree_expand(tree)
  nodes <- tree$nodes
  kind <- nodes$kind %||% character(nrow(nodes))
  kind[is.na(kind)] <- ""
  bad <- which(!kind %in% c("", "label"))
  if (length(bad) > 0L) {
    stop(fn, "node ", .pex_q(nodes$name[bad[1L]]), " is a ", kind[bad[1L]], " node; the tree ",
         "in front of a Markov model takes chance and label nodes.", call. = FALSE)
  }
  ends <- setdiff(nodes$name, nodes$parent)
  if (!is.character(leaves) || is.null(names(leaves)) || anyNA(leaves) ||
      anyDuplicated(names(leaves))) {
    stop(fn, "'leaves' must be a named character vector, end node = state.", call. = FALSE)
  }
  missing <- setdiff(ends, names(leaves))
  if (length(missing) > 0L) {
    stop(fn, "the end node ", .pex_q(missing[1L]), " leads to no state in 'leaves'.",
         call. = FALSE)
  }
  extra <- setdiff(names(leaves), ends)
  if (length(extra) > 0L) {
    stop(fn, .pex_q(extra[1L]), " is not an end node of the tree.", call. = FALSE)
  }
  unknown <- setdiff(leaves, markov$states$name)
  if (length(unknown) > 0L) {
    stop(fn, .pex_q(unknown[1L]), " is not a state of the Markov model.", call. = FALSE)
  }
  x <- .pex_front_inputs(unclass(markov), tree, fn)
  nv <- tree$node_values
  label <- stats::setNames(kind == "label", nodes$name)
  parent <- stats::setNames(nodes$parent, nodes$name)
  wrap <- \(e) paste0("(", e, ")")
  carried <- c(tree$cost_categories$name, "qaly",
               intersect(tree$natural_outcomes$name, markov$natural_outcomes$name))
  shares <- list()
  front <- list()
  for (s in strategies) {
    own <- nv[nv$strategy == s, , drop = FALSE]
    value_of <- function(node, value) {
      e <- own$expression[own$node == node & own$value == value]
      if (length(e) == 0L || !nzchar(trimws(e[1L]))) "" else trimws(e[1L])
    }
    # Each node's probability as a formula: C is one minus its siblings'.
    prob <- function(node) {
      if (isTRUE(label[[parent[[node]]]])) return("1")
      e <- value_of(node, "probability")
      if (e %in% c("C", "#")) {
        sib <- setdiff(nodes$name[nodes$parent == parent[[node]]], node)
        others <- vapply(sib, \(n) value_of(n, "probability"), "")
        if (any(others %in% c("C", "#", ""))) {
          stop(fn, "in ", .pex_q(s), ", the branches of ", .pex_q(parent[[node]]),
               " need every probability but one written.", call. = FALSE)
        }
        return(paste0("1 - ", paste(wrap(others), collapse = " - ")))
      }
      if (!nzchar(e)) {
        stop(fn, "in ", .pex_q(s), ", the branch to ", .pex_q(node), " has no probability.",
             call. = FALSE)
      }
      e
    }
    # The chance of reaching each node, as a product along its path.
    reach <- function(node) {
      path <- character(0)
      while (nzchar(parent[[node]])) {
        path <- c(wrap(prob(node)), path)
        node <- parent[[node]]
      }
      if (length(path) == 0L) "1" else paste(path, collapse = " * ")
    }
    for (st in unique(unname(leaves))) {
      at <- names(leaves)[leaves == st]
      shares[[length(shares) + 1L]] <- data.frame(
        strategy = s, state = st,
        expression = paste(vapply(at, \(n) wrap(reach(n)), ""), collapse = " + "))
    }
    # The tree as joined, for the picture (survey L13): each branch's
    # probability as written, 1 under a label node.
    front[[length(front) + 1L]] <- data.frame(
      strategy = s, node = nodes$name, parent = nodes$parent,
      probability = vapply(nodes$name, function(n) {
        if (!nzchar(parent[[n]])) "" else if (isTRUE(label[[parent[[n]]]])) "1" else
          value_of(n, "probability")
      }, "", USE.NAMES = FALSE),
      state = ifelse(nodes$name %in% names(leaves), unname(leaves[nodes$name]), ""),
      description = nodes$description %||% rep("", nrow(nodes)))
    starts <- unique(unname(leaves))
    for (v in carried) {
      terms <- character(0)
      for (node in nodes$name) {
        e <- value_of(node, v)
        if (!nzchar(e)) next
        r <- reach(node)
        terms <- c(terms, if (identical(r, "1")) wrap(e) else paste0(wrap(r), " * ", wrap(e)))
      }
      if (length(terms) == 0L) next
      total <- paste(terms, collapse = " + ")
      for (st in starts) x$start_values <- .pex_piece_add_term(x$start_values, s, st, v, total)
    }
  }
  x$initial_shares <- do.call(rbind, shares)
  rownames(x$initial_shares) <- NULL
  x$front <- do.call(rbind, front)
  rownames(x$front) <- NULL
  out <- .pex_as_model(x)
  errors <- pex_validate(out)
  errors <- errors[errors$severity == "error", , drop = FALSE]
  if (nrow(errors) > 0L) {
    stop(fn, "the joined model has errors: ",
         paste(utils::head(paste0(errors$section, ": ", errors$message), 3L), collapse = "; "),
         call. = FALSE)
  }
  out
}

# The Markov model with the tree's parameters, calculations, tables,
# functions and cost categories added; the same names must hold the same
# rows.
.pex_front_inputs <- function(x, tree, fn) {
  key <- c(parameters = "name", calculations = "name", functions = "name")
  for (sec in names(key)) {
    add <- tree[[sec]]
    if (!is.data.frame(add) || nrow(add) == 0L) next
    have <- x[[sec]]
    cols <- intersect(names(have), names(add))
    for (k in seq_len(nrow(add))) {
      at <- match(add$name[k], have$name)
      if (is.na(at)) {
        have <- rbind(have, .pex_fill_row(add[k, cols, drop = FALSE], have))
      } else if (!identical(lapply(have[at, cols], unname), lapply(add[k, cols], unname))) {
        stop(fn, "the tree and the Markov model both have ", .pex_q(add$name[k]), " in ",
             sec, ", with different rows.", call. = FALSE)
      }
    }
    x[[sec]] <- have
  }
  tb <- tree$tables
  if (is.data.frame(tb) && nrow(tb) > 0L) {
    for (nm in unique(tb$name)) {
      mine <- x$tables[x$tables$name == nm, , drop = FALSE]
      theirs <- tb[tb$name == nm, names(x$tables), drop = FALSE]
      if (nrow(mine) == 0L) {
        x$tables <- rbind(x$tables, theirs)
      } else if (!identical(lapply(mine, unname), lapply(theirs, unname))) {
        stop(fn, "the tree and the Markov model both have the table ", .pex_q(nm),
             ", with different rows.", call. = FALSE)
      }
    }
  }
  for (k in seq_len(nrow(tree$cost_categories))) {
    if (!tree$cost_categories$name[k] %in% x$cost_categories$name) {
      x$cost_categories <- rbind(x$cost_categories, tree$cost_categories[k, names(
        x$cost_categories), drop = FALSE])
    }
  }
  x
}

# The tree in front (survey L13) changes no result and is only drawn: rows of
# a model that is not a Markov model, or that name strategies or states the
# model does not have, are pointed out.
.pex_check_front <- function(log, model) {
  fr <- model$front
  if (NROW(fr) == 0L) return(invisible(NULL))
  if (!identical(model$type, "markov")) {
    log$add("warning", "Tree in front", "", paste(
      "Only a Markov model draws a tree in front; these rows change nothing."))
    return(invisible(NULL))
  }
  odd <- setdiff(fr$strategy, model$strategies$name)
  if (length(odd) > 0L) {
    log$add("warning", "Tree in front", odd[1L], paste0(
      "The tree in front has rows for ", .pex_q(odd[1L]), ", which is not a strategy; ",
      "the picture leaves them out."))
  }
  st <- fr$state[nzchar(fr$state)]
  odd <- setdiff(st, model$states$name)
  if (length(odd) > 0L) {
    log$add("warning", "Tree in front", odd[1L], paste0(
      "The tree in front leads to ", .pex_q(odd[1L]), ", which is not a state; the ",
      "picture draws no arrow from its end nodes."))
  }
  invisible(NULL)
}

# A Markov model and its tree in front as one picture (survey L13): the tree
# as drawn for a decision tree, each of its end nodes leading to its state in
# a column of the model's states, and the strategy's transitions between the
# states as arcs on the right of the column, their formulas in the hover text
# (the state diagram alone writes them).
.pex_front_svg <- function(model, strategy) {
  fr <- model$front
  own <- fr[fr$strategy == strategy, , drop = FALSE]
  if (nrow(own) == 0L) own <- fr[fr$strategy == fr$strategy[1L], , drop = FALSE]
  x <- unclass(model)
  x$nodes <- data.frame(name = own$node, description = own$description, parent = own$parent,
                        link = "", kind = "")
  x$node_values <- data.frame(strategy = strategy, node = own$node, value = "probability",
                              expression = own$probability)[nzchar(own$parent), , drop = FALSE]
  st <- model$states
  tr <- model$transitions
  tr <- tr[tr$strategy == strategy & tr$from %in% st$name & tr$to %in% st$name &
             tr$from != tr$to & trimws(tr$expression) != "0", , drop = FALSE]
  states <- list(of = stats::setNames(own$state, own$node), names = st$name, dead = st$dead,
                 arcs = tr)
  .pex_tree_diagram_svg(x, strategy, states = states)
}

# The column of states after a tree's end nodes (survey L13), as SVG: `ends`
# has each end node's position (x, y) and its state; `states` the states'
# names, whether each is dead, and the transitions (from, to, expression) to
# draw as arcs. Each state sits level with the end nodes that lead to it, in
# their order, the states no end node leads to below them. Gives the SVG
# and the right, top and bottom edges it needs.
.pex_front_states <- function(ends, states, x_col) {
  bw <- 120
  bh <- 32
  gap <- bh + 22
  nm <- states$names
  reached <- unique(ends$state[ends$state %in% nm])
  order_of <- c(reached, setdiff(nm, reached))
  y <- vapply(order_of, function(s) {
    v <- ends$y[ends$state == s]
    if (length(v)) mean(v) else NA_real_
  }, numeric(1))
  for (k in seq_along(y)) {
    if (is.na(y[k])) y[k] <- if (k == 1L) 0 else y[k - 1L] + gap
    if (k > 1L && y[k] < y[k - 1L] + gap) y[k] <- y[k - 1L] + gap
  }
  names(y) <- order_of
  ink <- .pex_ink
  tip <- function(px, py, dx, dy) {
    l <- sqrt(dx^2 + dy^2)
    ux <- dx / l
    uy <- dy / l
    sprintf("<path d=\"M %.1f %.1f L %.1f %.1f L %.1f %.1f Z\" class=\"ah\"/>", px, py,
            px - 10 * ux - 5 * uy, py - 10 * uy + 5 * ux, px - 10 * ux + 5 * uy,
            py - 10 * uy - 5 * ux)
  }
  feed <- vapply(seq_len(nrow(ends)), function(i) {
    s <- ends$state[i]
    if (!s %in% nm) return("")
    x1 <- ends$x[i] + 14
    x2 <- x_col - bw / 2
    paste0(sprintf("<path d=\"M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f\" class=\"fa\"/>", x1,
                   ends$y[i], (x1 + x2) / 2, ends$y[i], (x1 + x2) / 2, y[[s]], x2 - 8, y[[s]]),
           tip(x2, y[[s]], 1, 0))
  }, "")
  dead <- stats::setNames(states$dead, nm)
  boxes <- vapply(order_of, function(s) {
    paste0("<g><title>", .pex_xml(paste0("State ", s)), "</title>",
           sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%d\" height=\"%d\" rx=\"7\" class=\"%s\"/>",
                   x_col - bw / 2, y[[s]] - bh / 2, bw, bh, if (isTRUE(dead[[s]])) "sd" else "sa"),
           sprintf("<text x=\"%.1f\" y=\"%.1f\" class=\"tn\">%s</text>", x_col, y[[s]] + 4,
                   .pex_svg_text(s, 16L)), "</g>")
  }, "")
  arcs <- states$arcs
  right <- x_col + bw / 2
  reach <- right
  bends <- vapply(seq_len(nrow(arcs)), function(k) {
    a <- y[[arcs$from[k]]]
    b <- y[[arcs$to[k]]]
    # Arcs down on the inside, arcs up further out, so that a pair of states
    # joined both ways shows two arcs.
    out <- 22 + 0.32 * abs(b - a) + if (b < a) 18 else 0
    reach <<- max(reach, right + 0.75 * out + 12)
    ya <- a + if (b > a) 6 else -6
    yb <- b + if (b > a) -6 else 6
    paste0("<g><title>", .pex_xml(paste0(arcs$from[k], " to ", arcs$to[k], ": ",
                                          arcs$expression[k])), "</title>",
           sprintf("<path d=\"M %.1f %.1f C %.1f %.1f %.1f %.1f %.1f %.1f\" class=\"ta\"/>",
                   right, ya, right + out, ya, right + out, yb, right + 8, yb),
           tip(right, yb, -1, 0), "</g>")
  }, "")
  style <- paste0(
    ".fa{fill:none;stroke:", ink[["secondary"]], ";stroke-width:1.5}",
    ".ta{fill:none;stroke:", .pex_palette()[1L], ";stroke-width:1.5}",
    ".ah{fill:", ink[["secondary"]], "}",
    ".sa{fill:#eaf2fc;stroke:", .pex_palette()[1L], ";stroke-width:2}",
    ".sd{fill:#f2f2f2;stroke:", ink[["secondary"]], ";stroke-width:2}")
  list(svg = paste0(paste(feed, collapse = ""), paste(bends, collapse = ""),
                    paste(boxes, collapse = "")),
       style = style, right = reach + 10, top = min(y) - bh, bottom = max(y) + bh)
}
