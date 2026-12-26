# PExEasy optimal policies: Markov decision processes (item 146) ----------------
#
# The best strategy in each state at each cycle of a Markov cohort model, at
# a willingness-to-pay threshold, by backward induction (dynamic
# programming). Each strategy is an action: choosing it in a state for a
# cycle means that state's row of the strategy's transitions and the
# strategy's values for the cycle. The engine gives, per strategy, each
# cycle's matrix and the cycle's discounted cost and QALYs per person starting
# it in each state (.pex_engine(keep_rewards = TRUE)), so the policy's values
# are those the engine would give: a policy that follows one strategy in
# every state and cycle gives that strategy's results.

#' The best policy: a strategy for each state and cycle
#'
#' Solves a Markov cohort model as a Markov decision process (item 146): for
#' each health state and each cycle, the strategy whose next step gives the
#' most expected net monetary benefit from then on, at a willingness-to-pay
#' threshold. A strategy chosen in a state for a cycle brings that state's row
#' of its transitions and its costs and QALYs for the cycle, so the policy can
#' mix the strategies: for example start a treatment only in a later state,
#' or stop it after some years. The model itself is not changed; its usual
#' comparison of strategies stays the main result, and the policy shows what
#' timing would be best.
#'
#' The policy comes from backward induction (Bellman's dynamic programming):
#' from the last cycle back to the first, each state's value is the most, over
#' the strategies, of the cycle's net benefit plus the value of where its
#' transitions lead. The values per cycle and state are the engine's, with
#' its within-cycle correction, discounting, values at the start and on
#' entering a state, and the general population's mortality and utilities,
#' so a policy that follows one strategy everywhere gives that strategy's
#' results (`check`). States in which no choice is made follow `default`.
#' Ties go to `default`, then to the first strategy.
#'
#' @param model A Markov cohort model (`type = "markov"`) without tunnels
#'   (formulas of the time in a state).
#' @param wtp The willingness to pay per QALY; the model's by default.
#' @param strategies The strategies to choose from; all by default.
#' @param states The states in which a choice is made; all but the dead
#'   states by default.
#' @param default The strategy followed in the other states and on ties; the
#'   first of `strategies` by default.
#' @param start The strategy whose starting shares the values are counted
#'   from; the first of `strategies` by default.
#'
#' @return A `pex_mdp`: `policy`, a row per state and cycle with the chosen
#'   strategy and its `margin` (how much more net benefit per person it gives
#'   from that cycle on than the next best strategy); `map`, the chosen
#'   strategies as a matrix of states by cycles; `values`, the cost, QALYs and
#'   net benefit per person of the policy and of each strategy followed
#'   throughout; `trace`, the shares in each state under the policy; and
#'   `check`, the largest difference between a strategy followed throughout
#'   and the engine's results for it. `plot()` draws the policy as a map.
#' @references
#' Bellman R. *Dynamic Programming*. Princeton University Press; 1957.
#'
#' Alagoz O, Hsu H, Schaefer AJ, Roberts MS. Markov decision processes: a
#' tool for sequential decision making under uncertainty. *Medical Decision
#' Making*. 2010;30(4):474-483.
#' @seealso [pex_run()], [pex_optimize()]
#' @export
#'
#' @examples
#' # The HIV model's monotherapy or combination therapy, chosen state by state
#' policy <- pex_mdp(pex_example("hiv"), wtp = 20000)
#' policy
#' plot(policy)
pex_mdp <- function(model, wtp = NULL, strategies = NULL, states = NULL, default = NULL,
                    start = NULL) {
  fn <- "pex_mdp"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (model$type != "markov") {
    refuse("an optimal policy needs a Markov cohort model, whose strategies have transitions ",
           "to choose between in each state.")
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    refuse("'wtp' must be one number of at least 0.")
  }
  all_s <- model$strategies$name
  strategies <- strategies %||% all_s
  pick <- function(x, from, arg, one = FALSE) {
    if (!is.character(x) || anyNA(x) || length(x) == 0L || (one && length(x) != 1L) ||
        anyDuplicated(x)) {
      refuse("'", arg, "' must name ", if (one) "one of " else "", "the model's ",
             if (arg == "states") "states" else "strategies", ".")
    }
    bad <- setdiff(x, from)
    if (length(bad) > 0L) refuse(.pex_q(bad[1L]), " in '", arg, "' is not one of ",
                                 .pex_and(.pex_q(from)), ".")
    x
  }
  strategies <- pick(strategies, all_s, "strategies")
  if (length(strategies) < 2L) refuse("a policy needs at least two strategies to choose from.")
  default <- pick(default %||% strategies[1L], strategies, "default", one = TRUE)
  start <- pick(start %||% strategies[1L], all_s, "start", one = TRUE)
  .pex_stop_on_errors(.pex_check_structure(model))
  prep <- .pex_prepare(model)
  if (any(prep$L > 1L)) {
    refuse("the model follows the time spent in a state (tunnels), which an optimal policy ",
           "cannot choose by yet: write those states as states of their own.")
  }
  all_states <- prep$states
  states <- pick(states %||% all_states[!prep$dead], all_states, "states")
  out <- .pex_engine(prep, rbind(.pex_base_values(model)), run_labels = "base case",
                     keep_rewards = TRUE)
  rw <- out$rewards[strategies]
  N <- prep$N
  S <- prep$S
  A <- length(strategies)
  decide <- all_states %in% states
  d_idx <- match(default, strategies)
  nmb <- lapply(rw, \(r) wtp * r$qaly - r$cost)
  nmb0 <- lapply(rw, \(r) wtp * r$start_qaly - r$start_cost)

  # Backward induction: Q[s, a] = the cycle's net benefit of a in s plus the
  # value of where a's row of transitions leads.
  V <- numeric(S)
  choice <- matrix(d_idx, S, N, dimnames = list(all_states, NULL))
  margin <- matrix(NA_real_, S, N, dimnames = list(all_states, NULL))
  for (t in rev(seq_len(N))) {
    Q <- vapply(seq_len(A), function(a) {
      q <- nmb[[a]][t, ] + drop(rw[[a]]$P[, , t] %*% V)
      if (t == 1L) q <- q + nmb0[[a]]
      q
    }, numeric(S))
    Q <- matrix(Q, S, A)
    top <- apply(Q, 1L, max)
    tol <- 1e-9 * pmax(1, abs(top))
    best <- ifelse(top - Q[, d_idx] <= tol, d_idx, max.col(Q, ties.method = "first"))
    best[!decide] <- d_idx
    if (A > 1L) {
      second <- vapply(seq_len(S), \(s) max(Q[s, -best[s]]), 0)
      margin[decide, t] <- (Q[cbind(seq_len(S), best)] - second)[decide]
    }
    choice[, t] <- best
    V <- Q[cbind(seq_len(S), best)]
  }

  # The values of a policy (states x cycles of strategy numbers) from the
  # starting shares of `start`.
  m0 <- out$rewards[[start]]$start
  evaluate <- function(pol) {
    m <- m0
    trace <- matrix(0, N + 1L, S, dimnames = list(NULL, all_states))
    trace[1L, ] <- m
    cost <- sum(m * vapply(seq_len(S), \(s) rw[[pol[s, 1L]]]$start_cost[s], 0))
    qaly <- sum(m * vapply(seq_len(S), \(s) rw[[pol[s, 1L]]]$start_qaly[s], 0))
    for (t in seq_len(N)) {
      a <- pol[, t]
      cost <- cost + sum(m * vapply(seq_len(S), \(s) rw[[a[s]]]$cost[t, s], 0))
      qaly <- qaly + sum(m * vapply(seq_len(S), \(s) rw[[a[s]]]$qaly[t, s], 0))
      P <- t(vapply(seq_len(S), \(s) rw[[a[s]]]$P[s, , t], numeric(S)))
      m <- drop(m %*% P)
      trace[t + 1L, ] <- m
    }
    list(cost = cost, qaly = qaly, trace = trace)
  }
  best_run <- evaluate(choice)
  fixed <- lapply(seq_len(A), \(a) evaluate(matrix(a, S, N)))
  # A strategy followed throughout against the engine's results, for the
  # strategies that start as `start` does.
  same_start <- vapply(strategies, \(s) isTRUE(all.equal(out$rewards[[s]]$start, m0)), NA)
  check <- max(0, vapply(which(same_start), function(a) {
    max(abs(fixed[[a]]$cost - out$cost[1L, strategies[a]]),
        abs(fixed[[a]]$qaly - out$qaly[1L, strategies[a]]))
  }, 0))
  values <- data.frame(option = c("Best policy", strategies),
                       cost = c(best_run$cost, vapply(fixed, `[[`, 0, "cost")),
                       qaly = c(best_run$qaly, vapply(fixed, `[[`, 0, "qaly")))
  values$nmb <- wtp * values$qaly - values$cost
  map <- matrix(strategies[choice], S, N, dimnames = list(all_states, NULL))
  time <- if (isTRUE(prep$varying)) prep$times[seq_len(N)] else (seq_len(N) - 1) * prep$h
  policy <- data.frame(state = rep(all_states, N), cycle = rep(seq_len(N), each = S),
                       time = rep(time, each = S), strategy = as.vector(map),
                       margin = as.vector(margin))
  policy <- policy[policy$state %in% states, , drop = FALSE]
  row.names(policy) <- NULL
  structure(list(policy = policy, map = map, values = values, trace = best_run$trace,
                 wtp = wtp, strategies = strategies, states = states, default = default,
                 start = start, cycle_length = prep$h, check = check),
            class = "pex_mdp")
}

