# Priority setting across programmes: league tables and expansion paths under
# a budget (D315), and multi-criteria decision analysis (D316).

#' League table and expansion path of programmes
#'
#' Ranks programmes by the order in which they would be bought as the budget
#' grows, in the manner of WHO-CHOICE's generalised cost-effectiveness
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

#' Benefit-risk with uncertain weights (SMAA)
#'
#' Stochastic multicriteria acceptability analysis (item 234), beside
#' [pex_mcda()]: when the criteria's weights are not known, or known only in
#' part, it draws many sets of weights, uniformly among those allowed, and
#' scores the options with each by the same linear values and weighted sum,
#' so that each option's chance of each rank shows how much the choice rests
#' on the weights (Lahdelma and Salminen, 2001; Tervonen et al., 2011). The
#' weights may be anything (no preferences), ordered by importance, within
#' intervals, or both; the performance may be uncertain too, normal with the
#' standard deviations given.
#'
#' Each criterion's values run, as in [pex_mcda()], from 0 at the worst
#' option's performance to 100 at the best's (their means when the performance
#' is uncertain), a draw beyond them scoring below 0 or above 100; with
#' `worst` and `best` given, from those, values beyond them cut at 0 and 100.
#'
#' The results are each option's rank acceptability (the share of the draws
#' in which it takes each rank), its central weights (the mean of the weights
#' with which it ranks first) and its confidence factor (the share of the
#' draws of the performance in which it ranks first with its central weights;
#' 1 or 0 when the performance is certain).
#'
#' @inheritParams pex_mcda
#' @param weights `NULL` for any weights, a list of the lowest and highest
#'   weight of some criteria (such as `list(efficacy = c(0.3, 0.6))`; the
#'   weights add up to 1), or the weights themselves, named or in the order of
#'   the columns, when only the performance is uncertain.
#' @param weight_order The criteria from the most important to the least, all
#'   of them or the first ones only; `NULL` for no order.
#' @param performance_sd The standard deviations of the performance, a data
#'   frame or matrix of the criteria's columns with a row per option (in the
#'   order of `performance`); `NULL` when the performance is certain.
#' @param n The number of draws.
#' @param seed Random seed; `NULL` continues the session's random numbers.
#'   The session's random numbers are restored afterwards with a seed.
#'
#' @return A `pex_smaa`: `acceptability` (options by ranks, shares),
#'   `central_weights` (options by criteria; `NA` for an option never first),
#'   `confidence` (by option), `criteria`, `n` and `accepted` (the share of
#'   the weights drawn that were within the intervals).
#' @references Lahdelma R, Salminen P. SMAA-2: stochastic multicriteria
#'   acceptability analysis for group decision making. Oper Res.
#'   2001;49(3):444-454. \doi{10.1287/opre.49.3.444.11220}
#'
#'   Tervonen T, van Valkenhoef G, Buskens E, Hillege HL, Postmus D. A
#'   stochastic multicriteria model for evidence-based decision making in
#'   drug benefit-risk analysis. Stat Med. 2011;30(12):1419-1428.
#'   \doi{10.1002/sim.4194}
#' @seealso [pex_mcda()]
#' @export
#' @examples
#' p <- data.frame(option = c("X", "Y", "Z"), efficacy = c(0.8, 0.9, 0.7),
#'                 cost = c(10, 20, 8), safety = c(3, 4, 5))
#' s <- pex_smaa(p, direction = c("higher", "lower", "higher"),
#'               weight_order = c("efficacy", "safety"))
#' s
#' plot(s)
pex_smaa <- function(performance, weights = NULL, direction = NULL, worst = NULL, best = NULL,
                     weight_order = NULL, performance_sd = NULL, n = 10000, seed = 1) {
  fn <- "pex_smaa"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(performance) || ncol(performance) < 2L || nrow(performance) < 2L) {
    refuse("'performance' must be a data frame of two or more options, with their names ",
           "first and a column per criterion.")
  }
  crit <- names(performance)[-1L]
  k <- length(crit)
  x <- as.matrix(performance[, -1L, drop = FALSE])
  if (!is.numeric(x) || any(!is.finite(x))) refuse("the performance must be numbers, none missing.")
  options <- as.character(performance[[1L]])
  n <- .pex_check_n(n, "n", max = 1e6)
  .pex_check_seed(seed, fn)
  dir <- direction %||% rep("higher", k)
  if (!is.null(names(dir))) dir <- unname(dir[crit])
  if (length(dir) != k || anyNA(dir) || !all(dir %in% c("higher", "lower"))) {
    refuse("'direction' must be \"higher\" or \"lower\" for each criterion.")
  }
  sd <- NULL
  if (!is.null(performance_sd)) {
    sd <- as.matrix(performance_sd)
    if (!is.numeric(sd) || !identical(dim(sd), dim(x)) || any(!is.finite(sd)) || any(sd < 0)) {
      refuse("'performance_sd' must hold a standard deviation of 0 or more for each option and ",
             "criterion, as 'performance' does.")
    }
  }
  if (!is.null(weight_order)) {
    if (!is.character(weight_order) || anyDuplicated(weight_order) ||
        !all(weight_order %in% crit)) {
      refuse("'weight_order' must name criteria, each once.")
    }
  }
  exact <- is.numeric(weights)
  limits <- NULL
  if (exact) {
    w <- if (!is.null(names(weights))) unname(weights[crit]) else weights
    if (length(w) != k || anyNA(w) || any(w < 0) || sum(w) <= 0) {
      refuse("numeric 'weights' must be one of 0 or more per criterion, not all 0.")
    }
    if (is.null(sd)) refuse("with exact weights, give 'performance_sd': else nothing is uncertain.")
  } else if (!is.null(weights)) {
    ok <- is.list(weights) && !is.null(names(weights)) && all(names(weights) %in% crit) &&
      all(vapply(weights, \(r) is.numeric(r) && length(r) == 2L && all(is.finite(r)) &&
                   r[1L] >= 0 && r[2L] <= 1 && r[1L] <= r[2L], logical(1)))
    if (!ok) {
      refuse("'weights' must be NULL, a named list of intervals within 0 and 1 such as ",
             "list(efficacy = c(0.3, 0.6)), or the weights themselves.")
    }
    limits <- weights
  }
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  # Weights uniform on the simplex (normalised exponential draws), sorted to
  # the order of importance, and kept when within the intervals.
  draw <- function(m) {
    e <- matrix(stats::rexp(m * k), m, k)
    W <- e / rowSums(e)
    if (!is.null(weight_order)) {
      j <- match(weight_order, crit)
      sorted <- t(apply(W, 1L, sort, decreasing = TRUE))
      # The ordered criteria take the largest weights in their order; the
      # others share the rest in random order.
      others <- setdiff(seq_len(k), j)
      W[, j] <- sorted[, seq_along(j)]
      if (length(others)) {
        rest <- sorted[, -seq_along(j), drop = FALSE]
        perm <- t(apply(rest, 1L, \(r) r[sample.int(length(r))]))
        W[, others] <- if (length(others) == 1L) as.vector(perm) else perm
      }
    }
    if (!is.null(limits)) {
      keep <- rep(TRUE, m)
      for (cr in names(limits)) {
        v <- W[, match(cr, crit)]
        keep <- keep & v >= limits[[cr]][1L] & v <= limits[[cr]][2L]
      }
      W <- W[keep, , drop = FALSE]
    }
    W
  }
  accepted <- 1
  if (exact) {
    W <- matrix(w / sum(w), n, k, byrow = TRUE)
  } else {
    W <- draw(n)
    tried <- n
    while (nrow(W) < n && tried < 1000 * n) {
      more <- draw(n)
      W <- rbind(W, more)
      tried <- tried + n
    }
    accepted <- min(1, nrow(W) / tried)
    if (nrow(W) < n) {
      refuse("almost no weights are within the intervals and the order given: widen them.")
    }
    W <- W[seq_len(n), , drop = FALSE]
  }
  # The performance drawn for each draw (n x options for each criterion), and
  # the scale of each criterion, as pex_mcda()'s: from the worst to the best of
  # the options' performance (their means), where a draw beyond it scores below
  # 0 or above 100, or between the worst and best given, outside which values
  # are cut at 0 and 100.
  perf <- lapply(seq_len(k), function(j) {
    if (is.null(sd)) return(NULL)
    matrix(stats::rnorm(n * nrow(x), rep(x[, j], each = n), rep(sd[, j], each = n)), n)
  })
  given_end <- function(j, given) {
    if (is.null(given)) return(NA_real_)
    g <- if (!is.null(names(given))) given[crit[j]] else given[j]
    if (length(g) == 1L && is.finite(g)) unname(g) else NA_real_
  }
  value <- function(j, v) {
    hi_better <- dir[j] == "higher"
    lo <- given_end(j, worst)
    hi <- given_end(j, best)
    cut <- !is.na(lo) || !is.na(hi)
    if (is.na(lo)) lo <- if (hi_better) min(x[, j]) else max(x[, j])
    if (is.na(hi)) hi <- if (hi_better) max(x[, j]) else min(x[, j])
    if (hi == lo) return(v * 0)
    out <- (v - lo) / (hi - lo) * 100
    if (cut) pmin(pmax(out, 0), 100) else out
  }
  total <- matrix(0, n, nrow(x))
  values <- vector("list", k)
  for (j in seq_len(k)) {
    values[[j]] <- if (is.null(sd)) {
      matrix(value(j, x[, j]), n, nrow(x), byrow = TRUE)
    } else value(j, perf[[j]])
    total <- total + W[, j] * values[[j]]
  }
  rank_of <- function(tot) {
    vapply(seq_len(ncol(tot)), \(o) 1L + as.integer(rowSums(tot > tot[, o])), integer(nrow(tot)))
  }
  ranks <- matrix(rank_of(total), n)
  nopt <- nrow(x)
  acceptability <- vapply(seq_len(nopt), \(r) colMeans(ranks == r), numeric(nopt))
  acceptability <- matrix(acceptability, nopt, nopt, dimnames = list(options, seq_len(nopt)))
  central <- t(vapply(seq_len(nopt), function(o) {
    first <- ranks[, o] == 1L
    if (any(first)) colMeans(W[first, , drop = FALSE]) else rep(NA_real_, k)
  }, numeric(k)))
  central <- matrix(central, nopt, k, dimnames = list(options, crit))
  confidence <- vapply(seq_len(nopt), function(o) {
    if (anyNA(central[o, ])) return(0)
    tot <- Reduce(`+`, lapply(seq_len(k), \(j) central[o, j] * values[[j]]))
    mean(rank_of(tot)[, o] == 1L)
  }, numeric(1))
  structure(list(acceptability = acceptability, central_weights = central,
                 confidence = stats::setNames(confidence, options), criteria = crit, n = n,
                 accepted = accepted),
            class = "pex_smaa")
}

