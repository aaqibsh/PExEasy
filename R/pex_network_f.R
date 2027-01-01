# Bayesian networks and influence diagrams (item 144): networks of chance
# nodes with probability tables, decisions and values of costs and effects;
# exact inference by variable elimination, evidence cases, influence diagrams
# solved through their equivalent decision tree, their PSA, and networks
# learned from data.

#' Bayesian networks and influence diagrams
#'
#' Builds a network of nodes: chance nodes with a probability for each state
#' given the states of their parents, decisions with the options to choose
#' from, and value nodes of costs and effects (such as QALYs). A network of
#' chance nodes alone is a Bayesian network, whose probabilities given
#' evidence [pex_network_query()] computes; with decisions and values it is an
#' influence diagram, which [pex_network_solve()] solves.
#'
#' `nodes` has a row per node: `name`; `kind`, one of `"chance"` (the default),
#' `"decision"`, `"cost"` and `"effect"` (`"utility"` is an effect); `states`,
#' the states of a chance node or the options of a decision, separated by
#' commas; `parents`, separated by commas: for a chance node the nodes its
#' probabilities depend on, for a decision the chance nodes observed before it
#' is made (and earlier decisions), and for a value node the nodes its value
#' depends on. Optional columns: `model`, for a chance node `"table"` (the
#' default), `"noisy_or"` or `"noisy_max"`; `reveals`, for a chance node
#' observed only after a decision takes an option, written `"Decision =
#' option"`; `n`, for a chance node, the number of observations its
#' probabilities come from, which draws them from Dirichlet (or beta)
#' distributions in [pex_network_psa()] (blank or 0: fixed); and
#' `description`.
#'
#' `probabilities` has a row per probability: `node`, `parents` (the parents'
#' states, as `"Disease = yes, Age = old"`), `state` and `probability`. A row
#' that leaves out a parent, or gives it as `*`, holds for every state of it,
#' as a branch of a probability tree does. A row can also name several states
#' of a parent, separated by `|`, such as `"Severity = mild|moderate"`, and
#' for a parent whose states are all numbers a range: `"Age >= 65"`, `">"`,
#' `"<="`, `"<"`, or `"Age = 40..64"` (both ends included), so that each
#' probability is written once, as in an algebraic decision diagram (survey
#' A18). Of the rows that hold for the parents' states, those naming the
#' most parents win, and of those the row whose states lie within the
#' others', so that a row can make an exception to a wider one; rows that
#' overlap otherwise, such as rows of different parents, are refused. The
#' probabilities of a node add up to 1 for each combination of its
#' parents' states. For a `"noisy_or"` node, whose states are absent and
#' present (in that order), a row gives the chance of the second state from
#' one parent's state alone (`parents` as `"Smoker = yes"`); a row with blank
#' `parents` is the leak, the chance with no cause present (0 when left
#' out). A `"noisy_max"` node has ordered states; its rows give, for one
#' parent's state, a distribution over the node's states, and with blank
#' `parents` the leak's. A parent's first state has no effect.
#'
#' `values` has a row per value: `node`, `parents` (as for probabilities) and
#' `value`, with an optional `se` for the PSA (costs then drawn from gamma
#' distributions, effects from normal ones). `restrictions` has a row per
#' option that cannot be chosen: `decision`, `option` and `when` (states of
#' nodes known when the decision is made, as for `parents`).
#'
#' @param nodes,probabilities,values,restrictions Data frames, or lists of
#'   columns: see Details.
#'
#' @return An object of class `pex_network`.
#' @seealso [pex_network_query()], [pex_network_cases()],
#'   [pex_network_solve()], [pex_network_psa()], [pex_network_learn()],
#'   [pex_network_example()]
#' @examples
#' net <- pex_network_example("diagnosis")
#' pex_network_query(net, evidence = list(Test = "positive"))
#' @export
pex_network <- function(nodes, probabilities = NULL, values = NULL, restrictions = NULL) {
  fn <- "pex_network"
  nd <- .pex_net_frame(nodes, "nodes", fn, list(name = "", kind = "chance", states = "",
                                                parents = "", model = "table", reveals = "",
                                                n = NA_real_, description = ""))
  pr <- .pex_net_frame(probabilities, "probabilities", fn,
                       list(node = "", parents = "", state = "", probability = NA_real_))
  va <- .pex_net_frame(values, "values", fn,
                       list(node = "", parents = "", value = NA_real_, se = NA_real_))
  re <- .pex_net_frame(restrictions, "restrictions", fn,
                       list(decision = "", option = "", when = ""))
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (nrow(nd) == 0L) fail("'nodes' has no rows.")
  nd$kind <- tolower(nd$kind)
  nd$kind[nd$kind == "utility"] <- "effect"
  nd$model <- tolower(nd$model)
  nd$model[!nzchar(nd$model)] <- "table"
  names_ok <- nzchar(nd$name) & !grepl("[,=*]", nd$name)
  if (!all(names_ok)) fail("node names cannot be blank or hold a comma, = or *: ",
                           .pex_q(nd$name[!names_ok][1L]), ".")
  if (anyDuplicated(nd$name)) fail("node ", .pex_q(nd$name[duplicated(nd$name)][1L]),
                                   " is named twice.")
  bad_kind <- !nd$kind %in% c("chance", "decision", "cost", "effect")
  if (any(bad_kind)) fail("node ", .pex_q(nd$name[bad_kind][1L]), ": the kind must be ",
                          "chance, decision, cost or effect.")
  kind <- stats::setNames(nd$kind, nd$name)
  states <- stats::setNames(lapply(nd$states, .pex_net_split), nd$name)
  parents <- stats::setNames(lapply(nd$parents, .pex_net_split), nd$name)
  for (x in nd$name) {
    s <- states[[x]]
    if (kind[[x]] %in% c("chance", "decision")) {
      if (length(s) < 2L) fail("node ", .pex_q(x), " needs two or more states, separated ",
                               "by commas.")
      if (anyDuplicated(s) || any(grepl("[=*]", s))) {
        fail("node ", .pex_q(x), ": its states must differ and hold no = or *.")
      }
    } else if (length(s) > 0L) {
      fail("value node ", .pex_q(x), " has no states.")
    }
    p <- parents[[x]]
    unknown <- setdiff(p, nd$name)
    if (length(unknown)) fail("node ", .pex_q(x), ": parent ", .pex_q(unknown[1L]),
                              " is not a node.")
    if (any(kind[p] %in% c("cost", "effect"))) {
      fail("node ", .pex_q(x), ": a value node cannot be a parent.")
    }
    if (x %in% p || anyDuplicated(p)) fail("node ", .pex_q(x), ": its parents repeat or ",
                                           "hold itself.")
  }
  order <- .pex_net_topo(parents, nd$name)
  if (is.null(order)) fail("the links make a loop: a node cannot be its own ancestor.")
  model <- stats::setNames(nd$model, nd$name)
  for (x in nd$name[kind == "chance"]) {
    if (!model[[x]] %in% c("table", "noisy_or", "noisy_max")) {
      fail("node ", .pex_q(x), ": the model must be table, noisy_or or noisy_max.")
    }
    if (model[[x]] == "noisy_or" && length(states[[x]]) != 2L) {
      fail("noisy-or node ", .pex_q(x), " needs two states: absent and present.")
    }
  }
  if (any(model[kind != "chance"] != "table")) {
    fail("only chance nodes have a model of their probabilities.")
  }
  # Variables revealed only by a decision's option (item 144, asymmetric).
  reveals <- list()
  for (k in which(nzchar(nd$reveals))) {
    x <- nd$name[k]
    cond <- .pex_net_config(nd$reveals[k], c(nd$name), states, fn,
                            paste0("node ", .pex_q(x), "'s reveals"))
    d <- names(cond)
    if (kind[[x]] != "chance" || length(d) != 1L || kind[[d]] != "decision") {
      fail("node ", .pex_q(x), ": reveals is for a chance node, as \"Decision = option\".")
    }
    reveals[[x]] <- cond
  }
  n <- stats::setNames(suppressWarnings(as.numeric(nd$n)), nd$name)
  if (any(!is.na(n) & n < 0)) fail("'n' must be 0 or more.")
  net <- list(nodes = nd, kind = kind, states = states, parents = parents, model = model,
              reveals = reveals, n = n, order = order, probabilities = pr, values = va,
              restrictions = re)
  net$cpt <- list()
  net$noisy <- list()
  for (x in order[kind[order] == "chance"]) {
    rows <- pr[pr$node == x, , drop = FALSE]
    if (model[[x]] == "table") {
      net$cpt[[x]] <- .pex_net_table(x, net, rows, fn)
    } else {
      net$noisy[[x]] <- .pex_net_noisy_parts(x, net, rows, fn)
      net$cpt[[x]] <- .pex_net_noisy_cpt(x, net, net$noisy[[x]])
    }
  }
  unknown <- setdiff(pr$node, names(kind)[kind == "chance"])
  if (length(unknown)) fail("probabilities: ", .pex_q(unknown[1L]), " is not a chance node.")
  net$value <- net$value_se <- list()
  for (x in nd$name[kind %in% c("cost", "effect")]) {
    rows <- va[va$node == x, , drop = FALSE]
    net$value[[x]] <- .pex_net_value_table(x, net, rows, "value", fn)
    net$value_se[[x]] <- .pex_net_value_table(x, net, rows, "se", fn, need = FALSE)
  }
  unknown <- setdiff(va$node, names(net$value))
  if (length(unknown)) fail("values: ", .pex_q(unknown[1L]), " is not a cost or effect node.")
  net$restrict <- lapply(seq_len(nrow(re)), function(k) {
    d <- re$decision[k]
    if (!d %in% names(kind) || kind[[d]] != "decision") {
      fail("restrictions, row ", k, ": ", .pex_q(d), " is not a decision.")
    }
    if (!re$option[k] %in% states[[d]]) {
      fail("restrictions, row ", k, ": ", .pex_q(re$option[k]), " is not an option of ",
           .pex_q(d), ".")
    }
    list(decision = d, option = re$option[k],
         when = .pex_net_config(re$when[k], nd$name, states, fn,
                                paste0("restrictions, row ", k)))
  })
  structure(net, class = "pex_network")
}

