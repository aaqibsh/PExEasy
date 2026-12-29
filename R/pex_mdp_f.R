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
  st <- .pex_mdp_setup(model, wtp, strategies, default, start, fn)
  prep <- st$prep
  rw <- st$rw
  strategies <- st$strategies
  all_states <- prep$states
  states <- .pex_mdp_pick(states %||% all_states[!prep$dead], all_states, "states", fn)
  N <- prep$N
  S <- prep$S
  sol <- .pex_mdp_solve(rw, st$wtp, all_states %in% states, match(st$default, strategies))
  best_run <- .pex_mdp_evaluate(rw, st$m0, sol$choice, all_states)
  fixed <- lapply(seq_along(strategies),
                  \(a) .pex_mdp_evaluate(rw, st$m0, matrix(a, S, N), all_states))
  values <- data.frame(option = c("Best policy", strategies),
                       cost = c(best_run$cost, vapply(fixed, `[[`, 0, "cost")),
                       qaly = c(best_run$qaly, vapply(fixed, `[[`, 0, "qaly")))
  values$nmb <- st$wtp * values$qaly - values$cost
  map <- matrix(strategies[sol$choice], S, N, dimnames = list(all_states, NULL))
  policy <- data.frame(state = rep(all_states, N), cycle = rep(seq_len(N), each = S),
                       time = rep(.pex_mdp_times(prep), each = S), strategy = as.vector(map),
                       margin = as.vector(sol$margin))
  policy <- policy[policy$state %in% states, , drop = FALSE]
  row.names(policy) <- NULL
  structure(list(policy = policy, map = map, values = values, trace = best_run$trace,
                 wtp = st$wtp, strategies = strategies, states = states, default = st$default,
                 start = st$start, cycle_length = prep$h, check = .pex_mdp_check(st, fixed)),
            class = "pex_mdp")
}

# The checks and the engine's run that pex_mdp(), pex_pomdp() and pex_rl()
# share: each strategy's matrix per cycle and discounted cost and QALYs per
# person starting the cycle in each state, and the starting shares `m0` of
# `start`.
.pex_mdp_setup <- function(model, wtp, strategies, default, start, fn) {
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
  strategies <- .pex_mdp_pick(strategies %||% all_s, all_s, "strategies", fn)
  if (length(strategies) < 2L) refuse("a policy needs at least two strategies to choose from.")
  default <- .pex_mdp_pick(default %||% strategies[1L], strategies, "default", fn, one = TRUE)
  start <- .pex_mdp_pick(start %||% strategies[1L], all_s, "start", fn, one = TRUE)
  .pex_stop_on_errors(.pex_check_structure(model))
  prep <- .pex_prepare(model)
  if (any(prep$L > 1L)) {
    refuse("the model follows the time spent in a state (tunnels), which an optimal policy ",
           "cannot choose by yet: write those states as states of their own.")
  }
  out <- .pex_engine(prep, rbind(.pex_base_values(model)), run_labels = "base case",
                     keep_rewards = TRUE)
  list(model = model, prep = prep, out = out, rw = out$rewards[strategies],
       m0 = out$rewards[[start]]$start, wtp = wtp, strategies = strategies,
       default = default, start = start)
}

# `x` checked as names of the model's states or strategies (`from`), for the
# argument `arg` of `fn`.
.pex_mdp_pick <- function(x, from, arg, fn, one = FALSE) {
  if (!is.character(x) || anyNA(x) || length(x) == 0L || (one && length(x) != 1L) ||
      anyDuplicated(x)) {
    stop(fn, "(): '", arg, "' must name ", if (one) "one of " else "", "the model's ",
         if (arg == "states") "states" else "strategies", ".", call. = FALSE)
  }
  bad <- setdiff(x, from)
  if (length(bad) > 0L) {
    stop(fn, "(): ", .pex_q(bad[1L]), " in '", arg, "' is not one of ",
         .pex_and(.pex_q(from)), ".", call. = FALSE)
  }
  x
}

