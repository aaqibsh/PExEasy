# Priority setting across programmes: league tables and expansion paths under
# a budget (D315), and multi-criteria decision analysis (D316).

#' League table and expansion path of programmes
#'
#' Ranks programmes by the order in which they would be bought as the budget
#' grows, in the manner of WHO-CHOICE's generalized cost-effectiveness
#' analysis (Hutubessy, Chisholm and Tan-Torres Edejer, 2003) (D315). Each
#' step buys the programme, or the upgrade within a group of alternatives,
#' with the lowest incremental cost per unit of health gained; programmes of
#' different groups add up. A programme that is never bought is dominated, or
#' extendedly dominated within its group. With a budget, the steps that fit
#' within it are marked.
#'
#' @param data A data frame with a row per programme.
#' @param intervention,cost,effect The names of the columns of the programme,
#'   its total cost and its health gain (QALYs gained or DALYs averted, more
#'   being better), each against doing nothing.
#' @param group The name of the column of groups of alternatives (such as one
#'   programme at several levels of coverage), of which at most one is chosen;
#'   `NULL` makes every programme its own group.
#' @param budget The budget, or `NULL`.
#' @return A data frame with a row per step of the expansion path: `step`,
#'   `intervention`, `group`, `replaces` (the alternative of its group that
#'   it replaces, or `""`), the incremental `cost` and `effect`, the `icer`,
#'   `cumulative_cost`, `cumulative_effect` and, with a budget,
#'   `within_budget`. The attribute `left_out` names the programmes never
#'   bought, and `chosen` those bought within the budget.
#' @references Hutubessy R, Chisholm D, Tan-Torres Edejer T. Generalized
#'   cost-effectiveness analysis for national-level priority-setting in the
#'   health sector. Cost Eff Resour Alloc. 2003;1(1):8.
#'   \doi{10.1186/1478-7547-1-8}
#' @export
#' @examples
#' d <- data.frame(intervention = c("A", "B", "C low", "C high"),
#'                 cost = c(100, 300, 200, 500), effect = c(10, 15, 10, 20),
#'                 group = c("A", "B", "C", "C"))
#' pex_league_table(d, group = "group", budget = 650)
pex_league_table <- function(data, intervention = "intervention", cost = "cost",
                             effect = "effect", group = NULL, budget = NULL) {
  fn <- "pex_league_table"
  if (!is.data.frame(data) || nrow(data) == 0L) {
    stop(fn, "(): 'data' must be a data frame with a row per programme.", call. = FALSE)
  }
  missing <- setdiff(c(intervention, cost, effect, group), names(data))
  if (length(missing) > 0L) {
    stop(fn, "(): 'data' has no column ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  name <- as.character(data[[intervention]])
  co <- data[[cost]]
  ef <- data[[effect]]
  if (!is.numeric(co) || !is.numeric(ef) || any(!is.finite(c(co, ef)))) {
    stop(fn, "(): the costs and effects must be numbers, none missing.", call. = FALSE)
  }
  if (anyNA(name) || any(!nzchar(name)) || anyDuplicated(name)) {
    stop(fn, "(): each programme needs a name of its own.", call. = FALSE)
  }
  if (!is.null(budget) && (!is.numeric(budget) || length(budget) != 1L || !is.finite(budget))) {
    stop(fn, "(): 'budget' must be a number.", call. = FALSE)
  }
  grp <- if (is.null(group)) name else as.character(data[[group]])
  cur_c <- cur_e <- stats::setNames(numeric(length(unique(grp))), unique(grp))
  cur_name <- stats::setNames(rep("", length(cur_c)), names(cur_c))
  open <- rep(TRUE, length(name))
  steps <- list()
  repeat {
    best <- NA_integer_
    best_icer <- Inf
    for (i in which(open)) {
      de <- ef[i] - cur_e[[grp[i]]]
      if (de <= 0) next
      r <- (co[i] - cur_c[[grp[i]]]) / de
      # The lowest ratio; of equal ratios (within rounding), the larger gain.
      better <- is.na(best) || {
        tol <- 1e-12 * max(1, abs(r), abs(best_icer))
        r < best_icer - tol || (abs(r - best_icer) <= tol && ef[i] > ef[best])
      }
      if (better) {
        best <- i
        best_icer <- r
      }
    }
    if (is.na(best)) break
    g <- grp[best]
    steps[[length(steps) + 1L]] <- data.frame(
      intervention = name[best], group = g, replaces = cur_name[[g]],
      cost = co[best] - cur_c[[g]], effect = ef[best] - cur_e[[g]], icer = best_icer,
      stringsAsFactors = FALSE)
    cur_c[[g]] <- co[best]
    cur_e[[g]] <- ef[best]
    cur_name[[g]] <- name[best]
    open[grp == g & ef <= ef[best]] <- FALSE
  }
  out <- if (length(steps)) do.call(rbind, steps) else {
    data.frame(intervention = character(0), group = character(0), replaces = character(0),
               cost = numeric(0), effect = numeric(0), icer = numeric(0))
  }
  out <- cbind(step = seq_len(nrow(out)), out)
  out$cumulative_cost <- cumsum(out$cost)
  out$cumulative_effect <- cumsum(out$effect)
  chosen_steps <- seq_len(nrow(out))
  if (!is.null(budget)) {
    out$within_budget <- cumprod(out$cumulative_cost <= budget) == 1
    chosen_steps <- which(out$within_budget)
  }
  # The programmes bought: the last alternative of each group within the path.
  kept <- out[chosen_steps, , drop = FALSE]
  chosen <- kept$intervention[!kept$intervention %in% kept$replaces]
  structure(out, left_out = setdiff(name, out$intervention), chosen = chosen,
            budget = budget)
}

#' Multi-criteria decision analysis
#'
#' Scores options on several criteria and weighs them into one value, in the
#' simplest form of multi-criteria decision analysis: a linear value function
#' per criterion and a weighted sum (Thokala et al., 2016) (D316). Each
#' criterion's performance becomes a value from 0 (its worst) to 100 (its
#' best); the weights are scaled to add up to 1. For each criterion, the
#' range of its weight over which the best option stays best, the other
#' weights keeping their proportions, shows how much the choice rests on it.
#'
#' @param performance A data frame: the options' names in its first column and
#'   a numeric column per criterion.
#' @param weights The criteria's weights, named by criterion or in the order
#'   of the columns; scaled to add up to 1.
#' @param direction `"higher"` (more is better, the default) or `"lower"` for
#'   each criterion.
#' @param worst,best The performance that scores 0 and 100 on each criterion;
#'   by default the worst and best of the options.
#' @return A data frame with a row per option: its name, the value on each
#'   criterion (columns `value_<criterion>`), the weighted `total` and its
#'   `rank` (1 is best), with the attributes `weights` and `weight_ranges`
#'   (each criterion's weight and the range of it over which the best option
#'   stays best).
#' @references Thokala P, Devlin N, Marsh K, et al. Multiple criteria decision
#'   analysis for health care decision making - an introduction: report 1 of
#'   the ISPOR MCDA Emerging Good Practices Task Force. Value Health.
#'   2016;19(1):1-13. \doi{10.1016/j.jval.2015.12.003}
#' @export
#' @examples
#' p <- data.frame(option = c("X", "Y", "Z"), efficacy = c(0.8, 0.9, 0.7),
#'                 cost = c(10, 20, 8), safety = c(3, 4, 5))
#' pex_mcda(p, c(efficacy = 0.5, cost = 0.3, safety = 0.2),
#'          direction = c("higher", "lower", "higher"))
pex_mcda <- function(performance, weights, direction = NULL, worst = NULL, best = NULL) {
  fn <- "pex_mcda"
  if (!is.data.frame(performance) || ncol(performance) < 2L || nrow(performance) < 2L) {
    stop(fn, "(): 'performance' must be a data frame of two or more options, with their ",
         "names first and a column per criterion.", call. = FALSE)
  }
  crit <- names(performance)[-1L]
  x <- as.matrix(performance[, -1L, drop = FALSE])
  if (!is.numeric(x) || any(!is.finite(x))) {
    stop(fn, "(): the performance must be numbers, none missing.", call. = FALSE)
  }
  pick <- function(v, arg, default) {
    if (is.null(v)) return(rep(default, length(crit)))
    if (!is.null(names(v))) {
      if (!setequal(names(v), crit)) {
        stop(fn, "(): '", arg, "' must name each criterion: ",
             paste(.pex_q(crit), collapse = ", "), ".", call. = FALSE)
      }
      return(unname(v[crit]))
    }
    if (length(v) != length(crit)) {
      stop(fn, "(): '", arg, "' must have one value per criterion (", length(crit), ").",
           call. = FALSE)
    }
    v
  }
  w <- pick(weights, "weights", NA_real_)
  if (!is.numeric(w) || anyNA(w) || any(w < 0) || sum(w) <= 0) {
    stop(fn, "(): 'weights' must be numbers of 0 or more, not all 0.", call. = FALSE)
  }
  w <- w / sum(w)
  dir <- pick(direction, "direction", "higher")
  if (!all(dir %in% c("higher", "lower"))) {
    stop(fn, "(): 'direction' must be \"higher\" or \"lower\" for each criterion.",
         call. = FALSE)
  }
  lo <- apply(x, 2L, min)
  hi <- apply(x, 2L, max)
  wst <- pick(worst, "worst", NA_real_)
  bst <- pick(best, "best", NA_real_)
  wst <- ifelse(is.na(wst), ifelse(dir == "higher", lo, hi), wst)
  bst <- ifelse(is.na(bst), ifelse(dir == "higher", hi, lo), bst)
  span <- bst - wst
  v <- sweep(sweep(x, 2L, wst), 2L, ifelse(span == 0, 1, span), "/") * 100
  v[, span == 0] <- 0
  v <- pmin(pmax(v, 0), 100)
  total <- as.vector(v %*% w)
  out <- data.frame(option = as.character(performance[[1L]]), stringsAsFactors = FALSE)
  for (k in seq_along(crit)) out[[paste0("value_", crit[k])]] <- v[, k]
  out$total <- total
  out$rank <- rank(-total, ties.method = "min")
  leader <- which.max(total)
  grid <- seq(0, 1, by = 0.01)
  ranges <- do.call(rbind, lapply(seq_along(crit), function(k) {
    rest <- w[-k]
    leads <- vapply(grid, function(t) {
      wk <- numeric(length(w))
      wk[k] <- t
      wk[-k] <- if (sum(rest) > 0) (1 - t) * rest / sum(rest) else (1 - t) / length(rest)
      which.max(as.vector(v %*% wk)) == leader
    }, logical(1))
    near <- which.min(abs(grid - w[k]))
    run <- rle(leads)
    ends <- cumsum(run$lengths)
    starts <- ends - run$lengths + 1L
    j <- which(starts <= near & ends >= near)
    data.frame(criterion = crit[k], weight = w[k],
               lower = if (run$values[j]) grid[starts[j]] else NA_real_,
               upper = if (run$values[j]) grid[ends[j]] else NA_real_)
  }))
  structure(out, weights = stats::setNames(w, crit), weight_ranges = ranges)
}
