# PExEasy decision trees (D119) ------------------------------------------------------
#
# A decision tree compares strategies over one episode. Everyone in a strategy
# starts at the first node of the tree (the root); every other node is reached
# from its parent with the probability of its branch, and the values of a
# node count for everyone who reaches it. The strategies share the tree: a row
# of `node_values` without a strategy applies to every strategy, and a node
# without a probability in a strategy is 0 there. A strategy's expected value
# is the sum over the nodes of the share of its cohort that reaches each node
# times the value there.

# The values a node can have, in the order of `node_values`.
.pex_tree_value_names <- \(cats, outs = character()) c("probability", cats, "qaly", "ly", outs)

# Rows with nothing in them are dropped.
.pex_norm_nodes <- function(x) {
  out <- .pex_named_df(x, "nodes")
  .pex_rows(out, nzchar(out$name) | nzchar(out$description) | nzchar(out$parent) |
              nzchar(out$link) | nzchar(out$kind))
}

# The kinds of a node (item 185): a chance node (blank), whose branches'
# probabilities add up to 1; a summation node ("sum"), all of whose branches
# happen, each probability a multiplier of the share that reaches it (1 when
# blank), adding up to anything, such as a node counting events of a dynamic
# cohort; a label node ("label"), with one branch that everyone takes, to
# annotate a path; and a logic node ("logic", item 219), whose branches carry
# conditions in place of probabilities, the first that holds taken, "C" for
# otherwise.
.pex_node_kinds <- c("", "sum", "label", "logic")

# Linked subtrees (item 106): a node with a `link` takes the branches of the
# node it names (its template), which are not written again: before the
# checks and the run, the template's branches, and the nodes below them, are
# copied under the linked node, named "<node> (<linked node>)", with the
# template's probabilities and values; a row of node_values for a copied name
# replaces the template's (a local difference). A copied node that is itself
# linked is expanded in the next pass, up to 20 deep; `levels` passes at
# most, each a level of links (survey L13: a picture opened level by level),
# the links not opened left in place. Problems go to `log` (the checks), else
# stop the run; the model is returned unexpanded then.
.pex_tree_expand <- function(model, log = NULL, levels = Inf) {
  nodes <- model$nodes
  link <- nodes$link %||% character(nrow(nodes))
  link[is.na(link)] <- ""
  if (!any(nzchar(link))) return(model)
  problem <- function(node, ...) {
    msg <- paste0("Node ", .pex_q(node), ": ", ...)
    if (is.null(log)) stop("The model has errors; run pex_validate() for details.", call. = FALSE)
    log$add("error", "Tree", node, msg)
    NULL
  }
  nv <- model$node_values
  for (pass in seq_len(21L)) {
    linked <- which(nzchar(link))
    if (length(linked) == 0L || pass > levels) break
    if (pass == 21L) {
      return(problem(nodes$name[linked[1L]], "its links nest more than 20 deep or lead ",
                     "round in a loop.") %||% model)
    }
    # A pass copies the subtrees as they stood at its start, so that each
    # level of links is a pass whatever the order of the rows (survey L13),
    # and a template whose subtree holds a node linked and opened earlier in
    # the pass is copied with that node's link, not with its link and its new
    # branches (which the checks then refused).
    nodes0 <- nodes
    link0 <- link
    for (k in linked) {
      from <- nodes0$name[k]
      template <- link0[k]
      if (!template %in% nodes0$name) {
        return(problem(from, "it takes the branches of ", .pex_q(template), ", which is not ",
                       "a node of the tree.") %||% model)
      }
      if (any(nodes0$parent == from)) {
        return(problem(from, "a node that takes another node's branches has no branches ",
                       "of its own; delete them or its link.") %||% model)
      }
      below <- template
      repeat {
        more <- setdiff(nodes0$name[nodes0$parent %in% below], below)
        if (length(more) == 0L) break
        below <- c(below, more)
      }
      if (from %in% below) {
        return(problem(from, "it takes the branches of ", .pex_q(template), ", which is the ",
                       "node or a node above it, so the copy would never end.") %||% model)
      }
      copied <- nodes0$name[nodes0$name %in% setdiff(below, template)]
      if (length(copied) == 0L) {
        return(problem(from, "it takes the branches of ", .pex_q(template), ", which has ",
                       "none.") %||% model)
      }
      new_names <- paste0(copied, " (", from, ")")
      clash <- intersect(new_names, nodes$name)
      if (length(clash) > 0L) {
        return(problem(from, "the copy of its branches would be called ", .pex_q(clash[1L]),
                       ", which another node is called.") %||% model)
      }
      at <- match(copied, nodes0$name)
      rows <- nodes0[at, , drop = FALSE]
      rename <- stats::setNames(new_names, copied)
      rows$parent <- ifelse(rows$parent == template, from, unname(rename[rows$parent]))
      rows$name <- new_names
      nodes <- rbind(nodes, rows)
      link <- c(link, link0[at])
      link[k] <- ""
      # The template's values, except where the copy has its own (local).
      add <- nv[nv$node %in% copied, , drop = FALSE]
      add$node <- unname(rename[add$node])
      own <- paste(nv$strategy, nv$node, nv$value, sep = "\r")
      add <- add[!paste(add$strategy, add$node, add$value, sep = "\r") %in% own, , drop = FALSE]
      nv <- rbind(nv, add)
    }
  }
  nodes$link <- link
  x <- unclass(model)
  x$nodes <- nodes
  x$node_values <- nv
  .pex_as_model(x)
}

# The links between the nodes: each node's parent (its row; 0 for a node
# without one, NA for an unknown name), the nodes without a parent (`roots`),
# each node's children in the order of the table, and, with exactly one root,
# the nodes the root reaches (`walk`), each after its parent and before its
# younger siblings. A node is visited only from its parent, so the walk ends
# even when the parents of some nodes lead round in a loop.
.pex_tree_parts <- function(nodes) {
  n <- nrow(nodes)
  parent <- match(nodes$parent, nodes$name)
  parent[!nzchar(nodes$parent)] <- 0L
  roots <- which(parent %in% 0L)
  linked <- which(parent %in% seq_len(n))
  children <- unname(split(linked, factor(parent[linked], levels = seq_len(n))))
  walk <- integer(0)
  if (length(roots) == 1L) {
    stack <- roots
    while (length(stack) > 0L) {
      walk <- c(walk, stack[1L])
      stack <- c(children[[stack[1L]]], stack[-1L])
    }
  }
  list(parent = parent, roots = roots, children = children, walk = walk)
}

# The links of a tree that can be used, with its `root`, or NULL: the names
# are empty or used twice, there is no root or more than one, or some nodes
# cannot be reached from the root (an unknown parent or a loop).
.pex_tree <- function(nodes) {
  if (nrow(nodes) == 0L || !all(nzchar(nodes$name)) || anyDuplicated(nodes$name) > 0L) {
    return(NULL)
  }
  parts <- .pex_tree_parts(nodes)
  if (length(parts$walk) != nrow(nodes)) return(NULL)
  c(parts, list(root = parts$roots))
}

# How the formula of a row of `node_values` is named in messages.
.pex_tree_where <- function(nv, cats) {
  v <- nv$value
  what <- ifelse(v == "probability", "Probability",
                 ifelse(v == "qaly", "QALYs",
                        ifelse(v == "ly", "Life years",
                               paste(ifelse(v %in% cats, "Cost", "Value"), .pex_q(v)))))
  paste0(what, " of ", .pex_q(nv$node), " (strategy ", .pex_q(nv$strategy), ")")
}

# Stops the analyses that need time or health states, which a tree has not.
.pex_assert_not_tree <- function(model, fn, why) {
  if (identical(model$type, "decision_tree")) {
    stop(fn, "() is not available for decision trees: ", why, ".", call. = FALSE)
  }
}

.pex_tree_no_time <- paste("a decision tree has no time, so its formulas cannot use cycle,",
                           "time, cycle_length, cycle_in_state or time_in_state, directly",
                           "or through a calculation.")

# Checks ------------------------------------------------------------------------------

.pex_check_tree_structure <- function(model) {
  log <- .pex_new_log()
  # Linked subtrees are checked as they run, copied (item 106).
  model <- .pex_tree_expand(model, log)
  .pex_check_settings(log, model)
  .pex_check_timed_changes(log, model)
  .pex_check_strategies(log, model)
  .pex_check_categories(log, model)
  .pex_check_natural_outcomes(log, model)
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  .pex_check_names(log, "Parameters", "Parameter, calculation and table", c(par, calc, tbl))
  .pex_check_identifiers(log, "Parameters", "Parameter", par)
  .pex_check_identifiers(log, "Calculations", "Calculation", calc)
  .pex_check_identifiers(log, "Tables", "Table", tbl)
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_check_expected(log, model)
  .pex_check_tables(log, model)
  .pex_check_tree_nodes(log, model)
  .pex_check_tree_values(log, model)
  comp <- .pex_tree_compile(model, log)
  deps <- lapply(comp$calc_expr, \(e) if (is.null(e)) character() else all.vars(e))
  ord <- .pex_calc_order(calc, deps)
  if (length(ord$cyclic) > 0L) {
    log$add("error", "Calculations", paste(ord$cyclic, collapse = ", "),
            "These calculations depend on each other in a circular way: ",
            paste(.pex_q(ord$cyclic), collapse = ", "), ".")
  } else {
    .pex_check_tree_time(log, model, comp, deps, ord$order)
  }
  .pex_check_tree_missing(log, model)
  # A formula with an error would hide what it uses.
  if (!any(vapply(log$rows, `[`, "", 1L) == "error")) {
    .pex_check_unused(log, model, comp$value_expr, deps)
  }
  .pex_check_scenarios(log, model)
  .pex_check_subgroups(log, model)
  .pex_check_parameter_groups(log, model)
  .pex_check_budget(log, model)
  .pex_log_df(log)
}

# One root that reaches every node, through parents that are nodes of the
# tree, and names that can be used.
.pex_check_tree_nodes <- function(log, model) {
  nodes <- model$nodes
  if (nrow(nodes) == 0L) {
    log$add("error", "Tree", "", "The tree has no nodes: add the first node, where everyone ",
            "starts, and the chance events that follow it.")
    return(invisible())
  }
  names_ok <- all(nzchar(nodes$name)) && anyDuplicated(nodes$name) == 0L
  .pex_check_names(log, "Tree", "Node", nodes$name)
  parts <- .pex_tree_parts(nodes)
  unknown <- which(is.na(parts$parent))
  for (k in unknown) {
    log$add("error", "Tree", nodes$name[k], "Node ", .pex_q(nodes$name[k]), ": its parent ",
            .pex_q(nodes$parent[k]), " is not a node of the tree.")
  }
  roots <- parts$roots
  if (length(roots) == 0L) {
    log$add("error", "Tree", "", "No node is the first of the tree: the first node, where ",
            "everyone starts, has no parent.")
  } else if (length(roots) > 1L) {
    log$add("error", "Tree", paste(nodes$name[roots], collapse = ", "), "Nodes ",
            .pex_and(.pex_q(nodes$name[roots])), " have no parent: only the first node of ",
            "the tree, where everyone starts, has none.")
  } else if (length(unknown) == 0L && names_ok) {
    lost <- setdiff(seq_len(nrow(nodes)), parts$walk)
    if (length(lost) > 0L) {
      log$add("error", "Tree", paste(nodes$name[lost], collapse = ", "),
              if (length(lost) == 1L) "Node " else "Nodes ", .pex_and(.pex_q(nodes$name[lost])),
              " cannot be reached from the first node ", .pex_q(nodes$name[roots]),
              ": going from parent to parent leads round in a loop.")
    }
  }
  if (nrow(nodes) == 1L && length(roots) == 1L) {
    log$add("warning", "Tree", nodes$name, "The tree has one node, so everyone ends where ",
            "they start: add the chance events that follow it.")
  }
  # Summation and label nodes (item 185).
  kind <- nodes$kind %||% rep("", nrow(nodes))
  for (k in which(!kind %in% .pex_node_kinds)) {
    log$add("error", "Tree", nodes$name[k], "Node ", .pex_q(nodes$name[k]), ": its kind ",
            .pex_q(kind[k]), " is not one of blank (a chance node), \"sum\" (all its branches ",
            "happen), \"label\" (one branch) or \"logic\" (the first branch whose condition ",
            "holds).")
  }
  n_children <- tabulate(match(nodes$parent, nodes$name), nrow(nodes))
  for (k in which(kind == "label" & n_children != 1L)) {
    log$add("error", "Tree", nodes$name[k], "Node ", .pex_q(nodes$name[k]), " is a label ",
            "node, so it needs exactly one branch; it has ", n_children[k], ".")
  }
  for (k in which(kind == "sum" & n_children == 0L)) {
    log$add("error", "Tree", nodes$name[k], "Node ", .pex_q(nodes$name[k]), " is a summation ",
            "node, so it needs branches.")
  }
  for (k in which(kind == "logic" & n_children < 2L)) {
    log$add("error", "Tree", nodes$name[k], "Node ", .pex_q(nodes$name[k]), " is a logic node, ",
            "so it needs two or more branches, each with a condition.")
  }
}