# A table of the network as a data frame with the columns of `defaults`
# (those missing take their default), its text columns trimmed.
.pex_net_frame <- function(x, what, fn, defaults) {
  if (is.null(x)) x <- list()
  if (is.list(x) && !is.data.frame(x)) {
    if (length(x) > 0L && length(unique(lengths(x))) != 1L) {
      stop(fn, "(): '", what, "' must be a table with columns of equal length.",
           call. = FALSE)
    }
    x <- as.data.frame(x, stringsAsFactors = FALSE)
  }
  if (!is.data.frame(x)) stop(fn, "(): '", what, "' must be a data frame.", call. = FALSE)
  n <- nrow(x)
  out <- lapply(names(defaults), function(nm) {
    d <- defaults[[nm]]
    v <- if (nm %in% names(x)) x[[nm]] else rep(d, n)
    if (is.character(d)) {
      v <- as.character(v)
      v[is.na(v)] <- ""
      trimws(v)
    } else {
      suppressWarnings(as.numeric(v))
    }
  })
  as.data.frame(stats::setNames(out, names(defaults)), stringsAsFactors = FALSE)
}

.pex_net_split <- function(text) {
  if (length(text) == 0L || is.na(text) || !nzchar(trimws(text))) return(character(0))
  parts <- trimws(strsplit(text, ",", fixed = TRUE)[[1L]])
  parts[nzchar(parts)]
}

# States of nodes written "A = x, B = y" as a named character vector; "*"
# (any state) is left out. `allowed` are the nodes it may name.
.pex_net_config <- function(text, allowed, states, fn, where) {
  parts <- .pex_net_split(text)
  out <- character(0)
  for (p in parts) {
    kv <- trimws(strsplit(p, "=", fixed = TRUE)[[1L]])
    if (length(kv) != 2L || !nzchar(kv[1L]) || !nzchar(kv[2L])) {
      stop(fn, "(): ", where, ": write states as \"Node = state\", separated by commas, not ",
           .pex_q(p), ".", call. = FALSE)
    }
    if (!kv[1L] %in% allowed) {
      stop(fn, "(): ", where, ": ", .pex_q(kv[1L]), " is not ",
           if (length(allowed) < 30L) paste0("one of ", paste(.pex_q(allowed), collapse = ", "))
           else "a node it can name", ".", call. = FALSE)
    }
    if (kv[1L] %in% names(out)) {
      stop(fn, "(): ", where, ": ", .pex_q(kv[1L]), " is named twice.", call. = FALSE)
    }
    if (kv[2L] == "*") next
    if (!kv[2L] %in% states[[kv[1L]]]) {
      stop(fn, "(): ", where, ": ", .pex_q(kv[2L]), " is not a state of ", .pex_q(kv[1L]),
           ".", call. = FALSE)
    }
    out[[kv[1L]]] <- kv[2L]
  }
  out
}

# A row's states of its parents (survey A18), as a list of each named
# parent's states: "A = x" one state, "A = x|y" any of several, and for a
# parent whose states are all numbers "A >= 65", "A > 64", "A <= 40",
# "A < 40" or "A = 40..64" (from one to the other, both included); "*" or a
# parent left out holds for every state. A value that is itself a state is
# that state.
.pex_net_condition <- function(text, allowed, states, fn, where) {
  fail <- function(...) stop(fn, "(): ", where, ": ", ..., call. = FALSE)
  out <- list()
  for (p in .pex_net_split(text)) {
    m <- regmatches(p, regexec("^([^<>=]*[^<>= ])\\s*(<=|>=|<|>|=)\\s*(.*[^ ])$", p))[[1L]]
    if (length(m) != 4L) {
      fail("write states as \"Node = state\", separated by commas, not ", .pex_q(p), ".")
    }
    node <- trimws(m[2L])
    op <- m[3L]
    val <- trimws(m[4L])
    if (!node %in% allowed) {
      fail(.pex_q(node), " is not ",
           if (length(allowed) < 30L) paste0("one of ", paste(.pex_q(allowed), collapse = ", "))
           else "a node it can name", ".")
    }
    if (node %in% names(out)) fail(.pex_q(node), " is named twice.")
    st <- states[[node]]
    if (op == "=" && val == "*") next
    if (op == "=" && (val %in% st || !grepl("..", val, fixed = TRUE))) {
      want <- if (val %in% st) val else unique(trimws(strsplit(val, "|", fixed = TRUE)[[1L]]))
      bad <- setdiff(want, st)
      if (length(bad) > 0L) fail(.pex_q(bad[1L]), " is not a state of ", .pex_q(node), ".")
      out[[node]] <- st[st %in% want]
      next
    }
    num <- suppressWarnings(as.numeric(st))
    if (anyNA(num)) {
      fail(.pex_q(p), " compares ", .pex_q(node), " with numbers, but its states are not all ",
           "numbers.")
    }
    if (op == "=") {
      ab <- suppressWarnings(as.numeric(trimws(strsplit(val, "..", fixed = TRUE)[[1L]])))
      if (length(ab) != 2L || anyNA(ab) || ab[1L] > ab[2L]) {
        fail("write a range as \"", node, " = 40..64\", from the lower number, not ", .pex_q(p),
             ".")
      }
      keep <- num >= ab[1L] & num <= ab[2L]
    } else {
      v <- suppressWarnings(as.numeric(val))
      if (is.na(v)) fail("compare ", .pex_q(node), " with a number, such as \"", node, " ", op,
                         " ", st[1L], "\", not ", .pex_q(p), ".")
      keep <- switch(op, `>=` = num >= v, `>` = num > v, `<=` = num <= v, `<` = num < v)
    }
    if (!any(keep)) fail("no state of ", .pex_q(node), " is in ", .pex_q(p), ".")
    out[[node]] <- st[keep]
  }
  out
}

# The nodes in an order where each comes after its parents, or NULL if the
# links make a loop.
.pex_net_topo <- function(parents, nodes) {
  done <- character(0)
  left <- nodes
  while (length(left)) {
    ready <- left[vapply(left, \(x) all(parents[[x]] %in% done), logical(1))]
    if (length(ready) == 0L) return(NULL)
    done <- c(done, ready)
    left <- setdiff(left, ready)
  }
  done
}