# Backward induction over the strategies' rewards `rw` at `wtp`: Q[s, a] is
# the cycle's net benefit of a in s plus the value of where a's row of
# transitions leads. Returns the best strategy (its number) per state and
# cycle, chosen only where `decide` (else `d_idx`, also on ties), its margin
# over the next best, Q per cycle (cycles x states x strategies) and each
# state's value from the start, values at the start included.
.pex_mdp_solve <- function(rw, wtp, decide, d_idx) {
  S <- length(decide)
  N <- nrow(rw[[1L]]$cost)
  A <- length(rw)
  nmb <- lapply(rw, \(r) wtp * r$qaly - r$cost)
  nmb0 <- lapply(rw, \(r) wtp * r$start_qaly - r$start_cost)
  V <- numeric(S)
  choice <- matrix(d_idx, S, N)
  margin <- matrix(NA_real_, S, N)
  q <- array(0, c(N, S, A))
  for (t in rev(seq_len(N))) {
    Q <- vapply(seq_len(A), function(a) {
      x <- nmb[[a]][t, ] + drop(rw[[a]]$P[, , t] %*% V)
      if (t == 1L) x <- x + nmb0[[a]]
      x
    }, numeric(S))
    Q <- matrix(Q, S, A)
    q[t, , ] <- Q
    top <- apply(Q, 1L, max)
    tol <- 1e-9 * pmax(1, abs(top))
    best <- ifelse(top - Q[, d_idx] <= tol, d_idx, max.col(Q, ties.method = "first"))
    best[!decide] <- d_idx
    second <- vapply(seq_len(S), \(s) max(Q[s, -best[s]]), 0)
    margin[decide, t] <- (Q[cbind(seq_len(S), best)] - second)[decide]
    choice[, t] <- best
    V <- Q[cbind(seq_len(S), best)]
  }
  list(choice = choice, margin = margin, q = q, value = V)
}

# The cost, QALYs and trace of a policy (states x cycles of strategy numbers)
# from the starting shares `m0`.
.pex_mdp_evaluate <- function(rw, m0, pol, states) {
  S <- length(m0)
  N <- ncol(pol)
  m <- m0
  trace <- matrix(0, N + 1L, S, dimnames = list(NULL, states))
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

# The largest difference between a strategy followed throughout (`fixed`, from
# .pex_mdp_evaluate()) and the engine's results for it, for the strategies
# that start as `start` does.
.pex_mdp_check <- function(st, fixed) {
  same <- vapply(st$strategies, \(s) isTRUE(all.equal(st$out$rewards[[s]]$start, st$m0)), NA)
  max(0, vapply(which(same), function(a) {
    max(abs(fixed[[a]]$cost - st$out$cost[1L, st$strategies[a]]),
        abs(fixed[[a]]$qaly - st$out$qaly[1L, st$strategies[a]]))
  }, 0))
}

# The time of each cycle's start.
.pex_mdp_times <- function(prep) {
  if (isTRUE(prep$varying)) prep$times[seq_len(prep$N)] else (seq_len(prep$N) - 1) * prep$h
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
  .pex_policy_map(x$map[x$states, , drop = FALSE], x$strategies, x$cycle_length)
  invisible(x)
}

# A policy as a map: a row per state (or what is seen), a tile per cycle in
# the colour of its strategy; NA tiles are left blank.
.pex_policy_map <- function(map, strategies, cycle_length) {
  st <- rownames(map)
  n <- ncol(map)
  idx <- matrix(match(map, strategies), length(st), n)
  cols <- .pex_pal[seq_along(strategies)]
  old <- graphics::par(mar = c(4.5, max(6, max(nchar(st)) * 0.55 + 1), 1, 1))
  on.exit(graphics::par(old), add = TRUE)
  times <- (seq_len(n) - 1) * cycle_length
  graphics::plot(NA, xlim = c(0, n * cycle_length), ylim = c(0.5, length(st) + 0.5),
                 yaxt = "n", xlab = "Years from the start (cycle start)", ylab = "", bty = "n",
                 xaxs = "i")
  graphics::axis(2, at = seq_along(st), labels = rev(st), las = 1, tick = FALSE)
  for (i in seq_along(st)) {
    y <- length(st) - i + 1L
    on <- !is.na(idx[i, ])
    graphics::rect(times[on], y - 0.4, times[on] + cycle_length, y + 0.4, col = cols[idx[i, on]],
                   border = if (n > 40L) NA else "white", lwd = 0.5)
  }
  graphics::legend("top", legend = strategies, fill = cols, border = NA, bty = "n",
                   horiz = TRUE, inset = c(0, -0.02), xpd = TRUE, cex = 0.9)
  # The line under the app's plot: the tile under the pointer.
  cx <- rep(times + cycle_length / 2, each = length(st))
  cy <- rep(rev(seq_along(st)), n)
  .pex_readout_items(function(i) {
    k <- (i - 1L) %/% length(st) + 1L
    s <- st[(i - 1L) %% length(st) + 1L]
    paste0(s, ", cycle ", k, ": ", if (is.na(map[s, k])) "no choice" else map[s, k])
  }, x = cx, y = cy)
  invisible(NULL)
}