# Known strategies, nodes and values, one row per strategy, node and value,
# C only among probabilities and at most once among the branches of a node,
# and no probability for the root.
.pex_check_tree_values <- function(log, model) {
  nv <- model$node_values
  if (nrow(nv) == 0L) return(invisible())
  cats <- model$cost_categories$name
  values <- .pex_tree_value_names(cats, model$natural_outcomes$name)
  known <- list(strategy = model$strategies$name, node = model$nodes$name)
  for (col in names(known)) {
    for (k in which(!nv[[col]] %in% known[[col]])) {
      log$add("error", "Tree values", nv[[col]][k], "Tree values row ", k, ": unknown ", col,
              " ", .pex_q(nv[[col]][k]), ".")
    }
  }
  for (k in which(!nv$value %in% values)) {
    log$add("error", "Tree values", nv$value[k], "Tree values row ", k, ": ",
            .pex_q(nv$value[k]), " is not a valid value here; use ",
            paste(.pex_q(values), collapse = ", "), ".")
  }
  for (k in which(duplicated(paste(nv$strategy, nv$node, nv$value, sep = "\r")))) {
    log$add("error", "Tree values", nv$node[k], "There is a duplicate value ",
            .pex_q(nv$value[k]), " for node ", .pex_q(nv$node[k]), " in strategy ",
            .pex_q(nv$strategy[k]), ".")
  }
  where <- .pex_tree_where(nv, cats)
  comp <- nv$expression %in% c("C", "#")
  prob <- nv$value == "probability"
  for (k in which(comp & !prob)) {
    log$add("error", "Tree values", where[k], where[k], ": C is for probabilities only, ",
            "where it is 1 minus the probabilities of the other branches.")
  }
  nodes <- model$nodes
  roots <- nodes$name[!nzchar(nodes$parent)]
  if (length(roots) == 1L) {
    for (k in which(prob & nv$node == roots)) {
      log$add("error", "Tree values", where[k], where[k], ": ", .pex_q(roots), " is the ",
              "first node, where everyone starts, so it cannot have a probability.")
    }
  }
  parent <- nodes$parent[match(nv$node, nodes$name)]
  # Under a summation or label node no probability is a complement (item 185).
  parent_kind <- (nodes$kind %||% rep("", nrow(nodes)))[match(parent, nodes$name)]
  for (k in which(comp & prob & parent_kind %in% c("sum", "label"))) {
    log$add("error", "Tree values", where[k], where[k], ": ", .pex_q(parent[k]), " is a ",
            if (parent_kind[k] == "sum") "summation" else "label", " node, whose branches ",
            "need no complement ('C'): ", if (parent_kind[k] == "sum") {
              "give each a multiplier, or leave it blank for 1."
            } else "its one branch is always taken.")
  }
  branch <- comp & prob & !is.na(parent) & nzchar(parent)
  n_comp <- table(paste(nv$strategy, parent, sep = "\r")[branch])
  for (key in names(n_comp)[n_comp > 1L]) {
    parts <- strsplit(key, "\r", fixed = TRUE)[[1L]]
    log$add("error", "Tree values", parts[2L], "The branches of ", .pex_q(parts[2L]),
            " have more than one complement ('C') in strategy ", .pex_q(parts[1L]),
            "; use it once.")
  }
}

# Parses and checks the formulas of the calculations and of `node_values`
# (NULL where a formula cannot be read, and for C). The time variables are
# known names here, so that .pex_check_tree_time() can say why a tree cannot
# use them.
.pex_tree_compile <- function(model, log = NULL) {
  calc <- model$calculations$name
  symbols <- c(model$parameters$name, calc, .pex_time_vars)
  tables <- unique(model$tables$name)
  defs <- .pex_function_defs(model)
  try_formula <- function(text, where, section) {
    tryCatch({
      e <- .pex_expand_functions(.pex_parse(text, where), defs, where)
      .pex_check_ast(e, symbols, tables, where)
      e
    }, error = function(err) {
      if (!is.null(log)) log$add("error", section, where, conditionMessage(err))
      NULL
    })
  }
  calc_expr <- lapply(seq_along(calc), function(k) {
    try_formula(model$calculations$expression[k], paste0("Calculation ", .pex_q(calc[k])),
                "Calculations")
  })
  nv <- model$node_values
  where <- .pex_tree_where(nv, model$cost_categories$name)
  comp <- nv$expression %in% c("C", "#")
  value_expr <- lapply(seq_len(nrow(nv)), function(k) {
    if (comp[k]) return(NULL)
    try_formula(nv$expression[k], where[k], "Tree values")
  })
  list(calc_expr = calc_expr, value_expr = value_expr, value_where = where, value_comp = comp)
}

# Calculations and formulas of node values that use the time, directly or
# through calculations; `order` is a topological order of the calculations.
.pex_check_tree_time <- function(log, model, comp, deps, order) {
  calc <- model$calculations$name
  timed <- .pex_calc_depends(calc, deps, order, .pex_time_vars)
  for (k in which(timed)) {
    log$add("error", "Calculations", calc[k], "Calculation ", .pex_q(calc[k]), ": ",
            .pex_tree_no_time)
  }
  for (k in seq_along(comp$value_expr)) {
    v <- all.vars(comp$value_expr[[k]])
    if (any(v %in% .pex_time_vars) || any(timed[match(intersect(v, calc), calc)])) {
      log$add("error", "Tree values", comp$value_where[k], comp$value_where[k], ": ",
              .pex_tree_no_time)
    }
  }
}

# Nodes other than the root without a probability in some strategies, which
# makes it 0 there: named once, with those strategies.
.pex_check_tree_missing <- function(log, model) {
  nodes <- model$nodes
  nv <- model$node_values
  strategies <- model$strategies$name
  kind <- nodes$kind %||% rep("", nrow(nodes))
  parent_kind <- kind[match(nodes$parent, nodes$name)]
  # A summation node's branch without a probability counts once, a label
  # node's branch is always taken (item 185).
  for (k in which(parent_kind %in% "label")) {
    given <- nv$value == "probability" & nv$node == nodes$name[k]
    if (any(given)) {
      log$add("warning", "Tree values", nodes$name[k], "Node ", .pex_q(nodes$name[k]),
              " follows the label node ", .pex_q(nodes$parent[k]), ", so everyone takes it: ",
              "its probability is not used.")
    }
  }
  chance <- nzchar(nodes$name) & nzchar(nodes$parent) & !parent_kind %in% c("sum", "label")
  for (nm in unique(nodes$name[chance])) {
    lacking <- setdiff(strategies, nv$strategy[nv$value == "probability" & nv$node == nm])
    if (length(lacking) == 0L) next
    where <- if (length(lacking) > 1L && length(lacking) == length(strategies)) {
      "in any strategy"
    } else {
      paste0("in ", if (length(lacking) == 1L) "strategy " else "strategies ",
             paste(.pex_q(lacking), collapse = ", "))
    }
    log$add("warning", "Tree values", nm, "Node ", .pex_q(nm), " has no probability ", where,
            ", which counts as 0; write 0 as its probability if that is intended.")
  }
}

# Mistakes found by the base case that leave the model valid: nodes no one
# reaches in any strategy (the first of them on each path), negative costs
# and strategies with the same results.
.pex_tree_diagnostics <- function(log, model, out) {
  nodes <- model$nodes$name
  strategies <- model$strategies$name
  tr <- .pex_tree(model$nodes)
  reached <- Reduce(`|`, lapply(out$diag, \(d) d$reach > 0))
  for (i in tr$walk) {
    if (reached[i] || (tr$parent[i] > 0L && !reached[tr$parent[i]])) next
    log$add("warning", "Tree", nodes[i], "No one reaches node ", .pex_q(nodes[i]),
            if (length(strategies) > 1L) " in any strategy",
            if (length(tr$children[[i]]) > 0L) ", nor the nodes after it",
            ": check the probabilities on the way to it.")
  }
  for (s in strategies) {
    d <- out$diag[[s]]
    for (j in which(d$cost_min < 0)) {
      log$add("warning", "Tree values", nodes[j], "Node ", .pex_q(nodes[j]),
              " has a negative cost (", signif(d$cost_min[j], 4), ") in strategy ",
              .pex_q(s), ".")
    }
  }
  .pex_warn_same_strategies(log, strategies, out)
}

# Engine ------------------------------------------------------------------------------

# What the engine needs, as .pex_prepare() gives it for a cohort model. The
# checks refuse what is guarded here.
.pex_tree_prepare <- function(model) {
  refuse <- function() {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  model <- .pex_tree_expand(model)
  comp <- .pex_tree_compile(model)
  tr <- .pex_tree(model$nodes)
  calc_names <- model$calculations$name
  calc_order <- .pex_calc_order(calc_names, lapply(comp$calc_expr, all.vars))$order
  if (is.null(tr) || length(calc_order) != length(calc_names) ||
      any(vapply(comp$calc_expr, is.null, logical(1)))) {
    refuse()
  }
  nodes <- model$nodes$name
  strategies <- model$strategies$name
  cats <- model$cost_categories$name
  # Outcomes counted in their own units come last (D255).
  outs <- model$natural_outcomes$name
  kinds <- c(cats, "qaly", "ly", outs)
  nv <- model$node_values
  if (anyDuplicated(paste(nv$strategy, nv$node, nv$value, sep = "\r")) > 0L ||
      !all(nv$node %in% nodes) || !all(nv$value %in% c("probability", kinds))) {
    refuse()
  }
  has_children <- lengths(tr$children[tr$walk]) > 0L
  ends <- tr$walk[!has_children]
  # The nodes from the root to each end node.
  paths <- lapply(ends, function(j) {
    p <- j
    while (tr$parent[p[1L]] > 0L) p <- c(tr$parent[p[1L]], p)
    p
  })
  strat <- lapply(strategies, function(s) {
    rows <- which(nv$strategy == s)
    j <- match(nv$node[rows], nodes)
    # Each node's probability: NULL when it has none (0).
    prob <- vector("list", length(nodes))
    for (q in which(nv$value[rows] == "probability")) {
      k <- rows[q]
      if (j[q] == tr$root || (is.null(comp$value_expr[[k]]) && !comp$value_comp[k])) refuse()
      prob[[j[q]]] <- list(expr = comp$value_expr[[k]], where = comp$value_where[k],
                           comp = comp$value_comp[k])
    }
    for (i in tr$walk[has_children]) {
      if (sum(vapply(prob[tr$children[[i]]], \(p) isTRUE(p$comp), TRUE)) > 1L) refuse()
    }
    values <- lapply(kinds, function(v) {
      lapply(which(nv$value[rows] == v), function(q) {
        k <- rows[q]
        if (is.null(comp$value_expr[[k]])) refuse()
        list(j = j[q], expr = comp$value_expr[[k]], where = comp$value_where[k])
      })
    })
    list(name = s, prob = prob, values = values)
  })
  tables <- list()
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tables[[nm]] <- .pex_table(model$tables$x[rows], model$tables$y[rows], nm,
                               by = model$tables$by[rows])
  }
  list(type = model$type, strategies = strategies, K = length(strategies), cats = cats,
       cat_w = .pex_cat_weights(model), outs = outs, out_disc = rep(FALSE, length(outs)),
       kinds = kinds, nodes = nodes,
       node_kind = model$nodes$kind %||% rep("", length(nodes)),
       root = tr$root, children = tr$children,
       chance = tr$walk[has_children], ends = ends, paths = paths,
       path_text = vapply(paths, function(p) {
         if (length(p) == 1L) nodes[p] else paste(nodes[p[-1L]], collapse = " > ")
       }, character(1)),
       par_names = model$parameters$name, dirichlet = .pex_dirichlet_groups(model),
       # Values typed in days, weeks or months made years (D262).
       par_scale = .pex_par_scale(model),
       calc_names = calc_names, calc_expr = comp$calc_expr, calc_order = calc_order,
       calc_where = paste0("Calculation ", .pex_q(calc_names)), strat = strat,
       tables = tables, sandbox = .pex_sandbox())
}