# For each combination of the parents' states (in the order of an array, the
# first parent's states changing fastest), the rows that hold for it: the
# group of rows naming the same states of the most parents, and of those the
# row whose states lie within each other's (survey A18), so that a row can
# make an exception to a wider one; rows that overlap otherwise, such as rows
# of different parents, are refused (D417).
.pex_net_resolve <- function(x, parents, states, rows, fn, what) {
  pst <- states[parents]
  configs <- if (length(parents)) {
    expand.grid(pst, stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
  } else {
    data.frame(row.names = 1L)
  }
  conf <- lapply(seq_len(nrow(rows)), function(k) {
    .pex_net_condition(rows$parents[k], parents, states, fn,
                       paste0(what, " of ", .pex_q(x), ", row ", k))
  })
  # The same states however written: parents in their order, states in theirs.
  key <- vapply(conf, function(cf) {
    nm <- names(cf)[order(match(names(cf), parents))]
    paste(nm, vapply(nm, \(n) paste(cf[[n]], collapse = "|"), ""), sep = "=", collapse = ",")
  }, "")
  spec <- lengths(conf)
  # Whether row r's combinations of states lie within row q's.
  inside <- function(r, q) {
    all(vapply(union(names(conf[[r]]), names(conf[[q]])), function(p) {
      all((conf[[r]][[p]] %||% pst[[p]]) %in% (conf[[q]][[p]] %||% pst[[p]]))
    }, logical(1)))
  }
  lapply(seq_len(nrow(configs)), function(j) {
    here <- if (length(parents)) {
      stats::setNames(vapply(configs, \(col) col[j], ""), parents)
    } else {
      character(0)
    }
    match_row <- vapply(conf, function(cf) {
      all(vapply(names(cf), \(n) here[[n]] %in% cf[[n]], logical(1)))
    }, logical(1))
    if (!any(match_row)) {
      stop(fn, "(): no ", what, " of ", .pex_q(x), " holds for ",
           .pex_net_text(here), ".", call. = FALSE)
    }
    best <- which(match_row & spec == max(spec[match_row]))
    if (length(unique(key[best])) > 1L) {
      within <- vapply(best, function(r) {
        all(vapply(best[key[best] != key[r]], \(q) inside(r, q), logical(1)))
      }, logical(1))
      if (any(within)) best <- best[within]
    }
    if (length(unique(key[best])) > 1L) {
      stop(fn, "(): the ", what, " of ", .pex_q(x), " for ", .pex_q(rows$parents[best[1L]]),
           " and for ", .pex_q(rows$parents[best[best != best[1L] &
                                                    key[best] != key[best[1L]]][1L]]),
           " both hold for ", .pex_net_text(here), ": give a row for these states.",
           call. = FALSE)
    }
    best
  })
}

.pex_net_text <- function(cfg) {
  if (length(cfg) == 0L) return("no parents")
  paste(names(cfg), cfg, sep = " = ", collapse = ", ")
}

.pex_net_table <- function(x, net, rows, fn) {
  st <- net$states[[x]]
  pa <- net$parents[[x]]
  bad <- !rows$state %in% st
  if (any(bad)) stop(fn, "(): probabilities of ", .pex_q(x), ": ", .pex_q(rows$state[bad][1L]),
                     " is not one of its states.", call. = FALSE)
  if (any(is.na(rows$probability) | rows$probability < 0 | rows$probability > 1)) {
    stop(fn, "(): probabilities of ", .pex_q(x), " must be numbers from 0 to 1.",
         call. = FALSE)
  }
  groups <- .pex_net_resolve(x, pa, net$states, rows, fn, "probabilities")
  dims <- c(length(st), lengths(net$states[pa]))
  cpt <- array(0, dims, dimnames = c(stats::setNames(list(st), x), net$states[pa]))
  m <- matrix(0, length(st), length(groups))
  for (j in seq_along(groups)) {
    g <- groups[[j]]
    if (anyDuplicated(rows$state[g]) || !setequal(rows$state[g], st)) {
      stop(fn, "(): the probabilities of ", .pex_q(x), " for ",
           .pex_q(rows$parents[g[1L]] %||% ""), " must give each of its states once.",
           call. = FALSE)
    }
    p <- rows$probability[g][match(st, rows$state[g])]
    if (abs(sum(p) - 1) > 1e-6) {
      stop(fn, "(): the probabilities of ", .pex_q(x), " for ",
           if (nzchar(rows$parents[g[1L]])) .pex_q(rows$parents[g[1L]]) else "its states",
           " add up to ", format(sum(p), digits = 6), ", not 1.", call. = FALSE)
    }
    m[, j] <- p / sum(p)
  }
  cpt[] <- m
  cpt
}

# The parts of a noisy-or or noisy-max node: the leak's distribution over the
# node's states and, for each parent, a distribution for each of its states
# (the first state, which has no effect, has all its chance on the node's
# first state).
.pex_net_noisy_parts <- function(x, net, rows, fn) {
  st <- net$states[[x]]
  pa <- net$parents[[x]]
  noisy_or <- net$model[[x]] == "noisy_or"
  fail <- function(...) stop(fn, "(): noisy node ", .pex_q(x), ": ", ..., call. = FALSE)
  if (any(is.na(rows$probability) | rows$probability < 0 | rows$probability > 1)) {
    fail("its probabilities must be numbers from 0 to 1.")
  }
  if (any(!rows$state %in% st)) fail(.pex_q(rows$state[!rows$state %in% st][1L]),
                                     " is not one of its states.")
  conf <- lapply(seq_len(nrow(rows)), function(k) {
    cf <- .pex_net_config(rows$parents[k], pa, net$states, fn,
                          paste0("noisy node ", .pex_q(x), ", row ", k))
    if (length(cf) > 1L) fail("each row is for the state of one parent, or blank for the leak.")
    cf
  })
  dist_of <- function(sel, what) {
    if (!any(sel)) return(NULL)
    if (noisy_or) {
      if (sum(sel) != 1L || rows$state[sel] != st[2L]) {
        fail("give one probability of ", .pex_q(st[2L]), " for ", what, ".")
      }
      return(c(1 - rows$probability[sel], rows$probability[sel]))
    }
    if (anyDuplicated(rows$state[sel]) || !setequal(rows$state[sel], st)) {
      fail("give a probability for each of its states for ", what, ".")
    }
    p <- rows$probability[sel][match(st, rows$state[sel])]
    if (abs(sum(p) - 1) > 1e-6) fail("the probabilities for ", what, " add up to ",
                                     format(sum(p), digits = 6), ", not 1.")
    p
  }
  leak <- dist_of(lengths(conf) == 0L, "the leak") %||% c(1, rep(0, length(st) - 1L))
  links <- lapply(stats::setNames(nm = pa), function(p) {
    ps <- net$states[[p]]
    m <- matrix(0, length(ps), length(st), dimnames = list(ps, st))
    m[1L, 1L] <- 1
    for (s in ps[-1L]) {
      sel <- vapply(conf, \(cf) identical(unname(cf[p]), s), logical(1))
      d <- dist_of(sel, paste0(p, " = ", s))
      if (is.null(d)) fail("give the probability for ", p, " = ", s, ".")
      m[s, ] <- d
    }
    m
  })
  list(leak = leak, links = links)
}

# A noisy-max table from its parts: P(node <= y | parents) is the product of
# the leak's and each parent's cumulative probabilities (noisy-or is its
# two-state case).
.pex_net_noisy_cpt <- function(x, net, parts) {
  st <- net$states[[x]]
  pa <- net$parents[[x]]
  pst <- net$states[pa]
  configs <- if (length(pa)) {
    expand.grid(lapply(pst, seq_along), KEEP.OUT.ATTRS = FALSE)
  } else {
    data.frame(row.names = 1L)
  }
  cum_leak <- cumsum(parts$leak)
  cpt <- array(0, c(length(st), lengths(pst)), dimnames = c(stats::setNames(list(st), x), pst))
  m <- vapply(seq_len(nrow(configs)), function(j) {
    f <- cum_leak
    for (k in seq_along(pa)) f <- f * cumsum(parts$links[[pa[k]]][configs[j, k], ])
    pmax(diff(c(0, pmin(f, 1))), 0)
  }, numeric(length(st)))
  cpt[] <- m
  cpt
}

# A value node's values (`col` "value" or "se") as an array over its parents'
# states, or one number when it has none.
.pex_net_value_table <- function(x, net, rows, col, fn, need = TRUE) {
  pa <- net$parents[[x]]
  if (!need && all(is.na(rows[[col]]))) return(NULL)
  if (nrow(rows) == 0L) stop(fn, "(): value node ", .pex_q(x), " has no values.",
                             call. = FALSE)
  groups <- .pex_net_resolve(x, pa, net$states, rows, fn, "values")
  v <- vapply(groups, function(g) {
    if (length(g) != 1L) {
      stop(fn, "(): value node ", .pex_q(x), " has two values for ",
           .pex_q(rows$parents[g[1L]]), ".", call. = FALSE)
    }
    rows[[col]][g]
  }, numeric(1))
  if (need && any(!is.finite(v))) {
    stop(fn, "(): the values of ", .pex_q(x), " must be finite numbers.", call. = FALSE)
  }
  if (length(pa) == 0L) return(v)
  array(v, lengths(net$states[pa]), dimnames = net$states[pa])
}

#' @export
print.pex_network <- function(x, ...) {
  k <- table(factor(x$kind, c("chance", "decision", "cost", "effect")))
  cat("PExEasy network: ", k[["chance"]], " chance nodes, ", k[["decision"]], " decisions, ",
      k[["cost"]] + k[["effect"]], " value nodes\n", sep = "")
  for (nm in x$order) {
    cat("  ", nm, " (", x$kind[[nm]],
        if (length(x$states[[nm]])) paste0(": ", paste(x$states[[nm]], collapse = ", ")),
        ")", if (length(x$parents[[nm]])) paste0(" <- ", paste(x$parents[[nm]],
                                                              collapse = ", ")),
        "\n", sep = "")
  }
  invisible(x)
}

# Factors and exact inference -----------------------------------------------------
# A factor is an array whose dimensions are named after its nodes; a number
# is a factor of no nodes.

.pex_fac_vars <- function(f) names(dimnames(f))

.pex_fac_index <- function(d, v, ov) {
  n <- prod(d)
  li <- numeric(n)
  stride <- cumprod(c(1, d[ov]))[seq_along(ov)]
  each <- cumprod(c(1, d))[seq_along(d)]
  for (k in seq_along(ov)) {
    pos <- match(ov[k], v)
    li <- li + rep(rep(seq_len(d[pos]) - 1, each = each[pos]), length.out = n) * stride[k]
  }
  li + 1
}

.pex_fac_prod <- function(f, g) {
  fv <- .pex_fac_vars(f)
  gv <- .pex_fac_vars(g)
  if (length(fv) == 0L) return(as.vector(f) * g)
  if (length(gv) == 0L) return(f * as.vector(g))
  v <- union(fv, gv)
  dn <- c(dimnames(f), dimnames(g)[setdiff(gv, fv)])[v]
  d <- lengths(dn)
  out <- as.vector(f)[.pex_fac_index(d, v, fv)] * as.vector(g)[.pex_fac_index(d, v, gv)]
  array(out, d, dimnames = dn)
}

.pex_fac_sum <- function(f, var) {
  v <- .pex_fac_vars(f)
  pos <- match(var, v)
  if (length(v) == 1L) return(sum(f))
  keep <- v[-pos]
  a <- aperm(f, c(seq_along(v)[-pos], pos))
  array(rowSums(matrix(a, ncol = dim(f)[pos])), dim(f)[-pos], dimnames = dimnames(f)[-pos])
}

.pex_fac_reduce <- function(f, var, state) {
  v <- .pex_fac_vars(f)
  pos <- match(var, v)
  if (is.na(pos)) return(f)
  args <- rep(list(TRUE), length(v))
  args[[pos]] <- match(state, dimnames(f)[[pos]])
  r <- do.call(`[`, c(list(f), args, list(drop = FALSE)))
  if (length(v) == 1L) return(as.vector(r))
  array(r, dim(r)[-pos], dimnames = dimnames(r)[-pos])
}

.pex_net_ancestors <- function(net, nodes) {
  out <- character(0)
  todo <- nodes
  while (length(todo)) {
    x <- todo[1L]
    todo <- todo[-1L]
    if (x %in% out) next
    out <- c(out, x)
    todo <- c(todo, net$parents[[x]])
  }
  out
}

# The joint probability of the nodes `query` with the evidence: `hard`, states
# of nodes (decisions included), and `soft`, likelihoods of the states of
# nodes. Returns the array over `query` (in its order, unnormalised) and the
# probability of the evidence, by variable elimination over the nodes that
# matter (the ancestors of the query and the evidence).
.pex_net_joint <- function(net, query, hard = character(0), soft = list()) {
  query <- setdiff(query, names(hard))
  relevant <- .pex_net_ancestors(net, c(query, names(hard), names(soft)))
  factors <- list()
  for (x in relevant) {
    if (net$kind[[x]] == "decision") {
      if (!x %in% names(hard)) {
        stop("Decision ", .pex_q(x), " has no option chosen.", call. = FALSE)
      }
      next
    }
    f <- net$cpt[[x]]
    for (h in intersect(names(hard), .pex_fac_vars(f))) f <- .pex_fac_reduce(f, h, hard[[h]])
    factors[[length(factors) + 1L]] <- f
  }
  for (s in setdiff(names(soft), names(hard))) {
    lik <- soft[[s]]
    st <- net$states[[s]]
    a <- array(as.numeric(lik[st]), length(st), dimnames = stats::setNames(list(st), s))
    factors[[length(factors) + 1L]] <- a
  }
  all_vars <- unique(unlist(lapply(factors, .pex_fac_vars)))
  eliminate <- setdiff(all_vars, query)
  while (length(eliminate)) {
    # The node whose factors make the smallest product next.
    cost <- vapply(eliminate, function(v) {
      with_v <- vapply(factors, \(f) v %in% .pex_fac_vars(f), logical(1))
      vars <- unique(unlist(lapply(factors[with_v], .pex_fac_vars)))
      prod(lengths(net$states[vars]))
    }, numeric(1))
    v <- eliminate[which.min(cost)]
    with_v <- vapply(factors, \(f) v %in% .pex_fac_vars(f), logical(1))
    g <- Reduce(.pex_fac_prod, factors[with_v])
    factors <- c(factors[!with_v], list(.pex_fac_sum(g, v)))
    eliminate <- setdiff(eliminate, v)
  }
  joint <- if (length(factors)) Reduce(.pex_fac_prod, factors) else 1
  if (length(query) == 0L) return(list(table = sum(joint), p = sum(joint)))
  qv <- .pex_fac_vars(joint)
  missing_q <- setdiff(query, qv)
  for (q in missing_q) {
    st <- net$states[[q]]
    joint <- .pex_fac_prod(joint, array(1, length(st), dimnames = stats::setNames(list(st), q)))
  }
  joint <- aperm(joint, match(query, .pex_fac_vars(joint)))
  list(table = joint, p = sum(joint))
}

# Evidence as hard states and soft likelihoods, checked.
.pex_net_evidence <- function(net, evidence, fn) {
  hard <- character(0)
  soft <- list()
  if (is.null(evidence) || length(evidence) == 0L) return(list(hard = hard, soft = soft))
  if (is.data.frame(evidence)) evidence <- as.list(evidence[1L, , drop = FALSE])
  if (!is.list(evidence) && !is.character(evidence)) {
    stop(fn, "(): 'evidence' must be a list of states, named by node.", call. = FALSE)
  }
  for (x in names(evidence)) {
    e <- evidence[[x]]
    if (!x %in% names(net$kind) || !net$kind[[x]] %in% c("chance", "decision")) {
      stop(fn, "(): evidence on ", .pex_q(x), ", which is not a chance node or decision.",
           call. = FALSE)
    }
    st <- net$states[[x]]
    if (length(e) == 0L || (length(e) == 1L && (is.na(e) || !nzchar(as.character(e))))) next
    if (is.character(e) && length(e) == 1L) {
      if (!e %in% st) stop(fn, "(): ", .pex_q(e), " is not a state of ", .pex_q(x), ".",
                           call. = FALSE)
      hard[[x]] <- e
    } else if (is.numeric(e) && length(e) == length(st) && all(e >= 0) && sum(e) > 0) {
      if (!is.null(names(e)) && !setequal(names(e), st)) {
        stop(fn, "(): the likelihoods of ", .pex_q(x), " must be named by its states.",
             call. = FALSE)
      }
      if (is.null(names(e))) names(e) <- st
      if (net$kind[[x]] == "decision") {
        stop(fn, "(): a decision takes an option, not likelihoods.", call. = FALSE)
      }
      soft[[x]] <- e
    } else {
      stop(fn, "(): the evidence on ", .pex_q(x), " must be one of its states or a ",
           "likelihood for each of its states.", call. = FALSE)
    }
  }
  list(hard = hard, soft = soft)
}

#' Probabilities of a Bayesian network given evidence
#'
#' Computes the probability of each state of the network's chance nodes, before
#' and after the evidence, exactly (by variable elimination). Evidence is a
#' state of a node, as `list(Test = "positive")`, or likelihoods of its states,
#' as `list(Test = c(positive = 0.9, negative = 0.2))` (soft evidence), and in
#' an influence diagram can fix decisions' options.
#'
#' @param net A network from [pex_network()].
#' @param evidence A list of evidence, named by node.
#' @param nodes The nodes to show (by default every chance node).
#'
#' @return A data frame with `node`, `state`, `prior` and `posterior`, with
#'   the probability of the evidence as the attribute `p_evidence`.
#' @seealso [pex_network()], [pex_network_cases()]
#' @examples
#' net <- pex_network_example("diagnosis")
#' pex_network_query(net, list(Test = "positive", Smoker = "yes"))
#' @export
pex_network_query <- function(net, evidence = NULL, nodes = NULL) {
  fn <- "pex_network_query"
  if (!inherits(net, "pex_network")) stop(fn, "(): 'net' must be a network from ",
                                          "pex_network().", call. = FALSE)
  ev <- .pex_net_evidence(net, evidence, fn)
  decisions <- names(net$kind)[net$kind == "decision"]
  unfixed <- setdiff(decisions, names(ev$hard))
  nodes <- nodes %||% names(net$kind)[net$kind == "chance"]
  bad <- setdiff(nodes, names(net$kind)[net$kind == "chance"])
  if (length(bad)) stop(fn, "(): ", .pex_q(bad[1L]), " is not a chance node.", call. = FALSE)
  needs <- intersect(unfixed, .pex_net_ancestors(net, c(nodes, names(ev$hard),
                                                         names(ev$soft))))
  if (length(needs)) {
    stop(fn, "(): give an option of decision ", .pex_q(needs[1L]), " in 'evidence', as the ",
         "probabilities depend on it.", call. = FALSE)
  }
  decided <- ev$hard[intersect(names(ev$hard), decisions)]
  p_e <- .pex_net_joint(net, character(0), ev$hard, ev$soft)$p
  if (!(p_e > 0)) stop(fn, "(): the evidence is impossible in this network.", call. = FALSE)
  out <- do.call(rbind, lapply(nodes, function(x) {
    st <- net$states[[x]]
    prior <- .pex_net_joint(net, x, decided)$table
    post <- if (x %in% names(ev$hard)) {
      as.numeric(st == ev$hard[[x]])
    } else {
      jt <- .pex_net_joint(net, x, ev$hard, ev$soft)
      as.vector(jt$table) / jt$p
    }
    data.frame(node = x, state = st, prior = as.vector(prior) / sum(prior),
               posterior = post, stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  attr(out, "p_evidence") <- p_e
  out
}

#' Evidence cases of a Bayesian network side by side
#'
#' Computes the probabilities of the network's nodes for several sets of
#' findings at once, such as patients with different test results: one column
#' per case. The cases are a data frame, or the path of a CSV file, with one
#' row per case and a column per observed node (a blank cell is not
#' observed); a column `case` names the cases.
#'
#' @param net A network from [pex_network()].
#' @param cases A data frame of cases, or the path of a CSV file of them.
#' @param nodes The nodes to show (by default the chance nodes not observed in
#'   every case).
#'
#' @return A data frame with `node`, `state`, `prior` and a column of
#'   probabilities per case, with the probability of each case's evidence as
#'   the attribute `p_evidence`.
#' @seealso [pex_network_query()]
#' @examples
#' net <- pex_network_example("diagnosis")
#' cases <- data.frame(case = c("A", "B"), Test = c("positive", "negative"),
#'                     Smoker = c("yes", ""))
#' pex_network_cases(net, cases)
#' @export
pex_network_cases <- function(net, cases, nodes = NULL) {
  fn <- "pex_network_cases"
  if (!inherits(net, "pex_network")) stop(fn, "(): 'net' must be a network from ",
                                          "pex_network().", call. = FALSE)
  if (is.character(cases) && length(cases) == 1L) {
    if (!file.exists(cases)) stop(fn, "(): the file ", .pex_q(cases), " does not exist.",
                                  call. = FALSE)
    cases <- utils::read.csv(cases, colClasses = "character", check.names = FALSE,
                             na.strings = character(0), encoding = "UTF-8")
  }
  if (!is.data.frame(cases) || nrow(cases) == 0L) {
    stop(fn, "(): 'cases' must be a data frame with a row per case.", call. = FALSE)
  }
  labels <- if ("case" %in% names(cases)) as.character(cases$case) else
    paste("Case", seq_len(nrow(cases)))
  obs <- setdiff(names(cases), "case")
  unknown <- setdiff(obs, names(net$kind))
  if (length(unknown)) stop(fn, "(): column ", .pex_q(unknown[1L]), " is not a node.",
                            call. = FALSE)
  ev_list <- lapply(seq_len(nrow(cases)), function(k) {
    e <- lapply(obs, \(x) trimws(as.character(cases[[x]][k])))
    names(e) <- obs
    e[vapply(e, \(v) !is.na(v) && nzchar(v), logical(1))]
  })
  always <- Reduce(intersect, lapply(ev_list, names))
  nodes <- nodes %||% setdiff(names(net$kind)[net$kind == "chance"], always)
  first <- NULL
  p_e <- numeric(length(ev_list))
  for (k in seq_along(ev_list)) {
    q <- tryCatch(pex_network_query(net, ev_list[[k]], nodes), error = function(e) {
      stop(fn, "(): case ", .pex_q(labels[k]), ": ",
           sub("^pex_network_query\\(\\): ", "", conditionMessage(e)), call. = FALSE)
    })
    if (is.null(first)) first <- q[c("node", "state", "prior")]
    first[[labels[k]]] <- q$posterior
    p_e[k] <- attr(q, "p_evidence")
  }
  attr(first, "p_evidence") <- stats::setNames(p_e, labels)
  first
}

# Influence diagrams ------------------------------------------------------------------

#' Solve an influence diagram
#'
#' Finds the policy that maximises the expected net monetary benefit
#' (willingness to pay x effects - costs) of an influence diagram: for each
#' decision, the option to choose given what is known when it is made (the
#' chance nodes observed before it, those its options revealed and the earlier
#' decisions). The diagram is solved through its equivalent decision tree,
#' which branches on the decisions and the observed nodes only, the other
#' nodes being summed out exactly; options that `restrictions` forbid are not
#' offered, and a node that a decision's option reveals is observed only after
#' that option (asymmetric problems).
#'
#' The decisions are made in the order of `order`, by default the order of the
#' network's links; decisions that no link orders are unordered, and every
#' order of them is tried (at most 6 decisions), the best kept. The options of
#' the first decision are the strategies: each with the later decisions made
#' as the policy makes them, with their expected costs, effects and
#' incremental cost-effectiveness ratios ([pex_icer()]).
#'
#' @param net A network from [pex_network()] with decisions and value nodes.
#' @param wtp The willingness to pay per unit of effect.
#' @param order Optional: the decisions in the order they are made.
#' @param evidence Optional: states of chance nodes known before any
#'   decision, as for [pex_network_query()].
#'
#' @return A list of class `pex_network_solution`: `value` (the expected cost,
#'   effect and net benefit of the best policy), `policy` (for each decision
#'   and what is known: the option chosen and the net benefit of each
#'   option), `strategies` (the options of the first decision, with
#'   [pex_icer()]'s columns), `order`, `tree` (the paths of the equivalent
#'   tree under the policy, with their probabilities, costs and effects) and
#'   `wtp`.
#' @seealso [pex_network()], [pex_network_psa()]
#' @examples
#' id <- pex_network_example("test_treat")
#' pex_network_solve(id, wtp = 20000)
#' @export
pex_network_solve <- function(net, wtp = 20000, order = NULL, evidence = NULL) {
  fn <- "pex_network_solve"
  if (!inherits(net, "pex_network")) stop(fn, "(): 'net' must be a network from ",
                                          "pex_network().", call. = FALSE)
  if (!(is.numeric(wtp) && length(wtp) == 1L && is.finite(wtp) && wtp >= 0)) {
    stop(fn, "(): 'wtp' must be a number of 0 or more.", call. = FALSE)
  }
  if (!any(net$kind %in% c("cost", "effect"))) {
    stop(fn, "(): the network has no cost or effect nodes to value its decisions.",
         call. = FALSE)
  }
  ev <- .pex_net_evidence(net, evidence, fn)
  if (length(ev$soft)) stop(fn, "(): evidence here is states, not likelihoods.",
                            call. = FALSE)
  orders <- .pex_net_orders(net, order, fn)
  best <- NULL
  for (o in orders) {
    s <- .pex_net_solve_order(net, o, wtp, ev$hard, fn)
    if (is.null(best) || s$value$nmb > best$value$nmb + 1e-9 * max(1, abs(best$value$nmb))) {
      best <- s
    }
  }
  best$wtp <- wtp
  structure(best, class = "pex_network_solution")
}

# The orders in which the decisions can be made: `order` as given, the one
# order the links give, or every order the links allow.
.pex_net_orders <- function(net, order, fn) {
  dec <- names(net$kind)[net$kind == "decision"]
  if (!is.null(order)) {
    if (!setequal(order, dec) || anyDuplicated(order)) {
      stop(fn, "(): 'order' must name each decision once: ", paste(.pex_q(dec), collapse = ", "),
           ".", call. = FALSE)
    }
    return(list(order))
  }
  if (length(dec) <= 1L) return(list(dec))
  if (length(dec) > 6L) {
    stop(fn, "(): give the order of the decisions ('order'): more than six cannot all be ",
         "tried.", call. = FALSE)
  }
  anc <- lapply(stats::setNames(nm = dec), \(d) setdiff(.pex_net_ancestors(net, d), d))
  perms <- function(v) {
    if (length(v) <= 1L) return(list(v))
    unlist(lapply(seq_along(v), \(i) lapply(perms(v[-i]), \(p) c(v[i], p))), recursive = FALSE)
  }
  ok <- Filter(function(p) {
    all(vapply(seq_along(p), \(i) !any(anc[[p[i]]] %in% p[-seq_len(i)]), logical(1)))
  }, perms(dec))
  ok
}

# The equivalent decision tree of one order of the decisions, rolled back.
.pex_net_solve_order <- function(net, order, wtp, known, fn) {
  k <- length(order)
  values <- names(net$value)
  observes <- .pex_net_observes(net, order)
  leaves <- 0L
  revealed <- function(history, j) {
    # Nodes revealed by the options of the decisions before decision j.
    out <- character(0)
    for (x in names(net$reveals)) {
      cond <- net$reveals[[x]]
      d <- names(cond)
      pos <- match(d, order)
      if (!is.na(pos) && pos < j && identical(unname(history[d]), unname(cond[[d]]))) {
        out <- c(out, x)
      }
    }
    out
  }
  info_text <- function(history, j) {
    known_vars <- names(history)
    keep <- known_vars[known_vars %in% c(unlist(observes[seq_len(j)]), order[seq_len(j - 1L)],
                                         names(known), revealed(history, j))]
    .pex_net_text(history[keep])
  }
  allowed <- function(d, history) {
    opts <- net$states[[d]]
    for (r in net$restrict) {
      if (r$decision != d) next
      cond <- r$when
      if (!all(names(cond) %in% names(history))) {
        unknown <- setdiff(names(cond), names(history))
        stop(fn, "(): a restriction of ", .pex_q(d), " depends on ", .pex_q(unknown[1L]),
             ", which is not known when it is made.", call. = FALSE)
      }
      if (all(history[names(cond)] == cond)) opts <- setdiff(opts, r$option)
    }
    opts
  }
  leaf <- function(history) {
    leaves <<- leaves + 1L
    if (leaves > 200000L) {
      stop(fn, "(): the equivalent tree has more than 200,000 paths: observe fewer nodes ",
           "before the decisions.", call. = FALSE)
    }
    out <- c(cost = 0, effect = 0)
    for (v in values) {
      pa <- net$parents[[v]]
      tab <- net$value[[v]]
      un <- setdiff(pa, names(history))
      if (length(pa) == 0L) {
        val <- tab
      } else {
        assigned <- intersect(pa, names(history))
        sub <- tab
        for (a in assigned) sub <- .pex_fac_reduce(sub, a, history[[a]])
        if (length(un) == 0L) {
          val <- as.vector(sub)
        } else {
          jt <- .pex_net_joint(net, un, history)
          p <- jt$table / jt$p
          sub <- aperm(array(sub, lengths(net$states[setdiff(pa, assigned)]),
                             dimnames = net$states[setdiff(pa, assigned)]),
                       match(un, setdiff(pa, assigned)))
          val <- sum(as.vector(p) * as.vector(sub))
        }
      }
      out[[net$kind[[v]]]] <- out[[net$kind[[v]]]] + val
    }
    out
  }
  roll <- function(history, j, forced = NULL) {
    if (j > k) {
      v <- leaf(history)
      return(list(cost = v[["cost"]], effect = v[["effect"]], policy = NULL,
                  paths = data.frame(path = .pex_net_text(history), probability = 1,
                                     cost = v[["cost"]], effect = v[["effect"]],
                                     stringsAsFactors = FALSE)))
    }
    d <- order[j]
    due <- setdiff(union(observes[[j]], revealed(history, j)), names(history))
    if (length(due)) {
      jt <- .pex_net_joint(net, due, history)
      if (!(jt$p > 0)) stop(fn, "(): the evidence is impossible in this network.",
                            call. = FALSE)
      p <- as.vector(jt$table) / jt$p
      grid <- expand.grid(net$states[due], stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
      cost <- effect <- 0
      policy <- list()
      paths <- list()
      for (r in which(p > 1e-15)) {
        cfg <- stats::setNames(unlist(grid[r, , drop = TRUE]), due)
        sub <- roll(c(history, cfg), j, forced)
        cost <- cost + p[r] * sub$cost
        effect <- effect + p[r] * sub$effect
        policy[[length(policy) + 1L]] <- sub$policy
        sub$paths$probability <- sub$paths$probability * p[r]
        paths[[length(paths) + 1L]] <- sub$paths
      }
      return(list(cost = cost, effect = effect, policy = do.call(rbind, policy),
                  paths = do.call(rbind, paths)))
    }
    opts <- if (!is.null(forced) && j == 1L) forced else allowed(d, history)
    if (length(opts) == 0L) {
      stop(fn, "(): every option of ", .pex_q(d), " is forbidden when ",
           info_text(history, j), ".", call. = FALSE)
    }
    subs <- lapply(opts, \(o) roll(c(history, stats::setNames(o, d)), j + 1L))
    nmb <- vapply(subs, \(s) wtp * s$effect - s$cost, numeric(1))
    b <- which.max(nmb)
    row <- data.frame(decision = d, known = info_text(history, j), choose = opts[b],
                      stringsAsFactors = FALSE)
    for (o in net$states[[d]]) {
      row[[paste0("nmb_", o)]] <- if (o %in% opts) nmb[match(o, opts)] else NA_real_
    }
    list(cost = subs[[b]]$cost, effect = subs[[b]]$effect,
         policy = .pex_net_rbind(list(row, subs[[b]]$policy)), paths = subs[[b]]$paths)
  }
  root <- roll(known, 1L)
  value <- list(cost = root$cost, effect = root$effect, nmb = wtp * root$effect - root$cost)
  strategies <- NULL
  policies <- list()
  if (k >= 1L) {
    first <- order[1L]
    opts <- net$states[[first]]
    res <- lapply(opts, function(o) {
      tryCatch(roll(known, 1L, forced = o), error = function(e) NULL)
    })
    keep <- !vapply(res, is.null, logical(1))
    strategies <- pex_icer(vapply(res[keep], `[[`, 0, "cost"),
                           vapply(res[keep], `[[`, 0, "effect"), opts[keep])
    strategies$nmb <- wtp * strategies$effect - strategies$cost
    policies <- stats::setNames(lapply(res[keep], `[[`, "policy"), opts[keep])
  }
  paths <- root$paths
  rownames(paths) <- NULL
  list(value = value, policy = root$policy, strategies = strategies, order = order,
       tree = utils::head(paths, 5000L), policies = policies, known = known)
}

# The chance nodes each decision observes: its chance parents, but for those
# that a decision's option reveals, which are observed only after it.
.pex_net_observes <- function(net, order) {
  lapply(order, function(d) {
    p <- net$parents[[d]]
    p[net$kind[p] == "chance" & !p %in% names(net$reveals)]
  })
}

# Data frames bound by rows with the columns of all, missing ones NA.
.pex_net_rbind <- function(frames) {
  frames <- Filter(Negate(is.null), frames)
  if (length(frames) == 0L) return(NULL)
  cols <- unique(unlist(lapply(frames, names)))
  do.call(rbind, lapply(frames, function(f) {
    for (cl in setdiff(cols, names(f))) f[[cl]] <- NA
    f[cols]
  }))
}

#' @export
print.pex_network_solution <- function(x, ...) {
  cat("Influence diagram solved at a willingness to pay of ", format(x$wtp, big.mark = ","),
      " per unit of effect\n", sep = "")
  if (length(x$order) > 1L) cat("Decisions in order: ", paste(x$order, collapse = ", "), "\n",
                                sep = "")
  cat("Best policy: cost ", format(x$value$cost, digits = 6), ", effect ",
      format(x$value$effect, digits = 6), ", net benefit ", format(x$value$nmb, digits = 6),
      "\n\n", sep = "")
  if (!is.null(x$policy)) {
    print(x$policy[c("decision", "known", "choose")], row.names = FALSE)
  }
  if (!is.null(x$strategies)) {
    cat("\nThe options of ", x$order[1L], " as strategies:\n", sep = "")
    print(x$strategies, row.names = FALSE)
  }
  invisible(x)
}

#' PSA of an influence diagram
#'
#' Draws the network's uncertain probabilities and values and computes each
#' strategy's expected cost and effect in every sample: the strategies are the
#' options of the first decision, each with the later decisions made as the
#' policy of [pex_network_solve()] makes them at `wtp`, so a strategy is the
#' same in every sample. The probabilities of a chance node with `n`
#' observations are drawn from Dirichlet distributions (beta for noisy-or),
#' each table's column of probabilities p from Dirichlet(n p); values with a
#' standard error are drawn from gamma distributions (costs) or normal ones
#' (effects). The result is that of [pex_psa()], for CEACs and the value of
#' information.
#'
#' @inheritParams pex_network_solve
#' @param n_samples The number of samples.
#' @param seed The seed of the random numbers (the session's are left as they
#'   were).
#'
#' @return The PSA, as [pex_psa()] returns it.
#' @seealso [pex_network_solve()], [pex_psa()]
#' @examples
#' \donttest{
#' psa <- pex_network_psa(pex_network_example("test_treat"), n_samples = 200)
#' }
#' @export
pex_network_psa <- function(net, n_samples = 1000, wtp = 20000, order = NULL, seed = 1) {
  fn <- "pex_network_psa"
  if (!(is.numeric(n_samples) && length(n_samples) == 1L && n_samples >= 2 &&
        n_samples == round(n_samples) && n_samples <= 1e6)) {
    stop(fn, "(): 'n_samples' must be a whole number of at least 2.", call. = FALSE)
  }
  base <- pex_network_solve(net, wtp, order)
  if (is.null(base$strategies)) stop(fn, "(): the network has no decision to compare.",
                                     call. = FALSE)
  strat <- base$strategies$strategy
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv()) else
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
      rm(".Random.seed", envir = globalenv()), add = TRUE)
  set.seed(seed)
  cost <- effect <- matrix(NA_real_, n_samples, length(strat), dimnames = list(NULL, strat))
  for (s in seq_len(n_samples)) {
    drawn <- .pex_net_draw(net)
    for (j in seq_along(strat)) {
      v <- .pex_net_follow(drawn, base$order, base$policies[[strat[j]]], strat[j], base$known,
                           fn)
      cost[s, j] <- v[["cost"]]
      effect[s, j] <- v[["effect"]]
    }
  }
  pex_psa(cost, effect, strategies = strat, wtp = wtp)
}

# A network with its uncertain probabilities and values drawn.
.pex_net_draw <- function(net) {
  rdir <- function(p, n) {
    a <- n * p
    g <- numeric(length(a))
    pos <- a > 0
    g[pos] <- stats::rgamma(sum(pos), shape = a[pos])
    if (sum(g) > 0) g / sum(g) else p
  }
  for (x in names(net$cpt)) {
    n <- net$n[[x]]
    if (is.na(n) || n <= 0) next
    if (net$model[[x]] == "table") {
      cpt <- net$cpt[[x]]
      m <- matrix(cpt, nrow = dim(cpt)[1L])
      m[] <- apply(m, 2L, rdir, n = n)
      cpt[] <- m
      net$cpt[[x]] <- cpt
    } else {
      parts <- net$noisy[[x]]
      parts$leak <- rdir(parts$leak, n)
      for (p in names(parts$links)) {
        l <- parts$links[[p]]
        for (r in seq_len(nrow(l))[-1L]) l[r, ] <- rdir(l[r, ], n)
        parts$links[[p]] <- l
      }
      net$cpt[[x]] <- .pex_net_noisy_cpt(x, net, parts)
    }
  }
  for (v in names(net$value)) {
    se <- net$value_se[[v]]
    if (is.null(se)) next
    m <- net$value[[v]]
    draw <- as.vector(m)
    mv <- as.vector(m)
    sv <- as.vector(se)
    ok <- !is.na(sv) & sv > 0
    gam <- ok & net$kind[[v]] == "cost" & mv > 0
    nrm <- ok & !gam
    draw[gam] <- stats::rgamma(sum(gam), shape = (mv[gam] / sv[gam])^2,
                               rate = mv[gam] / sv[gam]^2)
    draw[nrm] <- stats::rnorm(sum(nrm), mv[nrm], sv[nrm])
    net$value[[v]][] <- draw
  }
  net
}

# A strategy's expected cost and effect when the first decision takes
# `option` and the later decisions follow `policy` (rows of known states and
# options chosen).
.pex_net_follow <- function(net, order, policy, option, known, fn) {
  k <- length(order)
  observes <- .pex_net_observes(net, order)
  rule <- if (is.null(policy)) character(0) else
    stats::setNames(policy$choose, paste(policy$decision, policy$known, sep = "\r"))
  revealed <- function(history, j) {
    out <- character(0)
    for (x in names(net$reveals)) {
      cond <- net$reveals[[x]]
      d <- names(cond)
      pos <- match(d, order)
      if (!is.na(pos) && pos < j && identical(unname(history[d]), unname(cond[[d]]))) {
        out <- c(out, x)
      }
    }
    out
  }
  walk <- function(history, j) {
    if (j > k) {
      out <- c(cost = 0, effect = 0)
      for (v in names(net$value)) {
        pa <- net$parents[[v]]
        tab <- net$value[[v]]
        if (length(pa) == 0L) {
          val <- tab
        } else {
          assigned <- intersect(pa, names(history))
          un <- setdiff(pa, assigned)
          sub <- tab
          for (a in assigned) sub <- .pex_fac_reduce(sub, a, history[[a]])
          if (length(un) == 0L) {
            val <- as.vector(sub)
          } else {
            jt <- .pex_net_joint(net, un, history)
            sub <- aperm(array(sub, lengths(net$states[un]), dimnames = net$states[un]),
                         seq_along(un))
            val <- sum(as.vector(jt$table) / jt$p * as.vector(sub))
          }
        }
        out[[net$kind[[v]]]] <- out[[net$kind[[v]]]] + val
      }
      return(out)
    }
    d <- order[j]
    due <- setdiff(union(observes[[j]], revealed(history, j)), names(history))
    if (length(due)) {
      jt <- .pex_net_joint(net, due, history)
      p <- as.vector(jt$table) / jt$p
      grid <- expand.grid(net$states[due], stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
      out <- c(cost = 0, effect = 0)
      for (r in which(p > 1e-15)) {
        cfg <- stats::setNames(unlist(grid[r, , drop = TRUE]), due)
        out <- out + p[r] * walk(c(history, cfg), j)
      }
      return(out)
    }
    choice <- if (j == 1L) option else {
      keep <- names(history)[names(history) %in% c(unlist(observes[seq_len(j)]),
                                                   order[seq_len(j - 1L)], names(known),
                                                   revealed(history, j))]
      rule[[paste(d, .pex_net_text(history[keep]), sep = "\r")]] %||% {
        stop(fn, "(): the policy has no option of ", .pex_q(d), " for ",
             .pex_net_text(history[keep]), ".", call. = FALSE)
      }
    }
    walk(c(history, stats::setNames(choice, d)), j + 1L)
  }
  walk(known, 1L)
}

# Learning a network from data ---------------------------------------------------------

#' Learn a Bayesian network from data
#'
#' Learns the probabilities of a Bayesian network, and its links unless they
#' are given, from a data set with a row per patient (or unit) and a column
#' per variable. Numbers with more than five values are cut into `bins` groups
#' of about equal size; rows with a missing value are left out. The links are
#' found by hill climbing from a network with none (or the `required` links):
#' at each step the one link added, removed or reversed that most improves the
#' score, BIC (the log-likelihood less half the log of the rows per
#' probability) or BDeu (the log marginal likelihood with `prior` imaginary
#' rows), until none improves it. Links in `forbidden` are never proposed,
#' those in `required` always kept, and no node has more than `max_parents`
#' parents. The probabilities are the data's proportions with `prior`
#' imaginary rows spread evenly (BDeu's), so that none is 0 for want of rows.
#'
#' @param data A data frame, or the path of a CSV file.
#' @param parents Optional: the links, as a named list of each node's parents
#'   (or a data frame of `node` and `parents`); then only the probabilities
#'   are learned.
#' @param forbidden,required Optional: links as a data frame of `from` and
#'   `to` (or a two-column matrix).
#' @param max_parents The most parents a node can have.
#' @param score `"bic"` or `"bdeu"`.
#' @param prior The imaginary rows of the probabilities and of BDeu (0: the
#'   data's proportions alone).
#' @param bins The groups numbers are cut into.
#'
#' @return A network from [pex_network()], with the attribute `learning`: the
#'   score, the rows used and left out, and how numbers were cut.
#' @seealso [pex_network()], [pex_network_query()]
#' @examples
#' set.seed(1)
#' smoker <- sample(c("no", "yes"), 300, TRUE)
#' cancer <- ifelse(runif(300) < ifelse(smoker == "yes", 0.3, 0.05), "yes", "no")
#' net <- pex_network_learn(data.frame(smoker, cancer))
#' net
#' @export
pex_network_learn <- function(data, parents = NULL, forbidden = NULL, required = NULL,
                              max_parents = 3, score = c("bic", "bdeu"), prior = 1,
                              bins = 3) {
  fn <- "pex_network_learn"
  score <- match.arg(score)
  if (is.character(data) && length(data) == 1L) {
    if (!file.exists(data)) stop(fn, "(): the file ", .pex_q(data), " does not exist.",
                                 call. = FALSE)
    data <- utils::read.csv(data, check.names = FALSE, encoding = "UTF-8")
  }
  if (!is.data.frame(data) || ncol(data) < 1L || nrow(data) < 2L) {
    stop(fn, "(): 'data' must be a data frame with two or more rows.", call. = FALSE)
  }
  if (!(is.numeric(prior) && length(prior) == 1L && is.finite(prior) && prior >= 0)) {
    stop(fn, "(): 'prior' must be a number of 0 or more.", call. = FALSE)
  }
  if (!(is.numeric(bins) && length(bins) == 1L && bins >= 2 && bins == round(bins))) {
    stop(fn, "(): 'bins' must be a whole number of at least 2.", call. = FALSE)
  }
  if (!(is.numeric(max_parents) && length(max_parents) == 1L && max_parents >= 0 &&
        max_parents == round(max_parents))) {
    stop(fn, "(): 'max_parents' must be a whole number of 0 or more.", call. = FALSE)
  }
  vars <- trimws(names(data))
  if (any(!nzchar(vars) | grepl("[,=*]", vars)) || anyDuplicated(vars)) {
    stop(fn, "(): the columns need names that differ and hold no comma, = or *.",
         call. = FALSE)
  }
  names(data) <- vars
  complete <- stats::complete.cases(data) &
    !apply(data, 1L, \(r) any(trimws(as.character(r)) == ""))
  dropped <- sum(!complete)
  data <- data[complete, , drop = FALSE]
  if (nrow(data) < 2L) stop(fn, "(): fewer than two rows have every value.", call. = FALSE)
  cut_info <- list()
  levels_of <- list()
  x <- matrix(0L, nrow(data), length(vars), dimnames = list(NULL, vars))
  for (v in vars) {
    col <- data[[v]]
    if (is.numeric(col) && length(unique(col)) > 5L) {
      br <- unique(stats::quantile(col, seq(0, 1, length.out = bins + 1L), names = FALSE))
      if (length(br) < 3L) br <- unique(c(min(col), stats::median(col), max(col)))
      f <- cut(col, br, include.lowest = TRUE, dig.lab = 4)
      cut_info[[v]] <- br
      lv <- levels(droplevels(f))
      f <- factor(as.character(f), lv)
    } else if (is.factor(col)) {
      f <- droplevels(col)
      lv <- levels(f)
    } else {
      chr <- trimws(as.character(col))
      lv <- if (is.numeric(col)) as.character(sort(unique(col))) else sort(unique(chr))
      f <- factor(chr, lv)
    }
    lv <- gsub("[,=*]", ";", lv)
    if (length(lv) < 2L) stop(fn, "(): column ", .pex_q(v), " has one value only.",
                              call. = FALSE)
    levels_of[[v]] <- lv
    x[, v] <- as.integer(f)
  }
  r <- vapply(levels_of, length, 1L)
  arcs_of <- function(a, what) {
    if (is.null(a)) return(matrix(character(0), 0L, 2L))
    a <- as.matrix(as.data.frame(a, stringsAsFactors = FALSE))
    if (ncol(a) != 2L || any(!a %in% vars)) {
      stop(fn, "(): '", what, "' must be links between columns: from and to.", call. = FALSE)
    }
    a
  }
  forb <- arcs_of(forbidden, "forbidden")
  reqd <- arcs_of(required, "required")
  n <- nrow(x)
  cache <- new.env(parent = emptyenv())
  local_score <- function(i, pa) {
    key <- paste(c(i, sort(pa)), collapse = "\r")
    hit <- cache[[key]]
    if (!is.null(hit)) return(hit)
    q <- if (length(pa)) prod(r[pa]) else 1
    cfg <- if (length(pa)) {
      idx <- rep(0, n)
      mult <- 1
      for (p in pa) {
        idx <- idx + (x[, p] - 1L) * mult
        mult <- mult * r[[p]]
      }
      idx
    } else rep(0, n)
    counts <- matrix(tabulate((x[, i] - 1L) + r[[i]] * cfg + 1L, r[[i]] * q), r[[i]], q)
    nij <- colSums(counts)
    s <- if (score == "bic") {
      ll <- sum(ifelse(counts > 0, counts * log(counts / rep(nij, each = r[[i]])), 0))
      ll - 0.5 * log(n) * (r[[i]] - 1) * q
    } else {
      a_ij <- max(prior, 1e-10) / q
      a_ijk <- a_ij / r[[i]]
      sum(lgamma(a_ij) - lgamma(a_ij + nij)) + sum(lgamma(a_ijk + counts) - lgamma(a_ijk))
    }
    out <- list(score = s, counts = counts)
    assign(key, out, envir = cache)
    out
  }
  pa <- stats::setNames(rep(list(character(0)), length(vars)), vars)
  if (!is.null(parents)) {
    if (is.data.frame(parents)) {
      parents <- stats::setNames(lapply(as.character(parents$parents), .pex_net_split),
                                 as.character(parents$node))
    }
    for (v in names(parents)) {
      if (!v %in% vars || any(!parents[[v]] %in% vars)) {
        stop(fn, "(): 'parents' names columns that are not in the data.", call. = FALSE)
      }
      pa[[v]] <- parents[[v]]
    }
    if (is.null(.pex_net_topo(pa, vars))) stop(fn, "(): the links make a loop.",
                                               call. = FALSE)
  } else {
    for (k in seq_len(nrow(reqd))) pa[[reqd[k, 2L]]] <- union(pa[[reqd[k, 2L]]], reqd[k, 1L])
    if (is.null(.pex_net_topo(pa, vars))) stop(fn, "(): the required links make a loop.",
                                               call. = FALSE)
    is_forbidden <- function(a, b) any(forb[, 1L] == a & forb[, 2L] == b)
    is_required <- function(a, b) any(reqd[, 1L] == a & reqd[, 2L] == b)
    reaches <- function(from, to, parents_now) {
      # Whether `to` is a descendant of `from` (a path from -> ... -> to).
      seen <- character(0)
      todo <- from
      kids <- function(v) names(parents_now)[vapply(parents_now, \(p) v %in% p, logical(1))]
      while (length(todo)) {
        v <- todo[1L]
        todo <- todo[-1L]
        if (v == to) return(TRUE)
        if (v %in% seen) next
        seen <- c(seen, v)
        todo <- c(todo, kids(v))
      }
      FALSE
    }
    for (step in seq_len(10000L)) {
      best <- NULL
      gain_best <- 1e-9
      for (b in vars) {
        base_b <- local_score(b, pa[[b]])$score
        for (a in setdiff(vars, b)) {
          if (a %in% pa[[b]]) {
            if (is_required(a, b)) next
            # Remove a -> b.
            g <- local_score(b, setdiff(pa[[b]], a))$score - base_b
            if (g > gain_best) {
              gain_best <- g
              best <- list(type = "remove", a = a, b = b)
            }
            # Reverse it: b -> a.
            if (!is_forbidden(b, a) && length(pa[[a]]) < max_parents) {
              trial <- pa
              trial[[b]] <- setdiff(trial[[b]], a)
              if (!reaches(a, b, trial)) {
                g <- g + local_score(a, c(pa[[a]], b))$score - local_score(a, pa[[a]])$score
                if (g > gain_best) {
                  gain_best <- g
                  best <- list(type = "reverse", a = a, b = b)
                }
              }
            }
          } else if (!is_forbidden(a, b) && length(pa[[b]]) < max_parents &&
                     !reaches(b, a, pa)) {
            g <- local_score(b, c(pa[[b]], a))$score - base_b
            if (g > gain_best) {
              gain_best <- g
              best <- list(type = "add", a = a, b = b)
            }
          }
        }
      }
      if (is.null(best)) break
      if (best$type == "add") pa[[best$b]] <- c(pa[[best$b]], best$a)
      if (best$type %in% c("remove", "reverse")) pa[[best$b]] <- setdiff(pa[[best$b]], best$a)
      if (best$type == "reverse") pa[[best$a]] <- c(pa[[best$a]], best$b)
    }
  }
  total <- sum(vapply(vars, \(v) local_score(v, pa[[v]])$score, numeric(1)))
  rows <- list()
  for (v in vars) {
    counts <- local_score(v, pa[[v]])$counts
    q <- ncol(counts)
    a <- if (prior > 0) prior / (q * r[[v]]) else 0
    nij <- colSums(counts)
    p <- (counts + a) / rep(nij + r[[v]] * a, each = r[[v]])
    p[, nij + r[[v]] * a == 0] <- 1 / r[[v]]
    grid <- if (length(pa[[v]])) {
      expand.grid(levels_of[pa[[v]]], stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
    } else NULL
    cfg_text <- if (is.null(grid)) "" else
      apply(grid, 1L, \(g) paste(names(grid), g, sep = " = ", collapse = ", "))
    rows[[v]] <- data.frame(node = v, parents = rep(cfg_text, each = r[[v]]),
                            state = rep(levels_of[[v]], q), probability = as.vector(p),
                            stringsAsFactors = FALSE)
  }
  nodes <- data.frame(name = vars, kind = "chance",
                      states = vapply(levels_of, paste, "", collapse = ", "),
                      parents = vapply(vars, \(v) paste(pa[[v]], collapse = ", "), ""),
                      stringsAsFactors = FALSE)
  net <- pex_network(nodes, do.call(rbind, rows))
  attr(net, "learning") <- list(score = score, value = total, rows = n, dropped = dropped,
                                cut = cut_info, links = do.call(rbind, lapply(vars, \(v) {
                                  if (length(pa[[v]])) data.frame(from = pa[[v]], to = v)
                                })))
  net
}

# Examples -----------------------------------------------------------------------------

#' Example networks
#'
#' `"diagnosis"`: a Bayesian network of smoking, a disease whose chance rises
#' with smoking and age (noisy-or), and a test of it. `"test_treat"`: an
#' influence diagram of whether to test for the disease and whether to treat,
#' the test's result seen only if the test is done, with costs and QALYs.
#'
#' @param name The example's name.
#' @return A network from [pex_network()].
#' @examples
#' pex_network_example("test_treat")
#' @export
pex_network_example <- function(name = c("diagnosis", "test_treat")) {
  name <- match.arg(name)
  if (name == "diagnosis") {
    return(pex_network(
      nodes = data.frame(
        name = c("Smoker", "Old", "Disease", "Test"),
        states = c("no, yes", "no, yes", "absent, present", "negative, positive"),
        parents = c("", "", "Smoker, Old", "Disease"),
        model = c("table", "table", "noisy_or", "table")),
      probabilities = data.frame(
        node = c("Smoker", "Smoker", "Old", "Old", "Disease", "Disease", "Disease",
                 "Test", "Test", "Test", "Test"),
        parents = c("", "", "", "", "", "Smoker = yes", "Old = yes", "Disease = absent",
                    "Disease = absent", "Disease = present", "Disease = present"),
        state = c("no", "yes", "no", "yes", "present", "present", "present", "negative",
                  "positive", "negative", "positive"),
        probability = c(0.75, 0.25, 0.6, 0.4, 0.02, 0.15, 0.08, 0.95, 0.05, 0.1, 0.9))))
  }
  pex_network(
    nodes = data.frame(
      name = c("Disease", "Test", "Result", "Treat", "Cost", "QALYs"),
      kind = c("chance", "decision", "chance", "decision", "cost", "effect"),
      states = c("absent, present", "no test, test", "negative, positive",
                 "no treatment, treatment", "", ""),
      parents = c("", "", "Disease, Test", "Result, Test", "Test, Treat",
                  "Disease, Treat"),
      reveals = c("", "", "Test = test", "", "", ""),
      n = c(200, NA, 100, NA, NA, NA)),
    probabilities = data.frame(
      node = c("Disease", "Disease", rep("Result", 6L)),
      parents = c("", "", "Disease = absent, Test = test", "Disease = absent, Test = test",
                  "Disease = present, Test = test", "Disease = present, Test = test",
                  "Test = no test", "Test = no test"),
      state = c("absent", "present", "negative", "positive", "negative", "positive",
                "negative", "positive"),
      probability = c(0.9, 0.1, 0.92, 0.08, 0.15, 0.85, 1, 0)),
    values = data.frame(
      node = c("Cost", "Cost", "Cost", "Cost", "QALYs", "QALYs", "QALYs", "QALYs"),
      parents = c("Test = no test, Treat = no treatment", "Test = no test, Treat = treatment",
                  "Test = test, Treat = no treatment", "Test = test, Treat = treatment",
                  "Disease = absent, Treat = no treatment",
                  "Disease = absent, Treat = treatment",
                  "Disease = present, Treat = no treatment",
                  "Disease = present, Treat = treatment"),
      value = c(0, 5000, 300, 5300, 10, 9.9, 6, 8.5),
      se = c(NA, 500, 30, 500, 0.5, 0.5, 0.6, 0.6)))
}
