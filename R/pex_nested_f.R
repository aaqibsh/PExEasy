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
#' be the same.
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