# Every run of a tree at once (`pm` has a row of parameter values per run),
# in the form of .pex_engine()'s output. A tree has no time, so its values
# are not discounted (the undiscounted results are the same), and its costs
# all count in the first year after starting (`cat_years`, for the budget
# impact of a PSA). With `keep_cycles` (one run): each strategy's `paths` and
# what the diagnostics need.
.pex_tree_engine <- function(prep, pm, run_labels = NULL, keep_cycles = FALSE,
                             budget_years = 0L) {
  R <- nrow(pm)
  K <- prep$K
  n <- length(prep$nodes)
  n_cat <- length(prep$cats)
  cats <- seq_len(n_cat)
  if (keep_cycles && R != 1L) stop("keep_cycles needs a single run.", call. = FALSE)
  label <- .pex_label_fun(run_labels)
  n_out <- length(prep$outs)
  res_mat <- \() matrix(0, R, K, dimnames = list(NULL, prep$strategies))
  out <- list(cost = res_mat(), qaly = res_mat(), ly = res_mat(),
              cat_disc = array(0, c(R, n_cat, K)), oc_disc = array(0, c(R, n_out, K)))
  if (budget_years > 0L) out$cat_years <- array(0, c(R, budget_years, K, n_cat))
  if (keep_cycles) out$paths <- out$diag <- list()
  for (s in seq_len(K)) {
    st <- prep$strat[[s]]
    env <- new.env(parent = prep$sandbox)
    for (p in prep$par_names) assign(p, unname(pm[, p]), envir = env)
    for (p in names(prep$par_scale)) {
      assign(p, unname(pm[, p]) * prep$par_scale[[p]], envir = env)
    }
    for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
    for (k in prep$calc_order) {
      assign(prep$calc_names[k],
             .pex_eval(prep$calc_expr[[k]], env, R, prep$calc_where[k], label), envir = env)
    }
    # The share of the cohort that reaches each node (runs x nodes), parents
    # before children; the branches of each chance node are checked as a row
    # of transitions is.
    reach <- matrix(0, R, n)
    reach[, prep$root] <- 1
    for (i in prep$chance) {
      ch <- prep$children[[i]]
      kind <- prep$node_kind[i]
      # A label node's one branch is always taken; a summation node's branches
      # all happen, each probability a multiplier, 1 when blank (item 185).
      if (identical(kind, "label")) {
        reach[, ch] <- reach[, i]
        next
      }
      # A logic node (item 219): the first branch whose condition holds (a
      # value other than 0) is taken, "C" otherwise.
      if (identical(kind, "logic")) {
        left <- rep(1, R)
        for (q in seq_along(ch)) {
          cl <- st$prob[[ch[q]]]
          holds <- if (is.null(cl)) rep(0, R) else if (cl$comp) rep(1, R) else
            as.numeric(.pex_eval(cl$expr, env, R, cl$where, label) != 0)
          reach[, ch[q]] <- reach[, i] * left * holds
          left <- left * (1 - holds)
        }
        none <- which(left > 0 & reach[, i] > 0)
        if (length(none) > 0L) {
          stop("Strategy ", .pex_q(st$name), ", logic node ", .pex_q(prep$nodes[i]), ": no ",
               "branch's condition holds (", label(none[1L]), "); give the last branch 'C' ",
               "for otherwise.", call. = FALSE)
        }
        next
      }
      P <- matrix(if (identical(kind, "sum")) 1 else 0, R, length(ch))
      comp_j <- NA_integer_
      for (q in seq_along(ch)) {
        cl <- st$prob[[ch[q]]]
        if (is.null(cl)) next
        if (cl$comp) comp_j <- q else P[, q] <- .pex_eval(cl$expr, env, R, cl$where, label)
      }
      if (identical(kind, "sum")) {
        bad <- which(!(P >= 0), arr.ind = TRUE)
        if (nrow(bad) > 0L) {
          stop("Strategy ", .pex_q(st$name), ", summation node ", .pex_q(prep$nodes[i]),
               ": the multiplier of ", .pex_q(prep$nodes[ch[bad[1L, 2L]]]), " is ",
               format(P[bad[1L, 1L], bad[1L, 2L]]), ", below 0 (", label(bad[1L, 1L]), ").",
               call. = FALSE)
        }
      } else {
        rest <- .pex_row_complement(P, comp_j, list(tree = TRUE, strategy = st$name,
                                                    from = prep$nodes[i],
                                                    states = prep$nodes[ch], label = label))
        if (!is.null(rest)) P[, comp_j] <- rest
        P[P < 0] <- 0
      }
      reach[, ch] <- reach[, i] * P
    }
    # The expected value of each cost category, QALYs and life years.
    totals <- matrix(0, R, length(prep$kinds))
    node_values <- if (keep_cycles) matrix(0, n, length(prep$kinds))
    for (v in seq_along(prep$kinds)) {
      for (cl in st$values[[v]]) {
        x <- .pex_eval(cl$expr, env, R, cl$where, label)
        totals[, v] <- totals[, v] + reach[, cl$j] * x
        if (keep_cycles) node_values[cl$j, v] <- x
      }
    }
    out$cat_disc[, , s] <- totals[, cats, drop = FALSE]
    out$cost[, s] <- drop(totals[, cats, drop = FALSE] %*% prep$cat_w)
    out$qaly[, s] <- totals[, n_cat + 1L]
    out$ly[, s] <- totals[, n_cat + 2L]
    out$oc_disc[, , s] <- totals[, n_cat + 2L + seq_len(n_out), drop = FALSE]
    if (budget_years > 0L) out$cat_years[, 1L, s, ] <- totals[, cats, drop = FALSE]
    if (keep_cycles) {
      # The values of the nodes on each path, per person who takes it.
      on_path <- t(vapply(prep$paths, \(p) colSums(node_values[p, , drop = FALSE]),
                          numeric(length(prep$kinds))))
      out$paths[[st$name]] <- data.frame(
        strategy = rep(st$name, length(prep$ends)), node = prep$nodes[prep$ends],
        path = prep$path_text, probability = reach[1L, prep$ends],
        cost = drop(on_path[, cats, drop = FALSE] %*% prep$cat_w), qaly = on_path[, n_cat + 1L],
        ly = on_path[, n_cat + 2L], stringsAsFactors = FALSE)
      cost_min <- if (n_cat > 0L) apply(node_values[, cats, drop = FALSE], 1L, min) else
        numeric(n)
      out$diag[[st$name]] <- list(reach = reach[1L, ], cost_min = cost_min,
                                  values = node_values)
    }
  }
  out$cost_undisc <- out$cost
  out$qaly_undisc <- out$qaly
  out$ly_undisc <- out$ly
  out$cat_undisc <- out$cat_disc
  out$oc_undisc <- out$oc_disc
  out
}

# Diagram -----------------------------------------------------------------------------

# Where the diagram draws each node of a tree that can be used (NULL
# otherwise): its `depth` (0 for the root) and `row`. End nodes are a row
# apart in the order of the walk; a chance node is level with the middle of
# its first and last children.
.pex_tree_layout <- function(nodes) {
  tr <- .pex_tree(nodes)
  if (is.null(tr)) return(NULL)
  n <- nrow(nodes)
  depth <- numeric(n)
  for (i in tr$walk[-1L]) depth[i] <- depth[tr$parent[i]] + 1
  row <- numeric(n)
  ends <- tr$walk[lengths(tr$children[tr$walk]) == 0L]
  row[ends] <- seq_along(ends) - 1
  for (i in rev(tr$walk)) {
    ch <- tr$children[[i]]
    if (length(ch) > 0L) row[i] <- (row[ch[1L]] + row[ch[length(ch)]]) / 2
  }
  data.frame(name = nodes$name, depth = depth, row = row, stringsAsFactors = FALSE)
}

#' Expected values at each node of a decision tree
#'
#' Rolls a decision tree back (D270): for each node of each strategy, the
#' probability of its branch, the share of the cohort that reaches it, and
#' the expected cost, QALYs and life years of the people who reach it, its
#' own values and those of the nodes after it, weighted by their branches'
#' probabilities. The first node's are the strategy's results.
#' `pex_diagram_svg(model, values = TRUE)` writes them under each node.
#'
#' @param model A decision tree model.
#' @param strategy The strategies; by default all.
#'
#' @return A data frame with `strategy`, `node`, `probability`, `reach`,
#'   `cost`, `qaly` and `ly`, in the order of the nodes; a node that no one
#'   reaches has `NA` values.
#' @seealso [pex_diagram_svg()]
#' @export
#'
#' @examples
#' pex_tree_rollback(pex_example("migraine_tree"))
pex_tree_rollback <- function(model, strategy = NULL) {
  model <- .pex_read_model(model, "pex_tree_rollback")
  if (model$type != "decision_tree") {
    stop("pex_tree_rollback(): the model must be a decision tree.", call. = FALSE)
  }
  strategies <- model$strategies$name
  strategy <- strategy %||% strategies
  if (!is.character(strategy) || !all(strategy %in% strategies)) {
    stop("pex_tree_rollback(): 'strategy' must name strategies of the model.", call. = FALSE)
  }
  prep <- .pex_prepare(model)
  out <- .pex_tree_engine(prep, rbind(.pex_base_values(model)), keep_cycles = TRUE)
  n_cat <- length(prep$cats)
  parent <- integer(length(prep$nodes))
  for (i in seq_along(prep$children)) parent[prep$children[[i]]] <- i
  do.call(rbind, lapply(strategy, function(s) {
    d <- out$diag[[s]]
    reach <- d$reach
    own <- d$values * reach
    # Each node's value times its reach, with those of the nodes after it,
    # children before parents.
    acc <- own
    for (i in rev(.pex_tree(model$nodes)$walk)) {
      ch <- prep$children[[i]]
      if (length(ch)) acc[i, ] <- acc[i, ] + colSums(acc[ch, , drop = FALSE])
    }
    v <- acc / ifelse(reach > 0, reach, NA_real_)
    prob <- ifelse(parent > 0, reach / reach[pmax(parent, 1L)], 1)
    prob[parent > 0 & reach[pmax(parent, 1L)] == 0] <- NA_real_
    data.frame(strategy = s, node = prep$nodes, probability = prob, reach = reach,
               cost = drop(v[, seq_len(n_cat), drop = FALSE] %*% prep$cat_w),
               qaly = v[, n_cat + 1L],
               ly = v[, n_cat + 2L], stringsAsFactors = FALSE)
  }))
}

