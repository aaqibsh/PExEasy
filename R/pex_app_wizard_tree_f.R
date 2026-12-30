# A decision tree built step by step (D202) -------------------------------------
#
# The builder's decision tree: step 2 types the branches as lines, a branch
# indented under the line above it following it; step 4 gives each
# strategy's chances at each point of the tree, the last branch of a point
# taking the rest; step 6 gives what each strategy and reaching each branch
# cost; step 7 gives the QALYs of the ends of the tree; step 8 runs it. Steps 3
# and 5 ask nothing: a tree has no time, and step 4 gives every strategy's
# chances.

# The branches typed in step 2 as a data frame of `name` and `parent` ("" for
# the branches at the start), in the order typed: a line indented more than
# the line above it follows that line, as do the lines below it indented as
# much. A tab counts as two spaces.
.pex_wizard_tree_nodes <- function(text) {
  if (!(is.character(text) && length(text) == 1L && !is.na(text))) text <- ""
  lines <- gsub("\t", "  ", sub("\r$", "", strsplit(text, "\n", fixed = TRUE)[[1L]]),
                fixed = TRUE)
  lines <- lines[nzchar(trimws(lines))]
  indent <- nchar(lines) - nchar(sub("^ +", "", lines))
  name <- trimws(lines)
  parent <- character(length(name))
  open <- integer(0)
  for (i in seq_along(name)) {
    open <- open[indent[open] < indent[i]]
    parent[i] <- if (length(open)) name[open[length(open)]] else ""
    open <- c(open, i)
  }
  data.frame(name = name, parent = parent, stringsAsFactors = FALSE)
}

# The ends of the tree: the branches that no other branch follows.
.pex_wizard_tree_leaves <- function(nodes) nodes$name[!nodes$name %in% nodes$parent]

# The branches with a box in step 4: every one but the last of each point.
.pex_wizard_tree_boxed <- function(nodes) nodes$name[duplicated(nodes$parent, fromLast = TRUE)]

# "at the start", or "who reach X" for the branches that follow X.
.pex_wizard_tree_where <- function(parent) {
  ifelse(parent == "", "at the start", paste("who reach", parent))
}

# Each strategy's share of the people who take each branch from its point
# (the chance of step 4 over 100, a blank box 0, the last branch the rest),
# then that of reaching it from the start: matrices of branches x
# strategies. The branches come in the order typed, so a branch's point is
# reached before it.
.pex_wizard_tree_reach <- function(a) {
  nodes <- a$nodes
  ch <- a$chances
  own <- vapply(a$strategies, function(s) {
    x <- ch$number[ch$strategy == s][match(nodes$name, ch$node[ch$strategy == s])] / 100
    x[is.na(x)] <- 0
    last <- !duplicated(nodes$parent, fromLast = TRUE)
    for (k in which(last)) x[k] <- 1 - sum(x[nodes$parent == nodes$parent[k] & !last])
    x
  }, numeric(nrow(nodes)))
  own <- matrix(own, nrow(nodes), length(a$strategies),
                dimnames = list(nodes$name, a$strategies))
  reach <- own
  for (k in seq_len(nrow(nodes))) {
    if (nodes$parent[k] != "") reach[k, ] <- own[k, ] * reach[nodes$parent[k], ]
  }
  list(own = own, reach = reach)
}