# Runs of the same strategy over the cycles of one state, as text.
.pex_mdp_runs <- function(x) {
  r <- rle(x)
  ends <- cumsum(r$lengths)
  begins <- ends - r$lengths + 1L
  if (length(r$values) == 1L) return(paste0(r$values, " in every cycle"))
  paste0(r$values, " in cycle", ifelse(begins == ends, " ", "s "),
         ifelse(begins == ends, begins, paste0(begins, "-", ends)), collapse = "; then ")
}

#' @export
print.pex_mdp <- function(x, ...) {
  cat("Best policy at a willingness to pay of ", format(x$wtp, big.mark = ",", scientific = FALSE),
      " per QALY (Markov decision process, ", ncol(x$map), " cycles, ",
      length(x$strategies), " strategies to choose from)\n\n", sep = "")
  v <- x$values
  print(data.frame(option = v$option, cost = round(v$cost, 2), qalys = round(v$qaly, 4),
                   net_benefit = round(v$nmb, 2)), row.names = FALSE)
  gain <- v$nmb[1L] - max(v$nmb[-1L])
  cat("\nThe policy gives ", format(round(gain, 2), big.mark = ","), " more net benefit per ",
      "person than the best strategy followed throughout.\n\nIn each state:\n", sep = "")
  for (s in x$states) cat("  ", s, ": ", .pex_mdp_runs(x$map[s, ]), "\n", sep = "")
  cat("\nA strategy followed throughout matches the engine to ", format(signif(x$check, 2)),
      ".\n", sep = "")
  invisible(x)
}