# A strategy's tree from left to right (pex_diagram_svg()): a square for the
# decision, whose branch to the root carries the strategy's name, a circle
# for each chance node and a triangle for each end node. Each branch has the
# name of the node it leads to above it and its probability below; it is grey
# and dashed where the probability is missing or 0. Hovering over a node or
# its branch shows the node's description and values in the strategy. With
# `rollback`, the strategy's rows of pex_tree_rollback(), each node has its
# expected cost and QALYs under it (D270). Linked subtrees are opened `open`
# levels deep (survey L13); a link not opened is a circle with an arrow.
# `states` (a tree in front of a Markov model, .pex_front_states()) adds the
# states its end nodes lead to.
.pex_tree_diagram_svg <- function(model, strategy, rollback = NULL, collapse = NULL,
                                  reduce = FALSE, labels = "name", open = Inf,
                                  states = NULL) {
  # Linked subtrees are drawn copied (item 106), when they can be.
  model <- tryCatch(.pex_tree_expand(model, levels = open), error = \(e) model)
  nodes <- model$nodes
  shut <- nodes$link %||% character(nrow(nodes))
  shut[is.na(shut)] <- ""
  if (nrow(nodes) == 0L) return(.pex_svg_note("Add nodes to see the tree."))
  if (is.null(.pex_tree_layout(nodes))) {
    return(.pex_svg_note("The tree cannot be drawn until its nodes are fixed: see the checks."))
  }
  if (is.na(strategy)) strategy <- ""
  nv <- model$node_values
  nv <- nv[nv$strategy == strategy, , drop = FALSE]
  # Subtrees hidden (item 186): below the collapsed nodes, and with `reduce`
  # below the branches whose probability is 0 in the strategy, such as the
  # branches a policy does not choose.
  full <- .pex_tree(nodes)
  hide <- rep(FALSE, nrow(nodes))
  if (isTRUE(reduce)) {
    zero <- nodes$name %in% nv$node[nv$value == "probability" & trimws(nv$expression) == "0"]
    hide <- hide | zero
  }
  folded <- nodes$name %in% collapse
  for (i in full$walk) {
    p <- full$parent[i]
    if (p > 0L && (hide[p] || folded[p])) hide[i] <- TRUE
  }
  hide[full$root] <- FALSE
  folded <- folded & !hide & lengths(full$children) > 0L
  nodes <- nodes[!hide, , drop = FALSE]
  shut <- shut[!hide]
  lay <- .pex_tree_layout(nodes)
  tr <- .pex_tree(nodes)
  folded <- folded[!hide]
  # Descriptions with {name} show the base value of a parameter or a
  # calculation (item 186).
  env <- tryCatch(.pex_base_env(model), error = \(e) NULL)
  fill <- function(text) {
    if (is.null(env) || !grepl("{", text, fixed = TRUE)) return(text)
    m <- gregexpr("\\{[A-Za-z.][A-Za-z0-9._]*\\}", text)[[1L]]
    if (m[1L] < 0) return(text)
    keys <- regmatches(text, list(m))[[1L]]
    vals <- vapply(keys, function(k) {
      v <- get0(substr(k, 2L, nchar(k) - 1L), envir = env, inherits = FALSE)
      if (is.numeric(v) && length(v) >= 1L) format(signif(v[1L], 4), big.mark = ",") else k
    }, "")
    regmatches(text, list(m)) <- list(vals)
    text
  }
  nodes$description <- vapply(nodes$description, fill, "")
  cats <- model$cost_categories$name
  find <- function(node, value) {
    e <- nv$expression[nv$node == node & nv$value == value]
    if (length(e) == 0L) NA_character_ else e[1L]
  }
  dx <- 210
  dy <- 64
  x0 <- 150
  r <- 11
  x <- x0 + lay$depth * dx
  y <- lay$row * dy
  root <- tr$root
  label <- function(px, py, text, class, n) {
    sprintf("<text x=\"%.1f\" y=\"%.1f\" class=\"%s\">%s</text>", px, py, class,
            .pex_svg_text(text, n))
  }
  parts <- vapply(seq_len(nrow(nodes)), function(i) {
    nm <- nodes$name[i]
    p <- if (i == root) NA_character_ else find(nm, "probability")
    lines <- c(paste0(nm, if (nzchar(nodes$description[i])) paste0(": ", nodes$description[i])),
               if (i != root) {
                 under_logic <- identical((nodes$kind %||% rep("", nrow(nodes)))[tr$parent[i]],
                                          "logic")
                 paste0(if (under_logic) "Condition: " else "Probability: ",
                        if (is.na(p)) "none, so 0" else if (under_logic && p %in% c("C", "#"))
                          "otherwise" else p)
               },
               if (folded[i]) "Its branches are collapsed.",
               if (nzchar(shut[i])) {
                 paste0("Takes the branches of ", shut[i], ", not opened here.")
               })
    shown <- if (identical(labels, "description") && nzchar(nodes$description[i])) {
      nodes$description[i]
    } else nm
    for (v in c(cats, "qaly", "ly")) {
      e <- find(nm, v)
      what <- switch(v, qaly = "QALYs", ly = "Life years", paste0("Cost, ", v))
      if (!is.na(e)) lines <- c(lines, paste0(what, ": ", e))
    }
    if (i == root) {
      branch <- sprintf("<path d=\"M %.1f %.1f L %.1f %.1f\" class=\"br\"/>", 12, y[i],
                        x[i] - r, y[i])
      texts <- label((12 + x[i] - r) / 2, y[i] - 7, strategy, "tn", 16L)
    } else {
      j <- tr$parent[i]
      elbow <- x[j] + r + 24
      # Blank is 1 under a summation node, unused under a label node (item 185).
      pk <- (nodes$kind %||% rep("", nrow(nodes)))[j]
      if (pk == "label") p <- NA_character_
      grey <- (is.na(p) && !pk %in% c("sum", "label")) || isTRUE(.pex_number(p) == 0)
      branch <- sprintf("<path d=\"M %.1f %.1f L %.1f %.1f L %.1f %.1f\" class=\"%s\"/>",
                        x[j] + r, y[j], elbow, y[i], x[i] - r, y[i], if (grey) "bz" else "br")
      mid <- (elbow + x[i] - r) / 2
      texts <- paste0(label(mid, y[i] - 7, shown, "tn", 22L),
                      if (!is.na(p)) label(mid, y[i] + 17, p, "tp", 24L))
    }
    if (!is.null(rollback)) {
      k <- match(nm, rollback$node)
      if (!is.na(k) && is.finite(rollback$cost[k])) {
        texts <- paste0(texts, label(x[i], y[i] + 31, paste0(
          format(round(rollback$cost[k], 2), big.mark = ",", nsmall = 2, trim = TRUE), " | ",
          format(round(rollback$qaly[k], 3), nsmall = 3, trim = TRUE), " QALYs"), "tv", 28L))
      }
    }
    kind <- (nodes$kind %||% rep("", nrow(nodes)))[i]
    shape <- if (folded[i] || nzchar(shut[i])) {
      # A collapsed node: a circle with a plus; a link not opened, with an
      # arrow (survey L13).
      paste0(sprintf("<circle cx=\"%.1f\" cy=\"%.1f\" r=\"%d\" class=\"cn\"/>", x[i], y[i], r),
             sprintf("<text x=\"%.1f\" y=\"%.1f\" class=\"tk\">%s</text>", x[i], y[i] + 4,
                     if (folded[i]) "+" else "&#8618;"))
    } else if (length(tr$children[[i]]) > 0L) {
      paste0(sprintf("<circle cx=\"%.1f\" cy=\"%.1f\" r=\"%d\" class=\"cn\"/>", x[i], y[i], r),
             # A summation node and a label node are marked (item 185).
             if (kind %in% c("sum", "label", "logic")) {
               sprintf("<text x=\"%.1f\" y=\"%.1f\" class=\"tk\">%s</text>", x[i], y[i] + 4,
                       c(sum = "&#931;", label = "L", logic = "?")[[kind]])
             })
    } else {
      sprintf("<path d=\"M %.1f %.1f L %.1f %.1f L %.1f %.1f Z\" class=\"en\"/>", x[i] - r,
              y[i], x[i] + 9, y[i] - 10, x[i] + 9, y[i] + 10)
    }
    paste0("<g><title>", .pex_xml(paste(lines, collapse = "\n")), "</title>", branch, texts,
           shape, "</g>")
  }, character(1))
  decision <- sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"24\" height=\"24\" class=\"dn\"/>",
                      -12, y[root] - 12)
  # Room for the expected values under the last nodes (D270).
  xr <- c(-36, max(x) + if (is.null(rollback)) 36 else 96)
  yr <- c(min(y) - 36, max(y) + if (is.null(rollback)) 36 else 44)
  more <- NULL
  if (!is.null(states)) {
    leaf <- lengths(tr$children) == 0L
    ends <- data.frame(x = x[leaf], y = y[leaf],
                       state = unname(states$of[nodes$name[leaf]] %||% character(sum(leaf))))
    ends$state[is.na(ends$state)] <- ""
    more <- .pex_front_states(ends, states, max(x) + 230)
    xr[2L] <- max(xr[2L], more$right)
    yr <- range(c(yr, more$top - 12, more$bottom + 12))
  }
  ink <- .pex_ink
  line <- paste0("fill:none;stroke:", ink[["secondary"]], ";stroke-width:1.5")
  style <- paste0(
    "<style>",
    ".br{", line, "}",
    ".bz{fill:none;stroke:", ink[["axis"]], ";stroke-width:1.5;stroke-dasharray:5 4}",
    ".dn,.cn{fill:#eaf2fc;stroke:", .pex_palette()[1L], ";stroke-width:2}",
    ".en{fill:#f2f2f2;stroke:", ink[["secondary"]], ";stroke-width:2}",
    ".tn{font:13px system-ui,sans-serif;fill:", ink[["primary"]], ";text-anchor:middle}",
    ".tp{font:12px system-ui,sans-serif;fill:", ink[["secondary"]], ";text-anchor:middle}",
    ".tk{font:bold 11px system-ui,sans-serif;fill:", .pex_palette()[1L], ";text-anchor:middle}",
    ".tv{font:11px system-ui,sans-serif;fill:", .pex_palette()[1L], ";text-anchor:middle;",
    "paint-order:stroke;stroke:#fff;stroke-width:3px;stroke-linejoin:round}",
    more$style, "</style>")
  paste0(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"",
    paste(round(c(xr[1L], yr[1L], diff(xr), diff(yr)), 1), collapse = " "),
    "\" width=\"", round(diff(xr)), "\" height=\"", round(diff(yr)),
    "\" role=\"img\" aria-label=\"", .pex_xml(paste(
      if (is.null(states)) "Decision tree" else "Tree in front of the states", "for strategy",
      strategy)), "\">", style, decision, paste(parts, collapse = ""), more$svg, "</svg>")
}

# Example -----------------------------------------------------------------------------

# Sumatriptan or caffeine/ergotamine for a migraine attack: Briggs, Claxton
# and Sculpher's Box 2.3 after Evans et al. (1997), as rdecision's vignette
# DT01 has it.
.pex_example_migraine_tree <- function() {
  s <- "Sumatriptan"
  ce <- "Caffeine-Ergotamine"
  src <- "Evans et al. (1997), as in Briggs, Claxton and Sculpher (2006), Box 2.3"
  # Rows of node_values: strategy (blank for both), node, value and formula.
  values <- rbind(
    c(s, "Attack", "drug", "c_sumatriptan"),
    c(ce, "Attack", "drug", "c_caffeine"),
    c("", "Attack", "ly", "days / 365.25"),
    c(s, "Relief", "probability", "p_relief_sumatriptan"),
    c(ce, "Relief", "probability", "p_relief_caffeine"),
    c(s, "No recurrence", "probability", "p_no_recurrence_sumatriptan"),
    c(ce, "No recurrence", "probability", "p_no_recurrence_caffeine"),
    c("", "No recurrence", "qaly", "u_relief_no_recurrence * days / 365.25"),
    c("", "Recurrence", "probability", "C"),
    c(s, "Recurrence", "drug", "c_sumatriptan"),
    c(ce, "Recurrence", "drug", "c_caffeine"),
    c("", "Recurrence", "qaly", "u_relief_recurrence * days / 365.25"),
    c("", "No relief", "probability", "C"),
    c("", "Endures attack", "probability", "C"),
    c("", "Endures attack", "qaly", "u_endures * days / 365.25"),
    c("", "Emergency room", "probability", "p_er"),
    c("", "Emergency room", "hospital", "c_er"),
    c("", "Relief in ER", "probability", "C"),
    c("", "Relief in ER", "qaly", "u_er * days / 365.25"),
    c("", "Hospitalisation", "probability", "p_admitted"),
    c("", "Hospitalisation", "hospital", "c_admission"),
    c("", "Hospitalisation", "qaly", "u_endures * days / 365.25"))
  pex_model(
    name = "Migraine: sumatriptan versus caffeine/ergotamine",
    description = paste(
      "A decision tree of a migraine attack treated with oral sumatriptan or with",
      "caffeine/ergotamine (Evans et al. 1997), as in Briggs, Claxton and Sculpher",
      "(2006), Box 2.3. Relief may be followed by a recurrence, treated with a second",
      "dose; without relief, a patient endures the attack or goes to the emergency room,",
      "where a few are admitted to hospital. QALYs are those of the 24 hours of the",
      "attack; costs are in Canadian dollars. We took this example from the rdecision",
      "package's vignette of the book's model, with thanks to its authors; PExEasy gives",
      "the book's results (see the validation article)."),
    type = "decision_tree",
    settings = pex_settings(currency = "CAD", wtp = 50000, comparator = ce),
    strategies = data.frame(
      name = c(s, ce),
      description = c("Oral sumatriptan 100 mg", "Oral caffeine/ergotamine")),
    cost_categories = data.frame(name = c("drug", "hospital"),
                                 description = c("Drugs taken for the attack",
                                                 "Emergency room and hospital stay")),
    parameters = data.frame(
      name = c("c_sumatriptan", "c_caffeine", "c_er", "c_admission",
               "u_relief_no_recurrence", "u_relief_recurrence", "u_endures", "u_er",
               "p_relief_sumatriptan", "p_relief_caffeine", "p_no_recurrence_sumatriptan",
               "p_no_recurrence_caffeine", "p_er", "p_admitted", "days"),
      description = c(
        paste("Cost of a dose of sumatriptan;", src),
        paste("Cost of a dose of caffeine/ergotamine;", src),
        paste("Cost of a visit to the emergency room;", src),
        paste("Cost of a stay in hospital;", src),
        paste("Utility of relief without recurrence;", src),
        paste("Utility of relief after a recurrence;", src),
        paste("Utility of enduring the attack, or of a stay in hospital;", src),
        paste("Utility of relief in the emergency room;", src),
        paste("Probability of relief with sumatriptan; one-way range from Evans et al.",
              "(relief 9.1 to 26.8 points above caffeine/ergotamine's); illustrative beta",
              "distribution with about that 95% interval"),
        paste("Probability of relief with caffeine/ergotamine;", src),
        paste("Probability of no recurrence after relief with sumatriptan;", src),
        paste("Probability of no recurrence after relief with caffeine/ergotamine;", src),
        paste("Probability of going to the emergency room without relief;", src),
        paste("Probability of a stay in hospital after the emergency room;", src),
        "Duration of the attack in days, over which the utilities count"),
      value = c(16.10, 1.32, 63.16, 1093, 1, 0.9, -0.3, 0.1, 0.558, 0.379, 0.594, 0.703,
                0.08, 0.002, 1),
      dist = c(rep("fixed", 8), "beta", rep("fixed", 6)),
      se = c(rep(NA, 8), 0.045, rep(NA, 6)),
      dsa_low = c(rep(NA, 8), 0.470, rep(NA, 6)),
      dsa_high = c(rep(NA, 8), 0.647, rep(NA, 6))),
    nodes = data.frame(
      name = c("Attack", "Relief", "No recurrence", "Recurrence", "No relief",
               "Endures attack", "Emergency room", "Relief in ER", "Hospitalisation"),
      description = c("A migraine attack, treated with the strategy's drug",
                      "The attack is relieved within 2 hours", "",
                      "The attack comes back and a second dose relieves it",
                      "The attack is not relieved", "", "", "Relief in the emergency room",
                      "A stay in hospital after the emergency room"),
      parent = c("", "Attack", "Relief", "Relief", "Attack", "No relief", "No relief",
                 "Emergency room", "Emergency room")),
    node_values = data.frame(
      strategy = values[, 1L], node = values[, 2L], value = values[, 3L],
      expression = values[, 4L]),
    scenarios = data.frame(
      scenario = c("Fewer emergency visits", "Cheaper sumatriptan"),
      input = c("p_er", "c_sumatriptan"), value = c("0.04", "10"))
  )
}