# The checks of each step of a tree, as .pex_wizard_checks: a message that
# says what to change, or NULL.
.pex_wizard_tree_checks <- list(
  function(a) .pex_wizard_checks[[1L]](a),
  function(a) {
    nodes <- a$nodes
    if (sum(nodes$parent == "") < 2L) {
      return(paste("Enter at least two branches, one per line: what can happen with each",
                   "strategy."))
    }
    problem <- .pex_wizard_names(nodes$name, "branch")
    if (!is.null(problem)) return(problem)
    once <- !duplicated(nodes$parent) & !duplicated(nodes$parent, fromLast = TRUE)
    single <- nodes$parent[once]
    if (length(single)) {
      return(paste0(single[1L], " has only one branch after it: give it at least two, or none ",
                    "(indent the lines that follow it by the same spaces)."))
    }
    NULL
  },
  function(a) NULL,
  function(a) {
    nodes <- a$nodes
    ch <- a$chances
    boxed <- .pex_wizard_tree_boxed(nodes)
    for (k in seq_len(nrow(ch))) {
      s <- ch$strategy[k]
      x <- ch$node[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(x %in% nodes$name)) return(paste0("There is no branch '", x, "' in step 2."))
      if (!(x %in% boxed)) {
        return(paste0(x, " is the last branch of its point, which takes the people the others ",
                      "do not: it has no number of its own."))
      }
      if (!(is.finite(ch$number[k]) && ch$number[k] >= 0 && ch$number[k] <= 100)) {
        return(paste0("With ", s, ", the number of people who take the branch ", x, " must be ",
                      "a number from 0 to 100."))
      }
    }
    twice <- .pex_wizard_repeat(ch$strategy, ch$node)
    if (!is.null(twice)) {
      return(paste0("With ", twice[1L], ", the number of people who take the branch ", twice[2L],
                    " is given more than once."))
    }
    for (s in a$strategies) {
      for (point in unique(nodes$parent)) {
        kids <- nodes$name[nodes$parent == point]
        total <- sum(ch$number[ch$strategy == s & ch$node %in% kids])
        if (total > 100 * (1 + .pex_wizard_tol)) {
          return(paste0("With ", s, ", ", .pex_wizard_num(signif(total, 6)), " of 100 people ",
                        .pex_wizard_tree_where(point), " take the branches before the last, ",
                        "more than everyone: lower the numbers."))
        }
      }
    }
    NULL
  },
  function(a) NULL,
  function(a) {
    c0 <- a$start_costs
    for (k in seq_along(c0)) {
      s <- names(c0)[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(is.finite(c0[[k]]) && c0[[k]] >= 0)) {
        return(paste0("What ", s, " costs per person must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(c0))
    if (!is.null(twice)) return(paste0("The cost of ", twice, " is given more than once."))
    bc <- a$branch_costs
    for (k in seq_along(bc)) {
      x <- names(bc)[k]
      if (!(x %in% a$nodes$name)) return(paste0("There is no branch '", x, "' in step 2."))
      if (!(is.finite(bc[[k]]) && bc[[k]] >= 0)) {
        return(paste0("What reaching ", x, " costs per person must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(bc))
    if (!is.null(twice)) {
      return(paste0("The cost of reaching ", twice, " is given more than once."))
    }
    if (!(is.character(a$currency) && length(a$currency) == 1L && !is.na(a$currency) &&
          nzchar(trimws(a$currency)))) {
      return("Enter the currency, for example GBP, EUR or USD.")
    }
    NULL
  },
  function(a) {
    lq <- a$leaf_qalys
    leaves <- .pex_wizard_tree_leaves(a$nodes)
    for (k in seq_along(lq)) {
      x <- names(lq)[k]
      if (!(x %in% leaves)) {
        return(paste0(x, " is not an end of the tree: only the ends have QALYs."))
      }
      if (!is.finite(lq[[k]])) return(paste0("The QALYs of ", x, " must be a number."))
    }
    twice <- .pex_wizard_repeat(names(lq))
    if (!is.null(twice)) return(paste0("The QALYs of ", twice, " are given more than once."))
    if (!(.pex_wizard_finite(a$wtp) && a$wtp >= 0)) {
      return("The threshold must be a number of 0 or more.")
    }
    if (!(.pex_wizard_finite(a$ranges) && a$ranges >= 0 && a$ranges < 1)) {
      return("How much higher or lower each number could be must be from 0% to below 100%.")
    }
    NULL
  })

# The decision tree of checked answers: a root, "Start" unless a branch has
# that name, with each strategy's cost; the branches of step 2 with each
# strategy's chances (the last branch of a point "C", the rest), the cost of
# reaching a branch for every strategy and the QALYs of the ends. Every
# number is a parameter whose description holds its question and answer;
# a chance of 0, a blank box, is one too, so that it can be changed later.
.pex_wizard_tree <- function(a) {
  strategies <- a$strategies
  nodes <- a$nodes
  n <- nrow(nodes)
  root <- .pex_wizard_unique(c(nodes$name, "Start"), .pex_max_name_chars)[n + 1L]
  parent <- ifelse(nodes$parent == "", root, nodes$parent)
  skey <- .pex_wizard_key(strategies, "strategy")
  nkey <- .pex_wizard_key(nodes$name, "branch")
  num <- .pex_wizard_num
  boxed <- which(nodes$name %in% .pex_wizard_tree_boxed(nodes))
  own <- .pex_wizard_tree_reach(a)$own
  pars <- function(id, name, value, description, kind, group = NA_character_) {
    data.frame(id = id, name = name, value = unname(value), description = description,
               kind = rep(kind, length(id)), group = rep_len(group, length(id)),
               stringsAsFactors = FALSE)
  }
  c0 <- a$start_costs
  paid <- strategies[strategies %in% names(c0)]
  grid <- expand.grid(k = boxed, s = seq_along(strategies))
  bc <- a$branch_costs
  costly <- nodes$name[nodes$name %in% names(bc)]
  lq <- a$leaf_qalys
  ends <- nodes$name[nodes$name %in% names(lq)]
  p <- rbind(
    pars(paste0("cs\r", paid, recycle0 = TRUE),
         paste0("cost_", skey[match(paid, strategies)], recycle0 = TRUE), c0[paid],
         paste0("What ", paid, " costs per person (step 6): ", num(c0[paid]), recycle0 = TRUE),
         "cost"),
    pars(paste0("tp\r", strategies[grid$s], "\r", nodes$name[grid$k], recycle0 = TRUE),
         paste0("p_", skey[grid$s], "_", nkey[grid$k], recycle0 = TRUE),
         own[cbind(grid$k, grid$s)],
         paste0("Of 100 people ", .pex_wizard_tree_where(nodes$parent[grid$k]), " with ",
                strategies[grid$s], ", how many take the branch ", nodes$name[grid$k],
                " (step 4): ", num(100 * own[cbind(grid$k, grid$s)]), recycle0 = TRUE),
         "p", paste(strategies[grid$s], nodes$parent[grid$k], sep = "\r", recycle0 = TRUE)),
    pars(paste0("cb\r", costly, recycle0 = TRUE),
         paste0("c_", nkey[match(costly, nodes$name)], recycle0 = TRUE), bc[costly],
         paste0("What reaching ", costly, " costs per person (step 6): ", num(bc[costly]),
                recycle0 = TRUE), "cost"),
    pars(paste0("tq\r", ends, recycle0 = TRUE),
         paste0("qaly_", nkey[match(ends, nodes$name)], recycle0 = TRUE), lq[ends],
         paste0("QALYs of a person who ends in ", ends, " (step 7): ", num(lq[ends]),
                recycle0 = TRUE), "qaly"))
  p$name <- .pex_wizard_unique(p$name, .pex_max_name_chars)
  p <- .pex_wizard_tree_ranges(p, a$ranges)
  name <- \(id) p$name[match(id, p$id)]
  pv <- expand.grid(k = seq_len(n), s = seq_along(strategies))
  last <- !duplicated(nodes$parent, fromLast = TRUE)
  values <- function(strategy, node, value, expression) {
    data.frame(strategy = strategy, node = node, value = rep(value, length(node)),
               expression = expression, stringsAsFactors = FALSE)
  }
  node_values <- rbind(
    values(paid, rep(root, length(paid)), "cost", name(paste0("cs\r", paid, recycle0 = TRUE))),
    values(strategies[pv$s], nodes$name[pv$k], "probability",
           ifelse(last[pv$k], "C",
                  name(paste0("tp\r", strategies[pv$s], "\r", nodes$name[pv$k])))),
    values(rep(NA_character_, length(costly)), costly, "cost",
           name(paste0("cb\r", costly, recycle0 = TRUE))),
    values(rep(NA_character_, length(ends)), ends, "qaly",
           name(paste0("tq\r", ends, recycle0 = TRUE))))
  title <- if (nzchar(trimws(a$name))) trimws(a$name) else "New model"
  pex_model(
    name = title,
    description = paste0(
      "Built step by step: a decision tree comparing ", .pex_wizard_and(strategies),
      ", the first being what is done today. Everyone starts at ", root, " with their ",
      "strategy and takes one branch at each point, by the strategy's chances (3. Tree and ",
      "6. Probabilities); the last branch of a point takes the rest. A tree has no time: ",
      "the costs and QALYs are per person, counted once, without discounting. ",
      .pex_wizard_ranges_note(a$ranges, tree = TRUE)),
    settings = pex_settings(wtp = a$wtp, currency = trimws(a$currency),
                            comparator = strategies[1L]),
    analysis_settings = pex_analysis_settings(wtp_max = .pex_curves_max(a$wtp)),
    strategies = data.frame(name = strategies, description = ""),
    cost_categories = data.frame(
      name = "cost",
      description = paste("Costs per person: what each strategy costs, and what reaching a",
                          "branch costs")),
    parameters = p[c("name", "description", "value", "dist", "min", "max", "dsa_low",
                     "dsa_high")],
    type = "decision_tree",
    nodes = data.frame(name = c(root, nodes$name),
                       description = c("Where everyone starts, with their strategy",
                                       rep("", n)),
                       parent = c("", parent)),
    node_values = node_values)
}

# Each parameter's range for the sensitivity analyses, as the other models'
# (D200): `share` of its value either way, costs and chances at least 0 and
# chances at most 1, as a beta-PERT distribution with its mode at the value
# and as DSA values. The branches of a point but its last, which takes the
# rest (`group`), keep a sum of at most 1 at their tops: where their tops add
# up to more, each comes down by the same share of its way up.
.pex_wizard_tree_ranges <- function(pars, share) {
  n <- nrow(pars)
  pars$dist <- rep("fixed", n)
  pars$min <- pars$max <- pars$dsa_low <- pars$dsa_high <- rep(NA_real_, n)
  if (!(share > 0) || n == 0L) return(pars)
  v <- pars$value
  lo <- v - share * abs(v)
  hi <- v + share * abs(v)
  chance <- pars$kind == "p"
  hi[chance] <- pmin(hi[chance], 1)
  for (g in unique(pars$group[chance])) {
    k <- which(chance & pars$group == g)
    up <- sum(hi[k] - v[k])
    if (sum(hi[k]) > 1 && up > 0) hi[k] <- v[k] + (hi[k] - v[k]) * max(0, 1 - sum(v[k])) / up
  }
  ranged <- hi > lo
  pars$dist[ranged] <- "pert"
  pars$min[ranged] <- pars$dsa_low[ranged] <- lo[ranged]
  pars$max[ranged] <- pars$dsa_high[ranged] <- hi[ranged]
  pars
}

# Step 8 of a tree: each strategy's cost and QALYs per person and the share of
# its people at each end, and the answers to check.
.pex_wizard_tree_review <- function(model, results, a) {
  strategies <- a$strategies
  nodes <- a$nodes
  leaves <- .pex_wizard_tree_leaves(nodes)
  r <- .pex_wizard_tree_reach(a)
  reach <- r$reach[leaves, , drop = FALSE]
  pct <- \(x) paste0(.pex_wizard_num(signif(100 * x, 3)), "%")
  currency <- model$settings$currency
  facts <- vapply(strategies, function(s) {
    row <- results$summary[results$summary$strategy == s, ]
    paste0(s, ": a cost of ", .pex_wizard_num(round(row$cost, 2)), " ", currency, " and ",
           .pex_wizard_num(signif(row$qaly, 4)), " QALYs per person; ",
           "ends: ", paste0(leaves, " ", pct(reach[, s]), collapse = ", "), ".")
  }, character(1), USE.NAMES = FALSE)
  first <- strategies[1L]
  c0 <- a$start_costs
  cost_of <- \(s) if (s %in% names(c0)) c0[[s]] else 0
  same <- vapply(strategies[-1L], function(s) {
    isTRUE(all.equal(r$own[, s], r$own[, first])) && cost_of(s) == cost_of(first)
  }, logical(1))
  never <- leaves[apply(reach, 1L, \(x) all(x <= 0))]
  prompts <- c(
    paste0(strategies[-1L][same], " has the same chances (4) and cost (6) as ", first,
           ": it changes nothing.", recycle0 = TRUE),
    paste0("Nobody reaches ", never, " with any strategy (4).", recycle0 = TRUE),
    if (!length(c0) && !length(a$branch_costs)) {
      "No cost is given (6): the strategies are compared by their QALYs alone."
    },
    if (!length(a$leaf_qalys)) "No QALYs are given (7): every strategy has 0 QALYs.")
  list(facts = facts, prompts = prompts,
       note = paste("A decision tree has no time: the costs and QALYs are per person, counted",
                    "once, without discounting."))
}

# Step 4 of a tree: of 100 people at each point, how many take each branch
# with each strategy; the last branch of a point takes the rest.
.pex_wizard_tree_chances_ui <- function(a, get) {
  nodes <- a$nodes
  strategies <- a$strategies
  shiny::tagList(lapply(unique(nodes$parent), function(point) {
    kids <- nodes$name[nodes$parent == point]
    last <- kids[length(kids)]
    where <- .pex_wizard_tree_where(point)
    .pex_wizard_table(
      paste0(if (point == "") "At the start" else paste("After", point), ": of 100 people ",
             where, " with each strategy, how many take each branch? A blank box is 0, and ",
             "the last branch, ", last, ", takes the rest."),
      kids, strategies,
      function(i, j) {
        if (kids[i] == last) return(shiny::span(class = "text-muted", "the rest"))
        id <- .pex_wizard_id("wz_tp", strategies[j], kids[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "With ", strategies[j], ", of 100 people ", where, ", how many take the branch ",
          kids[i], "?"))
      })
  }))
}

# Step 6 of a tree: what each strategy costs per person, and what reaching each
# branch costs, the same with every strategy.
.pex_wizard_tree_costs_ui <- function(a, get) {
  strategies <- a$strategies
  branches <- a$nodes$name
  shiny::tagList(
    .pex_wizard_table(
      paste("What each strategy costs per person, such as a drug, a test or an operation. A",
            "blank box is 0."),
      strategies, "Cost per person",
      function(i, j) {
        id <- .pex_wizard_id("wz_c0", strategies[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)),
                           paste0("What ", strategies[i], " costs per person"))
      }),
    .pex_wizard_table(
      paste("What reaching each branch costs per person, the same with every strategy, such",
            "as a stay in hospital or a second treatment. A blank box is 0."),
      branches, "Cost per person who reaches it",
      function(i, j) {
        id <- .pex_wizard_id("wz_tc", branches[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)),
                           paste0("What reaching ", branches[i], " costs per person"))
      }))
}

# Step 7 of a tree: the QALYs of a person at each end of the tree.
.pex_wizard_tree_qalys_ui <- function(a, get) {
  leaves <- .pex_wizard_tree_leaves(a$nodes)
  .pex_wizard_table(
    paste("The quality-adjusted life years (QALYs) of a person who ends in each branch, over",
          "the time the decision affects: the years times their quality of life, from 0 (as",
          "bad as dead) to 1 (full health), such as 0.9 for a year at 0.9 or 0.0027 for a day",
          "in full health. A blank box is 0."),
    leaves, "QALYs per person",
    function(i, j) {
      id <- .pex_wizard_id("wz_tq", leaves[i])
      .pex_wizard_number(id, .pex_wizard_value(get(id)),
                         paste0("QALYs of a person who ends in ", leaves[i]))
    })
}
