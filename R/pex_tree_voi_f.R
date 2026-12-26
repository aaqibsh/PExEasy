# PExEasy value of knowing a chance node's outcome (item 217) -------------------
#
# The expected value of perfect information about one chance node of a
# decision tree, as decision-analysis software finds it by moving the node
# before the decision: the tree is run once with each of the node's outcomes
# made certain, and the value is the mean over the outcomes of the best
# strategy's net benefit given the outcome, less the best strategy's net
# benefit without knowing it.

#' The value of knowing a chance node's outcome
#'
#' The expected value of perfect information about one chance node of a
#' decision tree (item 217): how much more net benefit per person a choice
#' made after learning the node's outcome would give, as if the node were
#' moved before the decision. The tree is run once with each outcome made
#' certain (its branch's probability 1, the others 0) in every strategy; with
#' \eqn{p_b} the base case's probability of outcome \eqn{b} and
#' \eqn{NB_s(b)} strategy \eqn{s}'s net monetary benefit given it, the value
#' is \eqn{\sum_b p_b \max_s NB_s(b) - \max_s \sum_b p_b NB_s(b)}{sum of p_b
#' max NB_s(b) less the max of sum p_b NB_s(b)}. The node's probabilities
#' must be the same in every strategy that reaches it, as the outcome is then
#' one fact to learn whatever the choice.
#'
#' @param model A decision tree (`type = "decision_tree"`).
#' @param node The name of a chance node with two or more branches.
#' @param wtp The willingness to pay per QALY; the model's by default.
#'
#' @return A `pex_tree_voi`: `outcomes`, a row per branch of the node with its
#'   `probability`, each strategy's net benefit given it and the best
#'   strategy then; `value`, the expected value of knowing the outcome per
#'   person; `best`, the best strategy without knowing it; and `wtp`.
#' @seealso [pex_tree_policies()], [pex_evppi()]
#' @export
#'
#' @examples
#' # Knowing whether a patient has the disease before choosing to treat
#' tree <- pex_model(
#'   type = "decision_tree", name = "Treat or not", strategies = c("Treat", "Wait"),
#'   settings = pex_settings(wtp = 1000),
#'   nodes = data.frame(name = c("Start", "Disease", "Healthy"),
#'                      parent = c("", "Start", "Start")),
#'   node_values = data.frame(
#'     strategy = rep(c("Treat", "Wait"), each = 6),
#'     node = rep(rep(c("Disease", "Healthy"), 3), 2),
#'     value = rep(rep(c("probability", "cost", "qaly"), each = 2), 2),
#'     expression = c("0.3", "C", "100", "100", "0.9", "0.95",
#'                    "0.3", "C", "0", "0", "0.5", "1")))
#' pex_tree_node_voi(tree, "Start")
pex_tree_node_voi <- function(model, node, wtp = NULL) {
  fn <- "pex_tree_node_voi"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (model$type != "decision_tree") refuse("'model' must be a decision tree.")
  nodes <- model$nodes
  if (!is.character(node) || length(node) != 1L || !node %in% nodes$name) {
    refuse("'node' must name a node of the tree.")
  }
  kind <- (nodes$kind %||% rep("", nrow(nodes)))[match(node, nodes$name)]
  if (nzchar(kind)) refuse(.pex_q(node), " is a ", kind, " node, not a chance node.")
  children <- nodes$name[nodes$parent == node]
  if (length(children) < 2L) refuse(.pex_q(node), " needs two or more branches.")
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    refuse("'wtp' must be one number of at least 0.")
  }
  .pex_stop_on_errors(.pex_check_structure(model))
  strategies <- model$strategies$name
  run <- function(m, keep = FALSE) {
    prep <- .pex_prepare(m)
    .pex_engine(prep, rbind(.pex_base_values(m)), run_labels = "base case", keep_cycles = keep)
  }
  # The base case's probability of each outcome in each strategy that reaches
  # the node, from the shares reaching the node and its branches.
  base <- run(model, keep = TRUE)
  prep <- .pex_prepare(model)
  at <- match(c(node, children), prep$nodes)
  probs <- t(vapply(strategies, function(s) {
    reach <- base$diag[[s]]$reach[at]
    if (!(reach[1L] > 0)) return(rep(NA_real_, length(children)))
    reach[-1L] / reach[1L]
  }, numeric(length(children))))
  probs <- matrix(probs, length(strategies), length(children))
  reached <- stats::complete.cases(probs)
  if (!any(reached)) refuse("no strategy reaches ", .pex_q(node), ".")
  spread <- apply(probs[reached, , drop = FALSE], 2L, function(v) diff(range(v)))
  if (any(spread > 1e-9)) {
    refuse("the probabilities of ", .pex_q(node), "'s branches differ between strategies, so ",
           "its outcome is not one fact to learn whatever the choice.")
  }
  p <- probs[which(reached)[1L], ]
  # Each outcome made certain in every strategy.
  nv <- model$node_values
  given <- nv$value == "probability" & nv$node %in% children
  nb <- t(vapply(children, function(b) {
    m <- model
    m$node_values$expression[given] <- ifelse(nv$node[given] == b, "1", "0")
    out <- run(m)
    wtp * out$qaly[1L, strategies] - out$cost[1L, strategies]
  }, numeric(length(strategies))))
  nb <- matrix(nb, length(children), length(strategies), dimnames = list(children, strategies))
  expected <- colSums(p * nb)
  best <- strategies[which.max(expected)]
  value <- sum(p * apply(nb, 1L, max)) - max(expected)
  outcomes <- data.frame(outcome = children, probability = p, nb, check.names = FALSE)
  outcomes$best <- strategies[max.col(nb, ties.method = "first")]
  row.names(outcomes) <- NULL
  structure(list(outcomes = outcomes, value = max(0, value), best = best, node = node,
                 wtp = wtp, currency = model$settings$currency),
            class = "pex_tree_voi")
}

#' @export
print.pex_tree_voi <- function(x, ...) {
  cat("Value of knowing the outcome of ", .pex_q(x$node), " before choosing, at ",
      format(x$wtp, big.mark = ",", scientific = FALSE), " per QALY: ",
      format(round(x$value, 2), big.mark = ","), " ", x$currency, " per person\n", sep = "")
  cat("Without knowing it, the best strategy is ", .pex_q(x$best), ".\n\n", sep = "")
  o <- x$outcomes
  num <- vapply(o, is.numeric, logical(1))
  o[num] <- lapply(o[num], \(v) round(v, 4))
  print(o, row.names = FALSE)
  invisible(x)
}