# rdecision's tutorial vignette DT00: a diet or an exercise programme.
.pex_example_diet_tree <- function() {
  values <- rbind(
    c("Diet", "Outcome", "cost", "c_diet"),
    c("Exercise", "Outcome", "cost", "c_exercise"),
    c("Diet", "Success", "probability", "p_diet"),
    c("Exercise", "Success", "probability", "p_exercise"),
    c("", "Success", "qaly", "1"),
    c("", "Failure", "probability", "C"),
    c("", "Failure", "cost", "c_stent"),
    c("", "Failure", "qaly", "0.95"))
  # The vignette's Beta(12, 56) and Beta(18, 40), by their means and standard errors.
  beta_se <- \(a, b) sqrt(a * b / ((a + b)^2 * (a + b + 1)))
  pex_model(
    name = "Diet or exercise: a first decision tree",
    description = paste(
      "A first decision tree, with made-up numbers: people with vascular disease are",
      "offered a diet or an exercise programme; those whose programme fails need a stent,",
      "which costs 5,000 and 0.05 QALYs. The probabilities of success come from trials of",
      "68 and 58 people (12 and 18 successes), with beta distributions. We took this",
      "example from the rdecision package's tutorial vignette \"Introduction to the",
      "construction of decision trees\", with thanks to its authors; PExEasy gives the",
      "vignette's results, its two scenarios included (see the validation article)."),
    type = "decision_tree",
    settings = pex_settings(currency = "GBP", comparator = "Diet"),
    strategies = data.frame(name = c("Diet", "Exercise"),
                            description = c("Diet programme", "Exercise programme")),
    parameters = data.frame(
      name = c("c_diet", "c_exercise", "c_stent", "p_diet", "p_exercise"),
      description = c("Cost of the diet programme", "Cost of the exercise programme",
                      "Cost of a stent", "Probability of success of the diet (12 of 68)",
                      "Probability of success of exercise (18 of 58)"),
      value = c(50, 750, 5000, 12 / 68, 18 / 58),
      dist = c("fixed", "fixed", "fixed", "beta", "beta"),
      se = c(NA, NA, NA, beta_se(12, 56), beta_se(18, 40))),
    nodes = data.frame(name = c("Outcome", "Success", "Failure"),
                       description = c("The programme's outcome", "The programme succeeds",
                                       "The programme fails and a stent is needed"),
                       parent = c("", "Outcome", "Outcome")),
    node_values = data.frame(strategy = values[, 1L], node = values[, 2L],
                             value = values[, 3L], expression = values[, 4L]),
    scenarios = data.frame(
      scenario = rep(c("2.5% quantiles", "97.5% quantiles"), each = 2L),
      input = c("p_diet", "p_exercise"),
      value = sprintf("%.17g", c(stats::qbeta(0.025, 12, 56), stats::qbeta(0.025, 18, 40),
                                 stats::qbeta(0.975, 12, 56), stats::qbeta(0.975, 18, 40)))))
}

# A template of a one-off screening test (D210), with made-up values.
.pex_example_screening_tree <- function() {
  ns <- "No screening"
  sc <- "Screening"
  values <- rbind(
    c(sc, "Person", "screening", "c_test"),
    c("", "Has the disease", "probability", "prevalence"),
    c(ns, "Found early", "probability", "p_early_symptoms"),
    c(sc, "Found early", "probability", "sensitivity + (1 - sensitivity) * p_early_symptoms"),
    c("", "Found early", "diagnosis", "c_diagnosis"),
    c("", "Found early", "treatment", "c_early"),
    c("", "Found early", "qaly", "q_late + q_gain_early"),
    c("", "Found late", "probability", "C"),
    c("", "Found late", "diagnosis", "c_diagnosis"),
    c("", "Found late", "treatment", "c_late"),
    c("", "Found late", "qaly", "q_late"),
    c("", "Free of the disease", "probability", "C"),
    c(ns, "False positive", "probability", "0"),
    c(sc, "False positive", "probability", "1 - specificity"),
    c("", "False positive", "diagnosis", "c_diagnosis"),
    c("", "False positive", "qaly", "q_free - q_loss_false_positive"),
    c("", "True negative", "probability", "C"),
    c("", "True negative", "qaly", "q_free"))
  pex_model(
    name = "Screening: a test that finds a disease early (illustrative)",
    description = paste(
      "A template of a one-off screening test, with made-up values to replace with",
      "your own. Of the people screened, a few have the disease: the test finds most",
      "of them (its sensitivity) while it can be treated early, and wrongly flags some",
      "people free of it (one minus its specificity), who then need further tests and",
      "lose a little quality of life. Without screening, some people with the disease",
      "are found early by their symptoms and the rest late. QALYs are those of the rest",
      "of life, discounted, given at the end of each path."),
    type = "decision_tree",
    settings = pex_settings(currency = "GBP", wtp = 20000, comparator = ns),
    strategies = data.frame(
      name = c(ns, sc),
      description = c("The disease is found when it causes symptoms",
                      "Everyone is offered the screening test once")),
    cost_categories = data.frame(
      name = c("screening", "diagnosis", "treatment"),
      description = c("The screening test", "Tests that confirm or rule out the disease",
                      "Treatment of the disease")),
    parameters = data.frame(
      name = c("prevalence", "sensitivity", "specificity", "p_early_symptoms", "c_test",
               "c_diagnosis", "c_early", "c_late", "q_free", "q_late", "q_gain_early",
               "q_loss_false_positive"),
      description = c(
        "Share of the people screened who have the disease",
        "Sensitivity of the test: the share of people with the disease that it finds",
        "Specificity of the test: the share of people free of the disease that it clears",
        "Share of people with the disease found early by their symptoms",
        "Cost of the screening test",
        "Cost of the tests that confirm or rule out the disease",
        "Cost of treating the disease found early",
        "Cost of treating the disease found late",
        "Discounted QALYs over the rest of life, free of the disease",
        "Discounted QALYs over the rest of life, the disease found late",
        "Discounted QALYs gained when the disease is found early",
        "QALYs lost to a false positive result (worry and further tests)"),
      value = c(0.01, 0.85, 0.95, 0.3, 100, 300, 10000, 18000, 12, 8, 1, 0.02),
      dist = c("beta", "beta", "beta", "beta", "gamma", "gamma", "gamma", "gamma", "fixed",
               "gamma", "gamma", "gamma"),
      se = c(0.002, 0.04, 0.01, 0.05, 20, 60, 2000, 3600, NA, 0.8, 0.3, 0.01)),
    nodes = data.frame(
      name = c("Person", "Has the disease", "Found early", "Found late",
               "Free of the disease", "False positive", "True negative"),
      description = c("A person offered the strategy", "",
                      "The disease is found while it can be treated early",
                      "The disease is found late, when it causes symptoms", "",
                      "The test wrongly flags the disease, and further tests rule it out",
                      ""),
      parent = c("", "Person", "Has the disease", "Has the disease", "Person",
                 "Free of the disease", "Free of the disease")),
    node_values = data.frame(strategy = values[, 1L], node = values[, 2L],
                             value = values[, 3L], expression = values[, 4L]),
    scenarios = data.frame(
      scenario = c("Half the prevalence", "A cheaper test"),
      input = c("prevalence", "c_test"), value = c("0.005", "50"))
  )
}

# Jenks et al.'s (2016) Tegaderm dressings, as rdecision's vignette DT02 builds
# them.
.pex_example_tegaderm_tree <- function() {
  gamma_q <- function(mean, sd) {
    stats::qgamma(c(0.025, 0.975), shape = (mean / sd)^2, scale = sd^2 / mean)
  }
  lnorm_q <- function(mean, sd) {
    s <- sqrt(log(1 + (sd / mean)^2))
    stats::qlnorm(c(0.025, 0.975), log(mean) - s^2 / 2, s)
  }
  hr_sd <- (0.868 - 0.186) / (2 * 1.96)
  # The PSA's log-normal ratios (D251): the hazard ratio 0.402 (95% CI 0.186 to
  # 0.868) is symmetric on the log scale, so it is the median, with this
  # standard error of its log; the relative risk of dermatitis keeps the
  # vignette's spread on the log scale about a median of 1.
  hr_log_se <- (log(0.868) - log(0.186)) / (2 * 1.96)
  # The one-way ranges are the 95% intervals of the vignette's distributions.
  limits <- rbind(gamma_q(1.48, 0.12), gamma_q(0.14, 0.5), stats::qbeta(c(0.025, 0.975), 1, 475),
                  lnorm_q(0.402, hr_sd), lnorm_q(0.402, hr_sd), lnorm_q(1, 0.5),
                  gamma_q(9900, 3000), gamma_q(100, 30), gamma_q(6, 3), gamma_q(3, 2),
                  gamma_q(10, 5))
  crbsi <- c("CRBSI", "No CRBSI")
  lsi <- paste0(rep(crbsi, each = 2L), ", ", c("LSI", "no LSI"))
  derm <- paste0(rep(lsi, each = 2L), ", ", c("dermatitis", "no dermatitis"))
  event <- c(crbsi[1L], lsi[c(1L, 3L)], derm[c(1L, 3L, 5L, 7L)])
  of_event <- \(x) x[c(1L, 2L, 2L, 3L, 3L, 3L, 3L)]
  values <- rbind(
    c("Standard", "Dressing", "cost", "1.54 * n_dressings"),
    c("Tegaderm", "Dressing", "cost", "6.26 * n_dressings"),
    cbind("Standard", event, "probability", of_event(c("p_crbsi", "p_lsi", "r_derm"))),
    cbind("Tegaderm", event, "probability",
          of_event(c("p_crbsi * hr_crbsi", "p_lsi * hr_lsi", "r_derm * rr_derm"))),
    cbind("", event, "cost", of_event(c("c_crbsi", "c_lsi", "c_derm"))),
    cbind("", setdiff(c(crbsi, lsi, derm), event), "probability", "C"),
    # The infections counted at their nodes (D255).
    c("", crbsi[1L], "crbsi", "1"),
    cbind("", lsi[c(1L, 3L)], "lsi", "1"))
  pex_model(
    name = "Tegaderm dressings for catheters (Jenks et al. 2016)",
    description = paste(
      "The decision tree of Jenks et al. (2016), who compared a chlorhexidine gluconate",
      "dressing (Tegaderm CHG) with a standard dressing for central venous and arterial",
      "catheters, for NICE: a catheter may cause a bloodstream infection (CRBSI), a local",
      "infection (LSI) and dermatitis, and Tegaderm lowers the rates of the infections.",
      "Costs in pounds, and the infections each dressing avoids, counted in their own",
      "units (the cost of each one avoided). The one-way ranges are the 95% intervals of the",
      "distributions of the paper's Table 4 as the vignette gives them, and the PSA",
      "draws from those distributions, but for the ratios: the two hazard ratios are",
      "log-normal with the paper's estimate, 0.402 (95% CI 0.186 to 0.868, symmetric on",
      "the log scale), as their median, where the vignette takes 0.402 as a mean, and",
      "the relative risk of dermatitis is log-normal about a median of 1 with the",
      "vignette's spread. We took this example from the rdecision package's vignette \"Decision",
      "tree with PSA (Jenks 2016)\", with thanks to its authors; PExEasy gives the",
      "vignette's costs and tornado diagram (see the validation article)."),
    type = "decision_tree",
    settings = pex_settings(currency = "GBP", comparator = "Standard"),
    strategies = data.frame(name = c("Standard", "Tegaderm"),
                            description = c("Standard dressing", "Tegaderm CHG dressing")),
    natural_outcomes = data.frame(
      name = c("crbsi", "lsi"),
      description = c("Catheter-related bloodstream infections per patient",
                      "Local site infections per patient")),
    parameters = data.frame(
      name = c("r_crbsi", "r_lsi", "r_derm", "hr_crbsi", "hr_lsi", "rr_derm", "c_crbsi",
               "c_lsi", "c_derm", "n_dressings", "n_cathdays"),
      description = c("CRBSIs per 1,000 catheter days with a standard dressing",
                      "LSIs per 1,000 catheter days with a standard dressing",
                      "Risk of dermatitis with a standard dressing",
                      "Hazard ratio of a CRBSI with Tegaderm",
                      "Hazard ratio of an LSI with Tegaderm",
                      "Relative risk of dermatitis with Tegaderm", "Cost of a CRBSI",
                      "Cost of an LSI", "Cost of dermatitis", "Number of dressings",
                      "Number of days with a catheter"),
      value = c(1.48, 0.14, 1 / 476, 0.402, 0.402, 1, 9900, 100, 6, 3, 10),
      dist = c("gamma", "gamma", "beta", "lognormal", "lognormal", "lognormal", "gamma",
               "gamma", "gamma", "gamma", "gamma"),
      se = c(0.12, 0.5, sqrt(475 / (476^2 * 477)), hr_log_se, hr_log_se, sqrt(log(1.25)),
             3000, 30, 3, 2, 5),
      dsa_low = limits[, 1L], dsa_high = limits[, 2L]),
    calculations = data.frame(
      name = c("p_crbsi", "p_lsi"),
      description = c("Probability of a CRBSI with a standard dressing",
                      "Probability of an LSI with a standard dressing"),
      expression = c("r_crbsi * n_cathdays / 1000", "r_lsi * n_cathdays / 1000")),
    nodes = data.frame(name = c("Dressing", crbsi, lsi, derm),
                       parent = c("", "Dressing", "Dressing", rep(crbsi, each = 2L),
                                  rep(lsi, each = 2L))),
    node_values = data.frame(strategy = values[, 1L], node = values[, 2L],
                             value = values[, 3L], expression = values[, 4L]))
}

