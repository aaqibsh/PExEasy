# Outcomes counted in their own units (D255) -------------------------------------

#' Outcomes counted in their own units
#'
#' Each strategy's total of each outcome that a model counts in its own units
#' (`natural_outcomes` of [pex_model()]), such as strokes or cases detected,
#' with the cost of each one avoided or gained: the incremental analysis of
#' [pex_icer()] with the outcome as the effect, its total for an outcome that
#' is better when there are more, and its total with the sign changed for one
#' that is better when there are fewer. From a probabilistic analysis, each
#' strategy's mean total with its 95% interval.
#'
#' A decision tree counts each outcome once at each node, weighted by the
#' share of the cohort that reaches it. A model with cycles counts an outcome
#' as it counts costs: in each state per cycle or per year (`unit`), on
#' entering a state and at the start, discounted at the effects' rate when
#' its `discount` is `TRUE`.
#'
#' @param x A `pex_results` object from [pex_run()] or a `pex_psa` object from
#'   [pex_run_psa()] of a Markov model, partitioned survival model or decision
#'   tree.
#' @param comparator Name of the strategy the differences are from; by default
#'   the model's comparator.
#'
#' @return A data frame with a row for each outcome and strategy: `outcome`,
#'   `strategy` and `better`, then
#'   * from a base case: `value` (the total as the outcome counts it),
#'     `value_undisc` (without discounting), `difference` (from the
#'     comparator), and from the incremental analysis `status`,
#'     `compared_to`, `inc_cost`, `inc_effect` (the number avoided, or
#'     gained, compared with the strategy before it on the frontier) and
#'     `icer` (the cost of each one avoided or gained);
#'   * from a probabilistic analysis: `mean`, `lower` and `upper` (the 2.5%
#'     and 97.5% quantiles over the samples) of the total, and
#'     `difference`, `difference_lower` and `difference_upper` of its
#'     difference from the comparator.
#' @seealso [pex_icer()], [pex_run()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("tegaderm_tree"))
#' pex_outcomes(res)
pex_outcomes <- function(x, comparator = NULL) {
  fn <- "pex_outcomes"
  if (!inherits(x, c("pex_results", "pex_psa"))) {
    stop(fn, "(): 'x' must be results from pex_run() or pex_run_psa().", call. = FALSE)
  }
  model <- x$model
  if (model$type == "des") {
    stop(fn, "(): a simulation counts its outcomes in its outcomes of kind \"other\"; ",
         "its results give them in `outcomes`.", call. = FALSE)
  }
  no <- model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L) {
    stop(fn, "(): the model counts no outcomes in their own units; add them to its ",
         "natural_outcomes.", call. = FALSE)
  }
  strategies <- model$strategies$name
  comp <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comp, strategies, fn, "comparator")
  k_comp <- match(comp, strategies)
  if (inherits(x, "pex_psa")) {
    oc <- x$natural_outcomes
    if (is.null(oc)) {
      stop(fn, "(): this PSA kept no outcomes counted in their own units; run it again.",
           call. = FALSE)
    }
    q <- function(m, p) apply(m, 2L, stats::quantile, probs = p, names = FALSE)
    rows <- lapply(seq_len(nrow(no)), function(o) {
      v <- matrix(oc[, o, ], nrow = dim(oc)[1L])
      d <- v - v[, k_comp]
      data.frame(outcome = no$name[o], strategy = strategies, better = no$better[o],
                 mean = colMeans(v), lower = q(v, 0.025), upper = q(v, 0.975),
                 difference = colMeans(d), difference_lower = q(d, 0.025),
                 difference_upper = q(d, 0.975), stringsAsFactors = FALSE)
    })
  } else {
    tab <- x$natural_outcomes
    cost <- x$summary$cost[match(strategies, x$summary$strategy)]
    rows <- lapply(seq_len(nrow(no)), function(o) {
      t_o <- tab[tab$outcome == no$name[o], , drop = FALSE]
      t_o <- t_o[match(strategies, t_o$strategy), , drop = FALSE]
      sign <- if (no$better[o] == "more") 1 else -1
      ic <- pex_icer(cost, sign * t_o$value, strategies)
      ic <- ic[match(strategies, ic$strategy), , drop = FALSE]
      data.frame(outcome = no$name[o], strategy = strategies, better = no$better[o],
                 value = t_o$value, value_undisc = t_o$value_undisc,
                 difference = t_o$value - t_o$value[k_comp], status = ic$status,
                 compared_to = ic$compared_to, inc_cost = ic$inc_cost,
                 inc_effect = ic$inc_effect, icer = ic$icer, stringsAsFactors = FALSE)
    })
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# The cost-consequence table of a base case (D255): each strategy's costs (by
# category when there are several), QALYs and life years and each outcome
# counted in its own units, formatted for the app and the report.
.pex_cost_consequence_table <- function(res) {
  s <- res$summary
  strategies <- s$strategy
  pick <- function(df, key, col, k) {
    rows <- df[df[[key]] == k, , drop = FALSE]
    rows[[col]][match(strategies, rows$strategy)]
  }
  cats <- res$model$cost_categories$name
  cols <- list(Strategy = strategies)
  if (length(cats) > 1L) {
    for (k in cats) {
      cols[[paste("Cost:", k)]] <- .pex_fmt_cost(pick(res$costs_by_category, "category", "cost", k))
    }
  }
  cols[["Total cost"]] <- .pex_fmt_cost(s$cost)
  cols[["QALYs"]] <- .pex_fmt_small(s$qaly)
  cols[["Life years"]] <- .pex_fmt_small(s$ly)
  for (k in res$model$natural_outcomes$name) {
    cols[[k]] <- .pex_fmt_small(pick(res$natural_outcomes, "outcome", "value", k))
  }
  data.frame(cols, check.names = FALSE, stringsAsFactors = FALSE)
}

# One outcome's totals and incremental analysis (pex_outcomes() of a base
# case), formatted for the app and the report.
.pex_outcome_table <- function(tab, outcome) {
  t_o <- tab[tab$outcome == outcome, , drop = FALSE]
  fewer <- t_o$better[1L] == "fewer"
  out <- data.frame(Strategy = t_o$strategy, Total = .pex_fmt_small(t_o$value),
                    Difference = .pex_fmt_small(t_o$difference), Status = t_o$status,
                    `Compared with` = ifelse(is.na(t_o$compared_to), "", t_o$compared_to),
                    `Inc. cost` = .pex_fmt_cost(t_o$inc_cost),
                    check.names = FALSE, stringsAsFactors = FALSE)
  out[[if (fewer) "Avoided" else "Gained"]] <- .pex_fmt_small(t_o$inc_effect)
  out[[if (fewer) "Cost per one avoided" else "Cost per one gained"]] <- .pex_fmt(t_o$icer, 0)
  out
}

# The caption of one outcome's table: its name, its description and how it
# is counted.
.pex_outcome_caption <- function(model, outcome, comparator) {
  no <- model$natural_outcomes
  k <- match(outcome, no$name)
  desc <- no$description[k]
  counted <- if (model$type == "decision_tree" || !no$discount[k]) "not discounted" else
    "discounted at the effects' rate"
  paste0(outcome, if (nzchar(desc)) paste0(" (", desc, ")"), ": ",
         if (no$better[k] == "fewer") "fewer are better" else "more are better", ", ",
         counted, "; differences from ", comparator)
}

# The report's section of the outcomes counted in their own units (D255):
# the cost-consequence table, then each outcome's incremental analysis.
.pex_report_outcomes <- function(res) {
  no <- res$model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L || is.null(res$natural_outcomes)) return(NULL)
  tab <- pex_outcomes(res)
  comp <- .pex_comparator(res$model)
  cc <- .pex_cost_consequence_table(res)
  c("<h3>Outcomes in their own units</h3>",
    .pex_html_table(cc, paste0("l", strrep("r", ncol(cc) - 1L)),
                    caption = "Costs and consequences"),
    unlist(lapply(no$name, function(k) {
      .pex_html_table(.pex_outcome_table(tab, k), "lrrllrrr",
                      caption = .pex_outcome_caption(res$model, k, comp))
    })))
}