#' @export
plot.pex_mdp <- function(x, ...) {
  st <- x$states
  n <- ncol(x$map)
  idx <- matrix(match(x$map[st, , drop = FALSE], x$strategies), length(st), n)
  cols <- .pex_pal[seq_along(x$strategies)]
  old <- graphics::par(mar = c(4.5, max(6, max(nchar(st)) * 0.55 + 1), 1, 1))
  on.exit(graphics::par(old), add = TRUE)
  times <- (seq_len(n) - 1) * x$cycle_length
  graphics::plot(NA, xlim = c(0, n * x$cycle_length), ylim = c(0.5, length(st) + 0.5),
                 yaxt = "n", xlab = "Years from the start (cycle start)", ylab = "", bty = "n",
                 xaxs = "i")
  graphics::axis(2, at = seq_along(st), labels = rev(st), las = 1, tick = FALSE)
  for (i in seq_along(st)) {
    y <- length(st) - i + 1L
    graphics::rect(times, y - 0.4, times + x$cycle_length, y + 0.4, col = cols[idx[i, ]],
                   border = if (n > 40L) NA else "white", lwd = 0.5)
  }
  graphics::legend("top", legend = x$strategies, fill = cols, border = NA, bty = "n",
                   horiz = TRUE, inset = c(0, -0.02), xpd = TRUE, cex = 0.9)
  # The line under the app's plot: the tile under the pointer.
  cx <- rep(times + x$cycle_length / 2, each = length(st))
  cy <- rep(rev(seq_along(st)), n)
  .pex_readout_items(function(i) {
    k <- (i - 1L) %/% length(st) + 1L
    s <- st[(i - 1L) %% length(st) + 1L]
    paste0(s, ", cycle ", k, ": ", x$map[s, k])
  }, x = cx, y = cy)
  invisible(x)
}