# A decision tree followed by a Markov model (D288) ------------------------------

#' Start a Markov model from a decision tree
#'
#' Joins a decision tree that covers the first weeks, such as an acute event,
#' to a Markov model of what follows (D288): each end node of the tree starts
#' people in a state of the model. Each strategy's starting shares become the
#' sums of the reach probabilities of its end nodes, and the tree's costs and
#' QALYs become values counted at the start, both written as formulas of the
#' tree's parameters, which join the model's, so that one-way and
#' probabilistic analyses vary the tree too. The tree's life years are not
#' carried over, and the tree is not discounted.
#'
#' @param tree A decision tree with the same strategies as `model`.
#' @param model A Markov model.
#' @param ends Named text: each end node of the tree (names) and the state of
#'   the model where its people start (values).
#'
#' @return The Markov model with the tree's parameters, calculations and
#'   tables, the starting shares and the values at the start.
#' @seealso [pex_tree_rollback()], [pex_model()]
#' @export
pex_join_tree <- function(tree, model, ends) {
  fn <- "pex_join_tree"
  tree <- .pex_read_model(tree, fn)
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (tree$type != "decision_tree") refuse("'tree' must be a decision tree.")
  if (model$type != "markov") refuse("'model' must be a Markov model.")
  strategies <- model$strategies$name
  if (!setequal(tree$strategies$name, strategies)) {
    refuse("the tree and the model must have the same strategies.")
  }
  tr <- .pex_tree(tree$nodes)
  if (is.null(tr)) refuse("the tree's nodes do not make one tree.")
  nodes <- tree$nodes$name
  leaf <- which(lengths(tr$children) == 0L)
  if (!is.character(ends) || is.null(names(ends)) || !setequal(names(ends), nodes[leaf])) {
    refuse("'ends' must name every end node of the tree: ",
           paste(.pex_q(nodes[leaf]), collapse = ", "), ".")
  }
  bad <- setdiff(ends, model$states$name)
  if (length(bad)) refuse(.pex_q(bad[1L]), " is not a state of the model.")
  # Parameters, calculations and tables of the tree join the model's; one of
  # the same name must be the same.
  x <- unclass(model)
  for (sec in c("parameters", "calculations")) {
    a <- x[[sec]]
    b <- tree[[sec]]
    same <- intersect(a$name, b$name)
    for (nm in same) {
      ra <- a[a$name == nm, intersect(names(a), names(b)), drop = FALSE]
      rb <- b[b$name == nm, intersect(names(a), names(b)), drop = FALSE]
      rownames(ra) <- rownames(rb) <- NULL
      if (!isTRUE(all.equal(ra, rb, check.attributes = FALSE))) {
        refuse("the tree and the model both have ", .pex_q(nm), " in ", sec,
               ", with different values: rename it in one of them.")
      }
    }
    x[[sec]] <- rbind(a, .pex_df(b[!b$name %in% same, , drop = FALSE], sec))
  }
  if (length(intersect(unique(x$tables$name), unique(tree$tables$name)))) {
    refuse("the tree and the model have lookup tables of the same name.")
  }
  x$tables <- rbind(x$tables, tree$tables)
  nv <- tree$node_values
  pick <- function(s, node, value) {
    r <- nv$expression[nv$node == node & nv$value == value & nv$strategy == s]
    if (!length(r)) r <- nv$expression[nv$node == node & nv$value == value & !nzchar(nv$strategy)]
    if (length(r)) r[1L] else NA_character_
  }
  wrap <- \(e) if (grepl("^[A-Za-z0-9_.]+$", e)) e else paste0("(", e, ")")
  cats <- tree$cost_categories$name
  new_cats <- setdiff(cats, x$cost_categories$name)
  if (length(new_cats)) {
    x$cost_categories <- rbind(x$cost_categories, .pex_df(
      tree$cost_categories[tree$cost_categories$name %in% new_cats, , drop = FALSE],
      "cost_categories"))
  }
  shares <- list()
  starts <- list()
  for (s in strategies) {
    reach <- character(length(nodes))
    for (j in tr$walk) {
      p <- tr$parent[j]
      if (p == 0L) {
        reach[j] <- "1"
        next
      }
      e <- pick(s, nodes[j], "probability")
      if (is.na(e)) refuse("node ", .pex_q(nodes[j]), " has no probability in ", .pex_q(s), ".")
      if (e %in% c("C", "#")) {
        sib <- setdiff(tr$children[[p]], j)
        others <- vapply(sib, \(k) wrap(pick(s, nodes[k], "probability")), "")
        e <- paste0("1 - ", paste(others, collapse = " - "))
      }
      reach[j] <- if (reach[p] == "1") wrap(e) else paste0(reach[p], " * ", wrap(e))
    }
    for (st in unique(ends)) {
      shares[[length(shares) + 1L]] <- data.frame(
        strategy = s, state = st,
        expression = paste(reach[match(names(ends)[ends == st], nodes)], collapse = " + "))
    }
    for (v in c(cats, "qaly")) {
      terms <- vapply(seq_along(nodes), function(j) {
        e <- pick(s, nodes[j], v)
        if (is.na(e) || !nzchar(e)) "" else paste0(reach[j], " * ", wrap(e))
      }, "")
      terms <- terms[nzchar(terms)]
      if (!length(terms)) next
      total <- paste(terms, collapse = " + ")
      starts[[length(starts) + 1L]] <- data.frame(strategy = s, state = unique(ends),
                                                  value = v, expression = total)
    }
  }
  x$initial_shares <- rbind(x$initial_shares[!x$initial_shares$strategy %in% strategies, ,
                                             drop = FALSE],
                            .pex_df(do.call(rbind, shares), "initial_shares"))
  if (length(starts)) {
    add <- .pex_df(do.call(rbind, starts), "start_values")
    old <- x$start_values
    key <- \(d) paste(d$strategy, d$state, d$value, sep = "\r")
    hit <- match(key(add), key(old))
    for (i in which(!is.na(hit))) {
      add$expression[i] <- paste0(wrap(old$expression[hit[i]]), " + ", wrap(add$expression[i]))
    }
    x$start_values <- rbind(old[!key(old) %in% key(add), , drop = FALSE], add)
  }
  .pex_as_model(x)
}

# Diagnostic tests (D290) -------------------------------------------------------

#' A decision tree of diagnostic test strategies
#'
#' Builds a decision tree in which people with or without the condition are
#' tested and end as true or false positives or negatives (D290), for
#' strategies of one test or several in a row. With `rule = "all"` a later
#' test is done only after a positive result and a person is positive when
#' every test is (confirming positives); with `"any"` a later test is done only
#' after a negative result and a person is positive when any test is. Tests
#' are taken as independent given the condition. Every number is a parameter
#' (prevalence, each test's sensitivity, specificity and cost, and the cost and
#' QALYs of each result), so that the analyses can vary it, and the tree can
#' start a Markov model with [pex_join_tree()].
#'
#' Screening every few years in a Markov model is a detection probability
#' that applies in screening years only, such as
#' `ifelse(abs(time / 3 - round(time / 3)) < 1e-9, sens_A, 0)` for every three
#' years from the start, in a transition from a not-yet-detected state.
#'
#' @param tests A data frame with `name`, `sensitivity`, `specificity` and
#'   `cost` of each test.
#' @param strategies A named list: for each strategy, the tests done in order
#'   (`character(0)` for no testing, whose people are all negative).
#' @param prevalence The share of the people tested who have the condition.
#' @param rule `"all"` or `"any"`, one for every strategy or one each.
#' @param outcomes A data frame with `result` (`"TP"`, `"FN"`, `"FP"` and
#'   `"TN"`), `cost` and `qaly`: the consequences of each result; by default 0.
#'
#' @return A decision tree model.
#' @seealso [pex_join_tree()], [pex_tree_rollback()]
#' @export
#'
#' @examples
#' tests <- data.frame(name = c("A", "B"), sensitivity = c(0.9, 0.8),
#'                     specificity = c(0.8, 0.95), cost = c(10, 20))
#' tree <- pex_diagnostic_tree(tests, list(None = character(0), A = "A",
#'                                         "A then B" = c("A", "B")), 0.1)
#' pex_run(tree)$summary
pex_diagnostic_tree <- function(tests, strategies, prevalence, rule = "all", outcomes = NULL) {
  fn <- "pex_diagnostic_tree"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  need <- c("name", "sensitivity", "specificity", "cost")
  if (!is.data.frame(tests) || !all(need %in% names(tests)) || nrow(tests) == 0L ||
      anyDuplicated(tests$name) || !all(grepl("^[A-Za-z][A-Za-z0-9_]*$", tests$name))) {
    refuse("'tests' must be a data frame with columns ", paste(need, collapse = ", "),
           " and different names of letters, digits and underscores.")
  }
  share <- \(v) is.numeric(v) && all(is.finite(v) & v >= 0 & v <= 1)
  if (!share(tests$sensitivity) || !share(tests$specificity) || !is.numeric(tests$cost) ||
      any(!is.finite(tests$cost))) {
    refuse("sensitivities and specificities must be shares from 0 to 1 and costs numbers.")
  }
  if (!is.list(strategies) || is.null(names(strategies)) || length(strategies) < 2L ||
      anyDuplicated(names(strategies)) || !all(nzchar(names(strategies)))) {
    refuse("'strategies' must be a named list of two or more strategies.")
  }
  for (s in strategies) {
    if (length(s) && (!is.character(s) || !all(s %in% tests$name))) {
      refuse("each strategy must list tests of 'tests'.")
    }
  }
  if (!share(prevalence) || length(prevalence) != 1L) refuse("'prevalence' must be a share.")
  rule <- rep_len(rule, length(strategies))
  if (!all(rule %in% c("all", "any"))) refuse("'rule' must be \"all\" or \"any\".")
  res <- c("TP", "FN", "FP", "TN")
  out <- outcomes %||% data.frame(result = res, cost = 0, qaly = 0)
  if (!is.data.frame(out) || !all(c("result", "cost", "qaly") %in% names(out)) ||
      !setequal(out$result, res)) {
    refuse("'outcomes' must have a row for each of TP, FN, FP and TN with cost and qaly.")
  }
  out <- out[match(res, out$result), ]
  lc <- tolower(res)
  parameters <- data.frame(
    name = c("prev", paste0("sens_", tests$name), paste0("spec_", tests$name),
             paste0("c_test_", tests$name), paste0("c_", lc), paste0("q_", lc)),
    value = c(prevalence, tests$sensitivity, tests$specificity, tests$cost, out$cost, out$qaly),
    description = c("Prevalence of the condition among those tested",
                    paste("Sensitivity of", tests$name), paste("Specificity of", tests$name),
                    paste("Cost of", tests$name),
                    paste("Cost of a", c("true positive", "false negative", "false positive",
                                         "true negative")),
                    paste("QALYs of a", c("true positive", "false negative", "false positive",
                                          "true negative"))),
    stringsAsFactors = FALSE)
  prod_of <- \(x) if (length(x)) paste(x, collapse = " * ") else "1"
  formulas <- lapply(seq_along(strategies), function(k) {
    t <- strategies[[k]]
    if (!length(t)) return(c(pos_d = "0", pos_n = "0", cost = "0"))
    se <- paste0("sens_", t)
    sp <- paste0("spec_", t)
    fail_se <- paste0("(1 - ", se, ")")
    fail_sp <- paste0("(1 - ", sp, ")")
    cost <- vapply(seq_along(t), function(i) {
      if (i == 1L) return(paste0("c_test_", t[1L]))
      before <- seq_len(i - 1L)
      reach <- if (rule[k] == "all") {
        paste0("(prev * ", prod_of(se[before]), " + (1 - prev) * ", prod_of(fail_sp[before]), ")")
      } else {
        paste0("(prev * ", prod_of(fail_se[before]), " + (1 - prev) * ", prod_of(sp[before]), ")")
      }
      paste0(reach, " * c_test_", t[i])
    }, "")
    if (rule[k] == "all") {
      c(pos_d = prod_of(se), pos_n = prod_of(fail_sp), cost = paste(cost, collapse = " + "))
    } else {
      c(pos_d = paste0("1 - ", prod_of(fail_se)), pos_n = paste0("1 - ", prod_of(sp)),
        cost = paste(cost, collapse = " + "))
    }
  })
  names(formulas) <- names(strategies)
  nodes <- data.frame(name = c("Tested", "Condition", "No condition", "True positive",
                               "False negative", "False positive", "True negative"),
                      parent = c("", "Tested", "Tested", "Condition", "Condition",
                                 "No condition", "No condition"))
  nv <- list(c("", "Condition", "probability", "prev"),
             c("", "No condition", "probability", "C"),
             c("", "False negative", "probability", "C"),
             c("", "True negative", "probability", "C"))
  for (s in names(strategies)) {
    f <- formulas[[s]]
    nv <- c(nv, list(c(s, "True positive", "probability", f[["pos_d"]]),
                     c(s, "False positive", "probability", f[["pos_n"]]),
                     c(s, "Tested", "testing", f[["cost"]])))
  }
  ends <- c("True positive", "False negative", "False positive", "True negative")
  for (i in seq_along(ends)) {
    nv <- c(nv, list(c("", ends[i], "consequences", paste0("c_", lc[i])),
                     c("", ends[i], "qaly", paste0("q_", lc[i]))))
  }
  nv <- as.data.frame(do.call(rbind, nv), stringsAsFactors = FALSE)
  names(nv) <- c("strategy", "node", "value", "expression")
  pex_model(name = "Diagnostic test strategies", type = "decision_tree",
            strategies = data.frame(name = names(strategies)),
            cost_categories = data.frame(name = c("testing", "consequences"),
                                         description = c("Tests", "Results of the tests")),
            parameters = parameters, nodes = nodes, node_values = nv)
}