#' @export
print.pex_smaa <- function(x, ...) {
  cat("Stochastic multicriteria acceptability analysis of ", nrow(x$acceptability),
      " options on ", length(x$criteria), " criteria (", format(x$n, big.mark = ","),
      " draws)\n\nRank acceptability (% of the draws in each rank):\n", sep = "")
  print(round(100 * x$acceptability, 1))
  cat("\nCentral weights (the mean weights with which each option ranks first):\n")
  print(round(x$central_weights, 3))
  cat("\nConfidence factors (% first with its central weights):\n")
  print(round(100 * x$confidence, 1))
  invisible(x)
}

#' @export
plot.pex_smaa <- function(x, ...) {
  a <- x$acceptability
  ranks <- ncol(a)
  cols <- grDevices::colorRampPalette(c(.pex_pal[1L], "#E8EEF4"))(ranks)
  op <- graphics::par(mar = c(4, 7, 2, 1))
  on.exit(graphics::par(op), add = TRUE)
  mids <- graphics::barplot(t(100 * a[rev(seq_len(nrow(a))), , drop = FALSE]), horiz = TRUE,
                            las = 1, col = cols, border = "white", xlab = "Share of the draws (%)",
                            xlim = c(0, 100), main = "Rank acceptability")
  graphics::legend("topright", legend = paste("Rank", seq_len(ranks)), fill = cols,
                   border = "white", bty = "n", cex = 0.85, inset = c(0, -0.08), xpd = TRUE,
                   horiz = TRUE)
  shown <- a[rev(seq_len(nrow(a))), , drop = FALSE]
  .pex_readout_items(function(i) {
    paste0(rownames(shown)[i], ": ", paste0("rank ", seq_len(ranks), " ",
                                            round(100 * shown[i, ], 1), "%", collapse = ", "))
  }, y = mids)
  invisible(x)
}