# The app's dialogue for diagnostic test strategies (D290).
.pex_diagnostic_dialog <- function() {
  shiny::modalDialog(
    title = "Build diagnostic test strategies", size = "l",
    shiny::p("Each strategy tests people in a row; the tree ends in true and false positives",
             "and negatives, whose costs and QALYs you give. Every number becomes a",
             "parameter you can change later."),
    shiny::textAreaInput("dx_tests", "Tests, one per line: name; sensitivity; specificity; cost",
                         "A; 0.9; 0.8; 10\nB; 0.8; 0.95; 20", rows = 3, width = "100%"),
    shiny::textAreaInput("dx_strategies", paste("Strategies, one per line: name; tests in order",
                                                "separated by spaces; all or any"),
                         "No test; ; all\nTest A; A; all\nA then B; A B; all", rows = 4,
                         width = "100%"),
    shiny::numericInput("dx_prev", "Prevalence among those tested", 0.1, min = 0, max = 1,
                        step = 0.01, width = "16rem"),
    shiny::textAreaInput("dx_outcomes",
                         "Cost and QALYs of each result: TP; cost; QALYs (and FN, FP, TN)",
                         "TP; 0; 0\nFN; 0; 0\nFP; 0; 0\nTN; 0; 0", rows = 4, width = "100%"),
    shiny::uiOutput("dx_error"),
    footer = shiny::tagList(shiny::modalButton("Cancel"),
                            shiny::actionButton("dx_create", "Create", class = "btn-primary")))
}

# The tree from the dialogue's answers.
.pex_diagnostic_from_dialog <- function(input) {
  rows <- function(text, n, what) {
    lines <- trimws(strsplit(text %||% "", "\n")[[1L]])
    parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
    parts <- lapply(parts, \(p) c(p, rep("", max(0L, n - length(p)))))
    if (!length(parts) || any(lengths(parts) != n)) {
      stop("write each line of ", what, " with ", n, " parts separated by ';'.", call. = FALSE)
    }
    parts
  }
  num <- \(p, i) suppressWarnings(as.numeric(vapply(p, `[`, "", i)))
  t <- rows(input$dx_tests, 4L, "the tests")
  tests <- data.frame(name = vapply(t, `[`, "", 1L), sensitivity = num(t, 2L),
                      specificity = num(t, 3L), cost = num(t, 4L))
  s <- rows(input$dx_strategies, 3L, "the strategies")
  strategies <- stats::setNames(lapply(s, \(p) strsplit(p[2L], "[ ,]+")[[1L]] |>
                                         Filter(f = nzchar)), vapply(s, `[`, "", 1L))
  rule <- vapply(s, \(p) if (nzchar(p[3L])) p[3L] else "all", "")
  o <- rows(input$dx_outcomes, 3L, "the results")
  outcomes <- data.frame(result = toupper(vapply(o, `[`, "", 1L)), cost = num(o, 2L),
                         qaly = num(o, 3L))
  if (anyNA(c(tests$sensitivity, tests$specificity, tests$cost, outcomes$cost,
              outcomes$qaly))) {
    stop("every number must be written in figures.", call. = FALSE)
  }
  pex_diagnostic_tree(tests, strategies, input$dx_prev, rule, outcomes)
}

#' Copy a branch of a decision tree
#'
#' Copies a node with every node below it and attaches the copy under
#' another node, with each strategy's probabilities and values (item 105).
#' The copied nodes take their names with `suffix` added, as a tree's node
#' names are unique.
#'
#' @param model A decision tree `pex_model`.
#' @param node Name of the node to copy, with the nodes below it.
#' @param under Name of the node the copy branches from; not `node` or a
#'   node below it.
#' @param suffix Text added to the names of the copied nodes.
#'
#' @return The model with the copy, as the last branch of `under`.
#' @seealso [pex_model()]
#' @export
#'
#' @examples
#' m <- pex_example("diet_tree")
#' m2 <- pex_copy_subtree(m, "Failure", under = "Success", suffix = " later")
#' m2$nodes
pex_copy_subtree <- function(model, node, under, suffix = " (copy)") {
  model <- .pex_read_model(model, "pex_copy_subtree")
  fail <- function(...) stop("pex_copy_subtree(): ", ..., call. = FALSE)
  if (model$type != "decision_tree") fail("the model must be a decision tree.")
  nodes <- model$nodes
  for (nm in list(node, under)) {
    if (!(is.character(nm) && length(nm) == 1L && nm %in% nodes$name)) {
      fail(.pex_q(as.character(nm)[1L]), " is not a node of the tree.")
    }
  }
  if (!(is.character(suffix) && length(suffix) == 1L && nzchar(suffix))) {
    fail("'suffix' must be a piece of text.")
  }
  # The node and the nodes below it, in the order of the rows.
  copied <- node
  repeat {
    more <- setdiff(nodes$name[nodes$parent %in% copied], copied)
    if (length(more) == 0L) break
    copied <- c(copied, more)
  }
  copied <- nodes$name[nodes$name %in% copied]
  if (under %in% copied) fail(.pex_q(under), " is ", .pex_q(node), " or a node below it.")
  new_names <- paste0(copied, suffix)
  clash <- intersect(new_names, nodes$name)
  if (length(clash) > 0L) {
    fail("the tree already has a node called ", .pex_q(clash[1L]), ": choose another suffix.")
  }
  rows <- nodes[match(copied, nodes$name), , drop = FALSE]
  rename <- stats::setNames(new_names, copied)
  rows$parent <- ifelse(rows$name == node, under, unname(rename[rows$parent]))
  rows$name <- new_names
  nv <- model$node_values
  add <- nv[nv$node %in% copied, , drop = FALSE]
  add$node <- unname(rename[add$node])
  x <- unclass(model)
  x$nodes <- rbind(nodes, rows)
  x$node_values <- rbind(nv, add)
  .pex_as_model(x)
}

#' Insert a node into a decision tree
#'
#' Puts a new node between a node and its branches (item 132): the new node
#' branches from `node`, with probability 1 (`C`, the complement, in every
#' strategy), and `node`'s branches branch from it, keeping their
#' probabilities and values. A node without branches gets the new node as
#' its only branch.
#'
#' @param model A decision tree `pex_model`.
#' @param node Name of the node the new node branches from.
#' @param name Name of the new node, not used by another node.
#' @param description Its description.
#'
#' @return The model with the node inserted.
#' @seealso [pex_copy_subtree()]
#' @export
#'
#' @examples
#' m <- pex_example("diet_tree")
#' m2 <- pex_insert_node(m, m$nodes$name[2], "Follow-up visit")
#' m2$nodes
pex_insert_node <- function(model, node, name, description = "") {
  model <- .pex_read_model(model, "pex_insert_node")
  fail <- function(...) stop("pex_insert_node(): ", ..., call. = FALSE)
  if (model$type != "decision_tree") fail("the model must be a decision tree.")
  nodes <- model$nodes
  if (!(is.character(node) && length(node) == 1L && node %in% nodes$name)) {
    fail(.pex_q(as.character(node)[1L]), " is not a node of the tree.")
  }
  if (!(is.character(name) && length(name) == 1L && nzchar(trimws(name)))) {
    fail("'name' must be the new node's name.")
  }
  name <- trimws(name)
  if (name %in% nodes$name) fail("the tree already has a node called ", .pex_q(name), ".")
  if (nzchar(nodes$link[nodes$name == node] %||% "")) {
    fail(.pex_q(node), " takes the branches of another node; insert the node there.")
  }
  if (!(is.character(description) && length(description) == 1L)) {
    fail("'description' must be a piece of text.")
  }
  nodes$parent[nodes$parent == node] <- name
  at <- match(node, nodes$name)
  row <- nodes[at, , drop = FALSE]
  row$name <- name
  row$description <- description
  row$parent <- node
  if ("link" %in% names(row)) row$link <- ""
  nodes <- rbind(nodes[seq_len(at), , drop = FALSE], row,
                 nodes[-seq_len(at), , drop = FALSE])
  add <- data.frame(strategy = model$strategies$name, node = name, value = "probability",
                    expression = "C", stringsAsFactors = FALSE)
  x <- unclass(model)
  x$nodes <- nodes
  x$node_values <- rbind(model$node_values, add[names(model$node_values)])
  .pex_as_model(x)
}

#' Risk profiles of a decision tree
#'
#' Each strategy's risk profile (item 132): the chance of each payoff at the
#' tree's end nodes, from each path's probability, with the payoffs sorted,
#' their cumulative chance and the chance that the payoff is above or below
#' each value. The plot draws the cumulative profiles, one step line per
#' strategy.
#'
#' @param model A decision tree `pex_model`.
#' @param outcome The payoff: `"cost"`, `"qaly"` (the default), `"ly"`, a
#'   cost category or an outcome counted in its own units.
#'
#' @return A data frame of class `pex_risk_profile`: `strategy`, `value`
#'   (each distinct payoff), `probability`, `cumulative` (the chance of a
#'   payoff at most the value) and `above` (the chance of more), with the
#'   attribute `outcome`; the mean, standard deviation and range of each
#'   strategy's payoff in the attribute `summary`.
#' @export
#'
#' @examples
#' rp <- pex_risk_profile(pex_example("migraine_tree"), "cost")
#' attr(rp, "summary")
#' plot(rp)
pex_risk_profile <- function(model, outcome = "qaly") {
  model <- .pex_read_model(model, "pex_risk_profile")
  fail <- function(...) stop("pex_risk_profile(): ", ..., call. = FALSE)
  if (model$type != "decision_tree") fail("the model must be a decision tree.")
  if (any((model$nodes$kind %||% "") == "sum")) {
    fail("the paths of a tree with summation nodes are not chances that add up to 1.")
  }
  # Each end node's path: its probability and the payoffs along it.
  paths <- pex_run(model)$paths
  col <- if (outcome %in% setdiff(names(paths), c("strategy", "node", "path", "probability"))) {
    outcome
  }
  if (is.null(col)) {
    fail("'outcome' must be one of ", paste(.pex_q(setdiff(names(paths),
      c("strategy", "node", "path", "probability"))), collapse = ", "), ".")
  }
  rows <- lapply(unique(paths$strategy), function(s) {
    d <- paths[paths$strategy == s, , drop = FALSE]
    p <- tapply(d$probability, signif(d[[col]], 12), sum)
    v <- as.numeric(names(p))
    o <- order(v)
    data.frame(strategy = s, value = v[o], probability = unname(as.numeric(p))[o],
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out$cumulative <- stats::ave(out$probability, out$strategy, FUN = cumsum)
  out$above <- pmax(0, 1 - out$cumulative)
  summ <- do.call(rbind, lapply(split(out, factor(out$strategy, unique(out$strategy))), \(d) {
    m <- sum(d$value * d$probability)
    data.frame(strategy = d$strategy[1L], mean = m,
               sd = sqrt(max(0, sum(d$probability * (d$value - m)^2))),
               min = min(d$value[d$probability > 0]), max = max(d$value[d$probability > 0]))
  }))
  rownames(summ) <- NULL
  structure(out, class = c("pex_risk_profile", "data.frame"), outcome = outcome,
            summary = summ)
}

#' @export
plot.pex_risk_profile <- function(x, ...) {
  strategies <- unique(x$strategy)
  # The legend goes under the axis title, as in PExEasy's other plots.
  lg <- .pex_legend_grid(strategies)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  xr <- range(x$value)
  if (diff(xr) == 0) xr <- xr + c(-1, 1) * max(abs(xr[1L]) * 0.1, 0.1)
  .pex_frame(xr, c(0, 1), paste0("Risk profiles: ", attr(x, "outcome")),
             attr(x, "outcome"), "Chance of a value at most this")
  for (k in seq_along(strategies)) {
    d <- x[x$strategy == strategies[k], , drop = FALSE]
    graphics::lines(c(xr[1L], d$value, xr[2L]), c(0, d$cumulative, 1), type = "s",
                    col = .pex_series_col(k), lwd = 2)
  }
  .pex_legend(legend = strategies, col = vapply(seq_along(strategies), .pex_series_col, ""),
              lwd = 2, ncol = lg$ncol)
  invisible(x)
}

# Decisions inside a tree (item 106, D346) ------------------------------------------

#' Strategies from the decisions inside a tree
#'
#' A decision tree's strategies are the choices at its first node. A choice
#' made later, such as the treatment after a positive test, is a node whose
#' branches are the options: `pex_tree_policies()` puts in place of each
#' strategy one strategy for each combination of options at the nodes
#' `decisions` (a policy), in which the chosen branch has probability 1 and
#' the other branches 0. The policies are then compared as any strategies
#' are, by their costs and effects.
#'
#' A branch can also be taken by a condition, as a logic node routes people:
#' give it a probability such as `ifelse(age >= 65, 1, 0)` and the other
#' branch `C`.
#'
#' @param model A decision tree (`type = "decision_tree"`).
#' @param decisions The names of the nodes where a choice is made, each with
#'   two branches or more.
#' @return The model with the policies as its strategies, named by the
#'   strategy and the options chosen, such as `"Test: Treat A"`. A policy has
#'   its strategy's values, and the rows of its budget tables and
#'   calibration targets; the comparator and the strategy of the threshold
#'   analysis become their strategy's first policy.
#' @export
#' @examples
#' p <- pex_tree_policies(pex_example("migraine_tree"), "Emergency room")
#' p$strategies$name
pex_tree_policies <- function(model, decisions) {
  fn <- "pex_tree_policies(): "
  model <- .pex_read_model(model, "pex_tree_policies")
  # Decisions in linked subtrees are among the copies (item 106).
  if (identical(model$type, "decision_tree")) model <- .pex_tree_expand(model)
  if (!identical(model$type, "decision_tree")) {
    stop(fn, "'model' must be a decision tree.", call. = FALSE)
  }
  tr <- .pex_tree(model$nodes)
  if (is.null(tr)) stop(fn, "the tree has errors; run pex_validate().", call. = FALSE)
  if (!is.character(decisions) || length(decisions) == 0L || anyNA(decisions) ||
      anyDuplicated(decisions) > 0L) {
    stop(fn, "'decisions' must be names of nodes of the tree.", call. = FALSE)
  }
  j <- match(decisions, model$nodes$name)
  if (anyNA(j)) stop(fn, "the tree has no node ", .pex_q(decisions[is.na(j)][1L]), ".",
                     call. = FALSE)
  if (any(j == tr$root)) {
    stop(fn, "the first node's choice is between the strategies themselves.", call. = FALSE)
  }
  options <- lapply(j, \(k) model$nodes$name[tr$children[[k]]])
  few <- lengths(options) < 2L
  if (any(few)) {
    stop(fn, .pex_q(decisions[few][1L]), " needs two branches or more to choose from.",
         call. = FALSE)
  }
  # The combinations, the first decision's options changing slowest.
  combos <- rev(expand.grid(rev(options), stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE))
  strategies <- model$strategies
  if (nrow(strategies) * nrow(combos) > 50L) {
    stop(fn, "these decisions make ", nrow(strategies) * nrow(combos), " policies; ",
         "at most 50 can be compared.", call. = FALSE)
  }
  branches <- unlist(options)
  x <- unclass(model)
  first <- character(0)
  new_strategies <- list()
  new_values <- list()
  copies <- list()
  for (s in seq_len(nrow(strategies))) {
    base <- strategies$name[s]
    for (k in seq_len(nrow(combos))) {
      chosen <- unlist(combos[k, ], use.names = FALSE)
      name <- paste0(base, ": ", paste(chosen, collapse = ", "))
      if (nchar(name) > .pex_max_name_chars) {
        stop(fn, "the strategy ", .pex_q(name), " would have a name longer than ",
             .pex_max_name_chars, " characters; shorten the names of the strategy or the ",
             "branches.", call. = FALSE)
      }
      if (k == 1L) first[base] <- name
      desc <- strategies$description[s]
      new_strategies[[length(new_strategies) + 1L]] <- data.frame(
        name = name, description = paste0(desc, if (nzchar(desc)) "; ", "chooses ",
                                          paste(chosen, collapse = ", ")))
      rows <- x$node_values[x$node_values$strategy == base, , drop = FALSE]
      rows <- rows[!(rows$value == "probability" & rows$node %in% branches), , drop = FALSE]
      rows$strategy <- rep(name, nrow(rows))
      # The chosen branch has probability 1 and the others 0.
      picked <- rows[rep(NA_integer_, length(branches)), , drop = FALSE]
      picked$strategy <- name
      picked$node <- branches
      picked$value <- "probability"
      picked$expression <- ifelse(branches %in% chosen, "1", "0")
      new_values[[length(new_values) + 1L]] <- rbind(rows, picked)
      copies[[name]] <- base
    }
  }
  x$strategies <- do.call(rbind, new_strategies)
  x$node_values <- do.call(rbind, new_values)
  rownames(x$strategies) <- rownames(x$node_values) <- NULL
  for (sec in c("budget", "price_changes", "budget_scenarios", "budget_prevalent",
                "calibration_targets")) {
    df <- x[[sec]]
    if (!is.data.frame(df) || nrow(df) == 0L || is.null(df$strategy)) next
    parts <- lapply(names(copies), function(name) {
      d <- df[df$strategy == copies[[name]], , drop = FALSE]
      d$strategy <- rep(name, nrow(d))
      d
    })
    x[[sec]] <- do.call(rbind, c(list(df[!df$strategy %in% strategies$name, , drop = FALSE]),
                                 parts))
    rownames(x[[sec]]) <- NULL
  }
  comp <- x$settings$comparator
  if (!is.na(comp) && comp %in% names(first)) x$settings$comparator <- first[[comp]]
  iv <- x$analysis_settings$threshold_strategy
  if (isTRUE(iv %in% names(first))) x$analysis_settings$threshold_strategy <- first[[iv]]
  .pex_as_model(x)
}

#' The best choice at each decision of a tree
#'
#' Runs every policy of a tree's decisions ([pex_tree_policies()]) and gives,
#' for each strategy, the policy with the most net monetary benefit at a
#' threshold and its choice at each decision node (item 183): the optimal
#' policy as a table, as decision-analysis software gives it.
#' [pex_diagram_svg()] with `reduce = TRUE` draws the reduced tree of a policy,
#' with the chosen branches only.
#'
#' @inheritParams pex_tree_policies
#' @param wtp The threshold; by default the model's.
#' @param outcome `"nmb"` (net monetary benefit at `wtp`), `"qaly"` (most) or
#'   `"cost"` (least).
#'
#' @return A data frame with a row per strategy and decision: `strategy`, the
#'   best `policy` (the strategy of the policies' model), `decision`, the
#'   chosen `branch`, and the policy's `cost`, `qaly` and `nmb`; attribute
#'   `policies`, the policies' model.
#' @seealso [pex_tree_policies()], [pex_diagram_svg()]
#' @export
#'
#' @examples
#' best <- pex_best_policy(pex_example("migraine_tree"), "Emergency room")
#' best
#' svg <- pex_diagram_svg(attr(best, "policies"), best$policy[1L], reduce = TRUE)
pex_best_policy <- function(model, decisions, wtp = NULL, outcome = c("nmb", "qaly", "cost")) {
  fn <- "pex_best_policy"
  outcome <- match.arg(outcome)
  model <- .pex_read_model(model, fn)
  pol <- pex_tree_policies(model, decisions)
  res <- pex_run(pol)$summary
  wtp <- wtp %||% model$settings$wtp
  score <- switch(outcome, nmb = wtp * res$qaly - res$cost, qaly = res$qaly, cost = -res$cost)
  base <- sub(": .*$", "", res$strategy)
  chosen_of <- function(name) strsplit(sub("^[^:]*: ", "", name), ", ", fixed = TRUE)[[1L]]
  out <- do.call(rbind, lapply(unique(base), function(b) {
    k <- which(base == b)
    best <- k[which.max(score[k])]
    data.frame(strategy = b, policy = res$strategy[best], decision = decisions,
               branch = chosen_of(res$strategy[best]), cost = res$cost[best],
               qaly = res$qaly[best], nmb = wtp * res$qaly[best] - res$cost[best],
               stringsAsFactors = FALSE)
  }))
  structure(out, policies = pol, wtp = wtp)
}

#' Decision rules and risk attitudes over a tree's paths
#'
#' Ranks the strategies of a decision tree by rules other than the expected
#' value (item 184): the worst outcome on any path that people take
#' (maximin, the cautious choice), the best (maximax), the largest regret
#' (minimax regret: the strategies share the tree, so at each end node that
#' anyone reaches, a strategy's regret is how much worse its outcome there is
#' than the best strategy's), and, with a risk tolerance, the certainty
#' equivalent of an exponential utility, the sure
#' value a decision maker who dislikes risk would take instead of the
#' strategy's spread of outcomes (Raiffa 1968): -R log(sum p exp(-x / R)) for
#' outcomes x with chances p and risk tolerance R. A larger R is closer to
#' indifference to risk, where the certainty equivalent is the expected
#' value.
#'
#' @param model A decision tree.
#' @param outcome `"nmb"` (net monetary benefit at `wtp`), `"qaly"` or
#'   `"cost"` (less is better: the rules take minus the cost).
#' @param wtp The threshold of the net monetary benefit; by default the
#'   model's.
#' @param risk_tolerance For the certainty equivalent, the risk tolerance R,
#'   in the outcome's units; `NULL` for none.
#'
#' @return A data frame with a row per strategy: `expected`, `worst`, `best`,
#'   `regret` (the largest, as a positive amount) and, with a risk tolerance,
#'   `certainty_equivalent`, in the outcome's units (costs as costs); attribute
#'   `choice`, the strategy each rule picks.
#' @references Raiffa H. Decision analysis: introductory lectures on choices
#'   under uncertainty. Addison-Wesley; 1968.
#' @seealso [pex_risk_profile()], [pex_tree_rollback()]
#' @export
#'
#' @examples
#' r <- pex_decision_rules(pex_example("migraine_tree"), "cost")
#' r
#' attr(r, "choice")
pex_decision_rules <- function(model, outcome = c("nmb", "qaly", "cost"), wtp = NULL,
                               risk_tolerance = NULL) {
  fn <- "pex_decision_rules"
  outcome <- match.arg(outcome)
  model <- .pex_read_model(model, fn)
  if (model$type != "decision_tree") {
    stop(fn, "(): the model must be a decision tree.", call. = FALSE)
  }
  if (!is.null(risk_tolerance) &&
      !(is.numeric(risk_tolerance) && length(risk_tolerance) == 1L && risk_tolerance > 0)) {
    stop(fn, "(): 'risk_tolerance' must be a number above 0.", call. = FALSE)
  }
  if (any((model$nodes$kind %||% "") == "sum")) {
    stop(fn, "(): the paths of a tree with summation nodes are not chances that add up to 1.",
         call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  paths <- pex_run(model)$paths
  paths <- if (is.data.frame(paths)) paths else do.call(rbind, paths)
  x <- switch(outcome, nmb = wtp * paths$qaly - paths$cost, qaly = paths$qaly,
              cost = -paths$cost)
  taken <- paths$probability > 0
  # Each end node's outcome in each strategy, at the end nodes anyone reaches.
  ends <- unique(paths$node[taken])
  strategies <- unique(paths$strategy)
  pay <- vapply(strategies, \(s) x[paths$strategy == s][match(ends, paths$node[
    paths$strategy == s])], numeric(length(ends)))
  pay <- matrix(pay, length(ends), length(strategies))
  regret <- apply(apply(pay, 1L, max) - pay, 2L, max)
  out <- do.call(rbind, lapply(strategies, function(s) {
    k <- paths$strategy == s & taken
    p <- paths$probability[k] / sum(paths$probability[k])
    v <- x[k]
    row <- data.frame(strategy = s, expected = sum(p * v), worst = min(v), best = max(v),
                      regret = regret[match(s, strategies)])
    if (!is.null(risk_tolerance)) {
      R <- risk_tolerance
      m <- min(v)
      # Shifted by the worst outcome, so that exp() cannot overflow.
      row$certainty_equivalent <- m - R * log(sum(p * exp(-(v - m) / R)))
    }
    row
  }))
  pick <- function(col) out$strategy[which.max(out[[col]])]
  choice <- c(expected = pick("expected"), maximin = pick("worst"), maximax = pick("best"),
              minimax_regret = out$strategy[which.min(out$regret)],
              if (!is.null(risk_tolerance)) c(certainty_equivalent = pick("certainty_equivalent")))
  # Costs back as costs: the worst outcome is the highest cost.
  if (outcome == "cost") {
    for (col in intersect(c("expected", "worst", "best", "certainty_equivalent"), names(out))) {
      out[[col]] <- -out[[col]]
    }
  }
  structure(out, choice = choice, outcome = outcome)
}
