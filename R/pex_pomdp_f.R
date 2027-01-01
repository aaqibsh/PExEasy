# PExEasy policies when the state is hidden, and policies learned by
# simulation (item 262) --------------------------------------------------------
#
# Both build on pex_mdp() (item 146): the strategies are the actions, and the
# engine gives each strategy's matrix per cycle and the discounted cost and
# QALYs of a cycle per person starting it in each state.
#
# pex_pomdp(): a partially observable Markov decision process. What is seen at
# the end of a cycle is an observation, whose chances depend on the state
# reached and on the strategy used; the policy chooses by the belief, the
# probabilities of the states given all that was seen. Point-based value
# iteration (Pineau et al. 2003): from the last cycle back, plans ("alpha
# vectors", a value per state) are built at beliefs of each cycle. Each plan's
# value is exact, and the plans that follow one strategy throughout are kept,
# so the policy (in each cycle, the strategy of the best plan at the belief)
# is worth at least its plan at the start, which is worth at least the best
# strategy followed throughout; with observations that show the state, the
# plans at the states make it the exact best policy.
#
# pex_rl(): reinforcement learning, when the state is seen. People are
# simulated through the cycles in batches, choosing by epsilon-greedy trial
# and error; after each batch the values of the strategies in each state and
# cycle are worked out backward over everything seen so far (batch Q-learning
# with certainty equivalence). Learning by the last observation when the state
# is hidden was left out: observations are not states, and learning that
# treats them as states can settle on policies worse than any one strategy.

#' The best policy when the state is hidden: a partially observable Markov
#' decision process
#'
#' Like [pex_mdp()], chooses a strategy at each cycle of a Markov cohort
#' model, but for when the health state is not seen (item 262): what is seen
#' at the end of each cycle is an observation, such as a test result, whose
#' chances depend on the state reached. The policy chooses by the belief, the
#' probabilities of the states given everything seen so far, which Bayes' rule
#' updates after each cycle. Strategies can test differently: with a matrix of
#' chances per strategy, the observation at the end of a cycle comes from the
#' strategy used in it, and a strategy without a test has one observation,
#' which tells nothing.
#'
#' The policy is worked out by point-based value iteration (Pineau et al.
#' 2003), from the last cycle back to the first, at a set of beliefs in each
#' cycle: each state for sure, a grid over the states that the observations
#' can confuse, and beliefs reached from the start, first by choosing
#' strategies at random and then by following the first policy found. Each of
#' its plans has an exact value and the plans that follow one strategy
#' throughout are kept, so the policy is worth at least the best strategy
#' followed throughout; it is the exact best policy when the observations show
#' the state. More `beliefs` give a policy closer to the best one.
#'
#' The policy's value is that of its plan at the start, which is exact, plus
#' what its later choices gain over the plan's own next steps, never less:
#' summed over the cohort's beliefs while they are few (up to `simulate`, and
#' at least 20,000), then averaged over `simulate` people drawn from them, with
#' a standard error, small as the gains are. The best policy if the state
#' were seen ([pex_mdp()] with a choice in every state) bounds it from above:
#' the difference is the value of knowing the state. The values per cycle are
#' the engine's, as in [pex_mdp()], with its within-cycle correction,
#' discounting and values at the start. The first choice is made from the
#' starting shares, before anything is seen.
#'
#' @inheritParams pex_mdp
#' @param observe What is seen at the end of each cycle: a matrix with a row
#'   per state, named by the states, and a column per observation, named by
#'   the observations, each row the chances of the observations in that state
#'   (adding up to 1); a data frame with a column `state` and a column per
#'   observation; or a list of these named by the strategies, one for each.
#'   Dead states left out are seen as themselves.
#' @param beliefs The number of beliefs at which the policy is worked out in
#'   each cycle, besides the states themselves: more give a better policy and
#'   take longer.
#' @param simulate The number of people whose beliefs are followed to value
#'   the policy once the cohort's distinct beliefs are too many to follow.
#' @param seed The seed of the random numbers that choose the beliefs and the
#'   people, or `NULL`.
#'
#' @return A `pex_pomdp`: `values`, the cost, QALYs and net benefit per person
#'   of the policy (with the standard error of its net benefit), of the best
#'   policy if the state were seen, and of each strategy followed throughout;
#'   `first`, the strategy chosen at the start; `shares`, the share of the
#'   living on each strategy in each cycle; `trace`, the shares in each state
#'   under the policy; `alpha` and `alpha_strategy`, the plans per cycle (a
#'   belief's strategy is that of the plan with the largest sum of the belief
#'   times the plan); `exact`, whether the value is exact; `bound`, the value
#'   of the plan chosen at the start, which the policy's value is at least;
#'   and `check`, the largest difference between a strategy followed
#'   throughout and the engine's results and, when the value is exact,
#'   between the value from the plans and the values summed directly; and
#'   `seed`. `plot()` draws the policy as a map of the belief and the cycle
#'   when two states can be confused, and the shares on each strategy
#'   otherwise.
#' @references
#' Kaelbling LP, Littman ML, Cassandra AR. Planning and acting in partially
#' observable stochastic domains. *Artificial Intelligence*.
#' 1998;101(1-2):99-134.
#'
#' Pineau J, Gordon G, Thrun S. Point-based value iteration: an anytime
#' algorithm for POMDPs. In: *Proceedings of the 18th International Joint
#' Conference on Artificial Intelligence*. 2003:1025-1032.
#'
#' Ayer T, Alagoz O, Stout NK. A POMDP approach to personalize mammography
#' screening decisions. *Operations Research*. 2012;60(5):1019-1034.
#' @seealso [pex_mdp()], [pex_rl()]
#' @export
#'
#' @examples
#' # The Sick-Sicker model when a test tells Sick from Sicker 4 times in 5
#' seen <- rbind(Healthy = c(well = 1, ill = 0, worse = 0),
#'               Sick = c(well = 0, ill = 0.8, worse = 0.2),
#'               Sicker = c(well = 0, ill = 0.2, worse = 0.8))
#' policy <- pex_pomdp(pex_example("sick_sicker"), seen, beliefs = 60)
#' policy
#' plot(policy)
pex_pomdp <- function(model, observe, wtp = NULL, strategies = NULL, default = NULL,
                      start = NULL, beliefs = 300, simulate = 10000, seed = 1) {
  fn <- "pex_pomdp"
  st <- .pex_mdp_setup(model, wtp, strategies, default, start, fn)
  beliefs <- .pex_policy_whole(beliefs, "beliefs", 3, 1e5, fn)
  simulate <- .pex_policy_whole(simulate, "simulate", 100, 1e7, fn)
  .pex_check_seed(seed, fn)
  prep <- st$prep
  states <- prep$states
  S <- prep$S
  N <- prep$N
  A <- length(st$strategies)
  ob <- .pex_policy_observe(observe, states, prep$dead, st$strategies,
                            st$model$strategies$name, fn)
  Ob <- ob$matrices
  # The session's random numbers are kept only when a seed replaces them:
  # without one, they go on, so that the next run draws others (D417).
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  rw <- st$rw
  wtp <- st$wtp
  m0 <- st$m0
  d_idx <- match(st$default, st$strategies)
  hidden <- .pex_pomdp_hidden(Ob)
  part <- ceiling(beliefs / 3)
  # Round 1: the states, a grid, and beliefs reached by choosing at random.
  base <- rbind(diag(S), .pex_simplex_grid(hidden, part))
  reach <- .pex_pomdp_reach(rw, Ob, m0, NULL, d_idx, 1, beliefs, part)
  sets <- lapply(seq_len(N), \(t) rbind(base, reach[[t]], if (t == 1L) m0))
  sol <- .pex_pomdp_backup(rw, Ob, wtp, sets, d_idx)
  # Round 2: and beliefs reached by round 1's policy, choosing at random 1 in 10.
  reach <- .pex_pomdp_reach(rw, Ob, m0, sol, d_idx, 0.1, beliefs, part)
  sets <- lapply(seq_len(N), \(t) rbind(sets[[t]], reach[[t]]))
  sol <- .pex_pomdp_backup(rw, Ob, wtp, sets, d_idx)
  run <- .pex_pomdp_follow(sol, rw, Ob, wtp, m0, d_idx, prep$dead, simulate,
                           max(simulate, 20000L))
  mdp <- .pex_mdp_solve(rw, wtp, rep(TRUE, S), d_idx)
  if_seen <- .pex_mdp_evaluate(rw, m0, mdp$choice, states)
  fixed <- lapply(seq_len(A), \(a) .pex_mdp_evaluate(rw, m0, matrix(a, S, N), states))
  values <- data.frame(option = c("Best policy with what is seen",
                                  "Best policy if the state were seen", st$strategies),
                       cost = c(run$cost, if_seen$cost, vapply(fixed, `[[`, 0, "cost")),
                       qaly = c(run$qaly, if_seen$qaly, vapply(fixed, `[[`, 0, "qaly")))
  values$nmb <- wtp * values$qaly - values$cost
  values$se <- c(run$se, numeric(A + 1L))
  times <- .pex_mdp_times(prep)
  shares <- data.frame(cycle = rep(seq_len(N), A), time = rep(times, A),
                       strategy = rep(st$strategies, each = N), share = as.vector(run$shares))
  colnames(run$trace) <- states
  first <- .pex_pomdp_act(sol$alpha[[1L]], sol$action[[1L]], rbind(m0), d_idx)
  structure(list(values = values, first = st$strategies[first], shares = shares,
                 trace = run$trace, alpha = sol$alpha,
                 alpha_strategy = lapply(sol$action, \(a) st$strategies[a]), observe = Ob,
                 observations = ob$observations, hidden = states[hidden], exact = run$exact,
                 bound = max(drop(m0 %*% sol$alpha[[1L]])), wtp = wtp,
                 strategies = st$strategies, default = st$default, start = st$start,
                 states = states, cycle_length = prep$h, times = times, beliefs = beliefs,
                 simulate = simulate, seed = seed,
                 check = max(.pex_mdp_check(st, fixed), run$check, na.rm = TRUE)),
            class = "pex_pomdp")
}

#' A policy learned by simulation: reinforcement learning
#'
#' Learns which strategy to choose in each state and cycle of a Markov cohort
#' model by trial and error (item 262). People are simulated through the
#' model's cycles in batches, at first choosing strategies at random and then
#' more and more often the one that has done best so far (epsilon-greedy), and
#' the value of each strategy in each state and cycle is learned from what
#' happened to them: after each batch, it is worked out backward from the last
#' cycle over all the transitions and values seen so far (batch Q-learning,
#' which gives the best policy for what was seen). Where a strategy gives the
#' same net benefit in the cycle as `default` and next states that a
#' chi-squared test cannot tell from the default's, the two count as the same
#' choice and `default` is kept. With enough people the learned policy comes
#' close to the best policy, which [pex_mdp()] works out from the model
#' directly; the comparison shows how close, and the learning curve how fast.
#' The learned policy's value is exact: its cohort is followed over the
#' cycles. When the state is hidden, [pex_pomdp()] gives the best policy by
#' what is seen.
#'
#' On a patient-level simulation (survey F08), `pex_rl()` learns the choices
#' that its formulas leave to `decide(state, options, default = 1)`: one of
#' `options` choices, numbered from 1, for the patient's state at a decision
#' point, a whole number the formula works out, such as `1 + (age >= 65) + 2 *
#' progressed`; [pex_run()] and every analysis take `default`. Each strategy
#' learns its own choices. Patients are simulated in batches, each batch a
#' run with its own seed: a decision is taken at random with the chance
#' `explore`, else the option with the best mean net benefit so far in its
#' strategy and state, and each decision's return is its patient's net
#' benefit (Monte Carlo control; the part before the decision is the same
#' whichever option), exploration using random numbers of its own. Patients'
#' net benefits vary widely, so the policy is then checked with `check` new
#' patients: in each strategy and state each other option is tried with the
#' same patients and random numbers, and replaces the learned one if its gain
#' in net benefit per patient is more than twice its standard error; the
#' policy so checked is compared with each option taken always, with the same
#' random numbers again. `strategies`, `default` and `start` are for Markov
#' models.
#'
#' @inheritParams pex_pomdp
#' @param episodes The number of people simulated in all.
#' @param batch The number of people simulated between two updates of the
#'   values.
#' @param explore The chance of choosing a strategy at random in the first
#'   batch and in the last, falling in a straight line in between; one number
#'   keeps it the same throughout.
#' @param check For a simulation, the patients of the check of the learned
#'   policy (by default `batch`).
#'
#' @return A `pex_rl`: `policy`, a row per state and cycle with the learned
#'   strategy and the number of simulated people who met that choice; `map`,
#'   the strategies as a matrix of states by cycles; `values`, the cost, QALYs
#'   and net benefit per person of the learned policy, of the best policy and
#'   of each strategy followed throughout; `curve`, the learned policy's net
#'   benefit per person after each batch; `regret`, how much less net benefit
#'   per person it gives than the best policy; `agreement`, the share of the
#'   decisions people meet under the best policy at which the learned strategy
#'   is as good as the best one; `check`, as in [pex_mdp()]; `choice`, the
#'   learned strategy's number in every state (dead ones too) and cycle; and
#'   `seed`. `plot()` draws the learning curve, or with `what = "policy"` the
#'   policy as a map. For a simulation, a `pex_rl_sim`: `policy`, a row per
#'   strategy and state with the option checked, the option learned, the
#'   decisions met and each option's mean net benefit; `check`, the cost,
#'   QALYs and net benefit per patient of the policy and of each option taken
#'   always, by strategy; `gain`, the policy's net benefit per patient over
#'   the best option taken always; `curve`, each batch's net benefit per
#'   patient; and `table`, the policy as rows of a model's tables, for
#'   `lookup(policy_<strategy>, state)` in place of `decide()`.
#' @references
#' Watkins CJCH, Dayan P. Q-learning. *Machine Learning*. 1992;8(3-4):279-292.
#'
#' Sutton RS, Barto AG. *Reinforcement Learning: An Introduction*. 2nd ed. MIT
#' Press; 2018.
#' @seealso [pex_mdp()], [pex_pomdp()]
#' @export
#'
#' @examples
#' hiv <- pex_example("hiv")
#' learned <- pex_rl(hiv, wtp = 20000, episodes = 5000, batch = 500)
#' learned
#' plot(learned)
pex_rl <- function(model, wtp = NULL, episodes = 20000, batch = 1000, explore = c(1, 0.05),
                   strategies = NULL, default = NULL, start = NULL, seed = 1, check = NULL) {
  fn <- "pex_rl"
  model <- .pex_read_model(model, fn)
  # A simulation's decisions, written with decide() (survey F08).
  if (identical(model$type, "des")) {
    return(.pex_rl_sim(model, wtp, episodes, batch, explore, seed, check))
  }
  st <- .pex_mdp_setup(model, wtp, strategies, default, start, fn)
  episodes <- .pex_policy_whole(episodes, "episodes", 1, 1e8, fn)
  batch <- .pex_policy_whole(batch, "batch", 1, episodes, fn)
  if (!is.numeric(explore) || !length(explore) %in% 1:2 || any(!is.finite(explore)) ||
      any(explore < 0 | explore > 1)) {
    stop(fn, "(): 'explore' must be one or two chances from 0 to 1.", call. = FALSE)
  }
  explore <- rep_len(explore, 2L)
  .pex_check_seed(seed, fn)
  prep <- st$prep
  states <- prep$states
  S <- prep$S
  N <- prep$N
  A <- length(st$strategies)
  rw <- st$rw
  wtp <- st$wtp
  m0 <- st$m0
  d_idx <- match(st$default, st$strategies)
  sim <- list(N = N, S = S, A = A, m0 = m0,
              cum = lapply(rw, \(x) lapply(seq_len(N), \(t) .pex_cum_rows(x$P[, , t]))))
  nmb <- array(0, c(A, N, S))
  for (a in seq_len(A)) nmb[a, , ] <- wtp * rw[[a]]$qaly - rw[[a]]$cost
  nmb0 <- t(vapply(rw, \(x) wtp * x$start_qaly - x$start_cost, numeric(S)))
  value <- function(pol) {
    ev <- .pex_mdp_evaluate(rw, m0, t(pol), states)
    wtp * ev$qaly - ev$cost
  }
  # The session's random numbers are kept only when a seed replaces them:
  # without one, they go on, so that the next run draws others (D417).
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  # Visits by cycle, state and strategy, and moves to the next state.
  cnt <- matrix(0, N, S * A)
  tr <- matrix(0, N, S * A * S)
  n_batches <- ceiling(episodes / batch)
  curve <- data.frame(episodes = integer(n_batches), nmb = numeric(n_batches))
  q <- NULL
  done <- 0L
  for (b in seq_len(n_batches)) {
    eps <- explore[1L] + (explore[2L] - explore[1L]) * (b - 1) / max(1, n_batches - 1)
    behave <- if (is.null(q)) matrix(d_idx, N, S) else .pex_rl_greedy(q, d_idx, learning = TRUE)
    n <- min(batch, episodes - done)
    got <- .pex_rl_simulate(n, behave, eps, sim)
    cnt <- cnt + got$cnt
    tr <- tr + got$tr
    done <- done + n
    q <- .pex_rl_solve(cnt, tr, nmb, nmb0, sim, d_idx)
    curve[b, ] <- list(done, value(.pex_rl_greedy(q, d_idx, learning = FALSE)))
  }
  pol <- .pex_rl_greedy(q, d_idx, learning = FALSE)
  learned <- .pex_mdp_evaluate(rw, m0, t(pol), states)
  mdp <- .pex_mdp_solve(rw, wtp, rep(TRUE, S), d_idx)
  best <- .pex_mdp_evaluate(rw, m0, mdp$choice, states)
  fixed <- lapply(seq_len(A), \(a) .pex_mdp_evaluate(rw, m0, matrix(a, S, N), states))
  values <- data.frame(option = c("Learned policy", "Best policy", st$strategies),
                       cost = c(learned$cost, best$cost, vapply(fixed, `[[`, 0, "cost")),
                       qaly = c(learned$qaly, best$qaly, vapply(fixed, `[[`, 0, "qaly")))
  values$nmb <- wtp * values$qaly - values$cost
  # A learned choice agrees where it is as good as the best one, weighted by
  # the people who meet it under the best policy.
  living <- !prep$dead
  good <- matrix(FALSE, N, S)
  for (t in seq_len(N)) {
    qt <- matrix(mdp$q[t, , ], S, A)
    top <- apply(qt, 1L, max)
    good[t, ] <- qt[cbind(seq_len(S), pol[t, ])] >= top - 1e-9 * pmax(1, abs(top))
  }
  occ <- best$trace[seq_len(N), living, drop = FALSE]
  agreement <- if (sum(occ) > 0) sum(occ * good[, living, drop = FALSE]) / sum(occ) else 1
  visits <- matrix(vapply(seq_len(N), \(t) rowSums(matrix(cnt[t, ], S, A)), numeric(S)), S, N)
  map <- matrix(st$strategies[t(pol)], S, N, dimnames = list(states, NULL))[living, , drop = FALSE]
  policy <- data.frame(state = rep(states[living], N), cycle = rep(seq_len(N), each = sum(living)),
                       time = rep(.pex_mdp_times(prep), each = sum(living)),
                       strategy = as.vector(map),
                       people = as.vector(visits[living, , drop = FALSE]))
  structure(list(policy = policy, map = map, values = values, curve = curve,
                 regret = values$nmb[2L] - values$nmb[1L], agreement = agreement, wtp = wtp,
                 strategies = st$strategies, default = st$default, start = st$start,
                 episodes = episodes, batch = batch, explore = explore,
                 cycle_length = prep$h, check = .pex_mdp_check(st, fixed),
                 choice = matrix(t(pol), S, N, dimnames = list(states, NULL)), seed = seed),
            class = "pex_rl")
}

# A whole number argument from `lo` to `hi`.
.pex_policy_whole <- function(x, arg, lo, hi, fn) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x != round(x) || x < lo ||
      x > hi) {
    stop(fn, "(): '", arg, "' must be a whole number from ", format(lo, big.mark = ","),
         " to ", format(hi, big.mark = ",", scientific = FALSE), ".", call. = FALSE)
  }
  as.integer(x)
}

# What is seen (pex_pomdp()): a matrix per strategy of states by
# observations, with the observations of all of them, and dead states left
# out seen as themselves.
.pex_policy_observe <- function(observe, states, dead, strategies, all_strategies, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  one <- function(x, what) {
    if (is.data.frame(x)) {
      if (!"state" %in% names(x)) refuse(what, " needs a column 'state' naming the states.")
      rn <- as.character(x$state)
      x <- x[setdiff(names(x), "state")]
      if (length(x) == 0L || !all(vapply(x, is.numeric, NA))) {
        refuse("the chances in ", what, " must be numbers.")
      }
      x <- as.matrix(x)
      rownames(x) <- rn
    }
    if (!is.matrix(x) || !is.numeric(x) || ncol(x) == 0L) {
      refuse(what, " must be a matrix with a row per state and a column per observation.")
    }
    rn <- rownames(x)
    cn <- colnames(x)
    if (is.null(rn) || anyNA(rn) || anyDuplicated(rn)) {
      refuse("the rows of ", what, " must be named by the states, each once.")
    }
    if (is.null(cn) || anyNA(cn) || !all(nzchar(cn)) || anyDuplicated(cn)) {
      refuse("the columns of ", what, " must be named by the observations, each once.")
    }
    bad <- setdiff(rn, states)
    if (length(bad) > 0L) refuse(.pex_q(bad[1L]), " in ", what, " is not one of the states.")
    miss <- setdiff(states[!dead], rn)
    if (length(miss) > 0L) {
      refuse(what, " has no row for ", .pex_and(.pex_q(miss)), ": give the chances of what ",
             "is seen in every state but the dead ones.")
    }
    if (any(!is.finite(x)) || any(x < 0) || any(x > 1)) {
      refuse("the chances in ", what, " must be numbers from 0 to 1.")
    }
    sums <- rowSums(x)
    off <- abs(sums - 1)
    if (any(off > 1e-6)) {
      refuse("the chances in the row of ", .pex_q(rn[which.max(off)]), " in ", what,
             " add up to ", format(signif(sums[which.max(off)], 6)), ", not 1.")
    }
    x / sums
  }
  mats <- if (is.list(observe) && !is.data.frame(observe)) {
    nm <- names(observe)
    if (is.null(nm) || anyNA(nm) || anyDuplicated(nm)) {
      refuse("a list 'observe' must have a matrix per strategy, named by the strategies.")
    }
    bad <- setdiff(nm, all_strategies)
    if (length(bad) > 0L) refuse(.pex_q(bad[1L]), " in 'observe' is not one of the strategies.")
    miss <- setdiff(strategies, nm)
    if (length(miss) > 0L) refuse("'observe' has no matrix for ", .pex_and(.pex_q(miss)), ".")
    lapply(strategies, \(s) one(observe[[s]], paste0("'observe' for ", .pex_q(s))))
  } else {
    rep(list(one(observe, "'observe'")), length(strategies))
  }
  auto <- unique(unlist(lapply(mats, \(m) setdiff(states[dead], rownames(m)))))
  obs <- unique(c(unlist(lapply(mats, colnames)), auto))
  full <- lapply(mats, function(m) {
    out <- matrix(0, length(states), length(obs), dimnames = list(states, obs))
    out[rownames(m), colnames(m)] <- m
    for (d in setdiff(states[dead], rownames(m))) out[d, d] <- 1
    out
  })
  names(full) <- strategies
  list(matrices = full, observations = obs)
}

# Cumulative sums of a matrix's rows, for drawing from them.
.pex_cum_rows <- function(M) M %*% upper.tri(diag(ncol(M)), diag = TRUE)

# One draw per row of a matrix of chances (or weights), from its cumulative
# sums; a draw never falls on a column without chance.
.pex_draw_rows <- function(cum) {
  K <- ncol(cum)
  pmin(K, 1L + rowSums(cum < stats::runif(nrow(cum)) * cum[, K]))
}

# Numbers of the identical rows of a matrix, the same number for the same row.
.pex_same_rows <- function(M) {
  n <- nrow(M)
  if (n <= 1L) return(seq_len(n))
  o <- do.call(order, lapply(seq_len(ncol(M)), \(j) M[, j]))
  Mo <- M[o, , drop = FALSE]
  g <- integer(n)
  g[o] <- cumsum(c(TRUE, rowSums(Mo[-1L, , drop = FALSE] != Mo[-n, , drop = FALSE]) > 0))
  g
}

# The states that observations can confuse: those that share an observation
# with another state under some strategy.
.pex_pomdp_hidden <- function(Ob) {
  h <- logical(nrow(Ob[[1L]]))
  for (O in Ob) {
    for (o in seq_len(ncol(O))) {
      gives <- O[, o] > 0
      if (sum(gives) > 1L) h <- h | gives
    }
  }
  h
}

# Beliefs on a regular grid over the confused states (`hidden`): each share a
# multiple of 1/r, for the largest r that gives at most `n` beliefs.
.pex_simplex_grid <- function(hidden, n) {
  H <- sum(hidden)
  S <- length(hidden)
  count <- function(r) choose(r + H - 1, H - 1)
  if (H < 2L || count(2L) > n) return(matrix(0, 0L, S))
  r <- 2L
  while (count(r + 1L) <= n) r <- r + 1L
  bars <- utils::combn(r + H - 1L, H - 1L)
  parts <- diff(rbind(0L, bars, r + H)) - 1L
  out <- matrix(0, ncol(parts), S)
  out[, hidden] <- t(parts) / r
  out
}

# Distinct beliefs (rows), at most `keep` of them, drawn at random.
.pex_pomdp_some <- function(B, keep) {
  B <- B[!duplicated(.pex_same_rows(round(B, 10))), , drop = FALSE]
  if (nrow(B) > keep) B <- B[sort(sample.int(nrow(B), keep)), , drop = FALSE]
  B
}

# The beliefs reached at each cycle by `paths` people from the starting
# shares, choosing at random (`sol` NULL) or by the plans of `sol`, at random
# a share `explore` of the time; at most `keep` distinct beliefs per cycle.
.pex_pomdp_reach <- function(rw, Ob, m0, sol, d_idx, explore, paths, keep) {
  N <- dim(rw[[1L]]$P)[3L]
  A <- length(rw)
  B <- matrix(m0, paths, length(m0), byrow = TRUE)
  out <- vector("list", N)
  for (t in seq_len(N)) {
    out[[t]] <- .pex_pomdp_some(B, keep)
    if (t == N) break
    if (is.null(sol)) {
      a <- sample.int(A, paths, replace = TRUE)
    } else {
      a <- .pex_pomdp_act(sol$alpha[[t]], sol$action[[t]], B, d_idx)
      rand <- stats::runif(paths) < explore
      a[rand] <- sample.int(A, sum(rand), replace = TRUE)
    }
    for (aa in unique(a)) {
      i <- which(a == aa)
      pred <- B[i, , drop = FALSE] %*% rw[[aa]]$P[, , t]
      o <- .pex_draw_rows(.pex_cum_rows(pred %*% Ob[[aa]]))
      x <- pred * t(Ob[[aa]][, o, drop = FALSE])
      B[i, ] <- x / rowSums(x)
    }
  }
  out
}

# Point-based backups from the last cycle to the first at the beliefs `sets`
# (a matrix per cycle). A plan at belief b for strategy a is a's values in the
# cycle plus, for each observation, the best plan of the next cycle at the
# belief that observation leads to; the plans that follow one strategy
# throughout are added in every cycle. Returns per cycle the plans' net
# benefit, cost and QALYs per state (states x plans), the strategy each plan
# starts with, and the next cycle's plan each continues with after each
# observation (plans x observations).
.pex_pomdp_backup <- function(rw, Ob, wtp, sets, d_idx) {
  N <- length(sets)
  S <- ncol(sets[[1L]])
  A <- length(rw)
  K <- ncol(Ob[[1L]])
  alpha <- alpha_c <- alpha_q <- action <- succ <- vector("list", N)
  nxt <- nxt_c <- nxt_q <- matrix(0, S, 1L)
  blind <- blind_c <- blind_q <- matrix(0, S, A)
  for (t in rev(seq_len(N))) {
    B <- sets[[t]]
    B <- B[!duplicated(.pex_same_rows(round(B, 12))), , drop = FALSE]
    nb <- nrow(B)
    val <- matrix(0, nb, A)
    parts <- vector("list", A)
    for (a in seq_len(A)) {
      Pa <- rw[[a]]$P[, , t]
      ca <- rw[[a]]$cost[t, ]
      qa <- rw[[a]]$qaly[t, ]
      if (t == 1L) {
        ca <- ca + rw[[a]]$start_cost
        qa <- qa + rw[[a]]$start_qaly
      }
      vc <- matrix(ca, S, nb)
      vq <- matrix(qa, S, nb)
      key <- matrix(1L, nb, K)
      for (o in seq_len(K)) {
        Oo <- Ob[[a]][, o]
        if (!any(Oo > 0)) next
        M <- Pa * rep(Oo, each = S)
        k <- max.col(B %*% (M %*% nxt), ties.method = "first")
        vc <- vc + M %*% nxt_c[, k, drop = FALSE]
        vq <- vq + M %*% nxt_q[, k, drop = FALSE]
        key[, o] <- k
      }
      val[, a] <- rowSums(B * t(wtp * vq - vc))
      parts[[a]] <- list(vc = vc, vq = vq, key = key)
      blind_c[, a] <- ca + drop(Pa %*% blind_c[, a])
      blind_q[, a] <- qa + drop(Pa %*% blind_q[, a])
    }
    best <- .pex_pomdp_best(val, d_idx)
    Vc <- Vq <- matrix(0, S, nb)
    kk <- matrix(0L, nb, K)
    for (a in seq_len(A)) {
      w <- best == a
      Vc[, w] <- parts[[a]]$vc[, w, drop = FALSE]
      Vq[, w] <- parts[[a]]$vq[, w, drop = FALSE]
      kk[w, ] <- parts[[a]]$key[w, , drop = FALSE]
    }
    keep <- !duplicated(.pex_same_rows(cbind(best, kk)))
    alpha_c[[t]] <- cbind(Vc[, keep, drop = FALSE], blind_c)
    alpha_q[[t]] <- cbind(Vq[, keep, drop = FALSE], blind_q)
    alpha[[t]] <- wtp * alpha_q[[t]] - alpha_c[[t]]
    action[[t]] <- c(best[keep], seq_len(A))
    # A plan of one strategy throughout continues with that strategy's plan.
    then <- if (t == N) rep(1L, A) else ncol(nxt) - A + seq_len(A)
    succ[[t]] <- rbind(kk[keep, , drop = FALSE], matrix(then, A, K))
    nxt <- alpha[[t]]
    nxt_c <- alpha_c[[t]]
    nxt_q <- alpha_q[[t]]
  }
  list(alpha = alpha, alpha_c = alpha_c, alpha_q = alpha_q, action = action, succ = succ)
}

# The best column of each row of `val`; `d_idx` where it is as good.
.pex_pomdp_best <- function(val, d_idx) {
  best <- max.col(val, ties.method = "first")
  top <- val[cbind(seq_len(nrow(val)), best)]
  best[top - val[, d_idx] <= 1e-9 * pmax(1, abs(top))] <- d_idx
  best
}

# The best plan at each belief (row of B); the default strategy's best plan
# where it is as good.
.pex_pomdp_plan <- function(alpha, action, B, d_idx) {
  sc <- B %*% alpha
  k <- max.col(sc, ties.method = "first")
  top <- sc[cbind(seq_len(nrow(sc)), k)]
  dcols <- which(action == d_idx)
  sd <- sc[, dcols, drop = FALSE]
  dk <- max.col(sd, ties.method = "first")
  near <- top - sd[cbind(seq_len(nrow(sd)), dk)] <= 1e-9 * pmax(1, abs(top))
  k[near] <- dcols[dk[near]]
  k
}

# The strategy of the best plan at each belief.
.pex_pomdp_act <- function(alpha, action, B, d_idx) action[.pex_pomdp_plan(alpha, action, B, d_idx)]

# The cost and QALYs per person of following the policy from the starting
# shares, as the plan chosen at the start (exact) plus the gains of the
# choices made later over the plan's own next steps: at each cycle, the best
# plan at the belief reached against the plan the last one continues with,
# never less. The gains are summed over the cohort's beliefs and their
# chances, merged when equal, while at most `cap` are distinct, then averaged
# over `simulate` people drawn from them, each with a belief and a drawn
# observation per cycle, with a standard error. While exact, the values are
# also summed directly, and `check` is the larger difference. Also the share
# of the living on each strategy per cycle and the expected trace.
.pex_pomdp_follow <- function(sol, rw, Ob, wtp, m0, d_idx, dead, simulate, cap) {
  N <- length(sol$alpha)
  S <- length(m0)
  A <- length(rw)
  K <- ncol(Ob[[1L]])
  B <- rbind(m0)
  w <- 1
  j <- .pex_pomdp_plan(sol$alpha[[1L]], sol$action[[1L]], B, d_idx)
  cost <- sum(m0 * sol$alpha_c[[1L]][, j])
  qaly <- sum(m0 * sol$alpha_q[[1L]][, j])
  direct_c <- direct_q <- 0
  exact <- TRUE
  pc <- pq <- NULL
  shares <- matrix(0, N, A)
  trace <- matrix(0, N + 1L, S)
  trace[1L, ] <- m0
  for (t in seq_len(N)) {
    a <- sol$action[[t]][j]
    alive <- if (any(dead)) 1 - rowSums(B[, dead, drop = FALSE]) else rep(1, nrow(B))
    nb <- nw <- nk <- list()
    k_next <- integer(nrow(B))
    for (aa in unique(a)) {
      i <- which(a == aa)
      Bi <- B[i, , drop = FALSE]
      shares[t, aa] <- sum(w[i] * alive[i])
      if (exact) {
        ci <- rw[[aa]]$cost[t, ]
        qi <- rw[[aa]]$qaly[t, ]
        if (t == 1L) {
          ci <- ci + rw[[aa]]$start_cost
          qi <- qi + rw[[aa]]$start_qaly
        }
        direct_c <- direct_c + sum(w[i] * drop(Bi %*% ci))
        direct_q <- direct_q + sum(w[i] * drop(Bi %*% qi))
      }
      pred <- Bi %*% rw[[aa]]$P[, , t]
      prob <- pred %*% Ob[[aa]]
      if (exact) {
        for (o in seq_len(K)) {
          ok <- prob[, o] > 0
          if (!any(ok)) next
          nb[[length(nb) + 1L]] <- pred[ok, , drop = FALSE] *
            rep(Ob[[aa]][, o], each = sum(ok)) / prob[ok, o]
          nw[[length(nw) + 1L]] <- w[i][ok] * prob[ok, o]
          nk[[length(nk) + 1L]] <- sol$succ[[t]][j[i][ok], o]
        }
      } else {
        o <- .pex_draw_rows(.pex_cum_rows(prob))
        x <- pred * t(Ob[[aa]][, o, drop = FALSE])
        B[i, ] <- x / rowSums(x)
        k_next[i] <- sol$succ[[t]][cbind(j[i], o)]
      }
    }
    if (exact) {
      B <- do.call(rbind, nb)
      w <- unlist(nw)
      k_next <- unlist(nk)
    }
    trace[t + 1L, ] <- colSums(B * w)
    if (t == N) break
    j <- .pex_pomdp_plan(sol$alpha[[t + 1L]], sol$action[[t + 1L]], B, d_idx)
    gain <- function(al) rowSums(B * t(al[, j, drop = FALSE] - al[, k_next, drop = FALSE]))
    gc <- gain(sol$alpha_c[[t + 1L]])
    gq <- gain(sol$alpha_q[[t + 1L]])
    if (exact) {
      cost <- cost + sum(w * gc)
      qaly <- qaly + sum(w * gq)
      g <- .pex_same_rows(round(B, 12))
      w <- as.vector(rowsum(w, g))
      first <- match(seq_along(w), g)
      B <- B[first, , drop = FALSE]
      j <- j[first]
      if (nrow(B) > cap) {
        pick <- sample.int(nrow(B), simulate, replace = TRUE, prob = w)
        B <- B[pick, , drop = FALSE]
        j <- j[pick]
        w <- rep(1 / simulate, simulate)
        exact <- FALSE
        pc <- pq <- numeric(simulate)
      }
    } else {
      pc <- pc + gc
      pq <- pq + gq
    }
  }
  tot <- rowSums(shares)
  shares[tot > 0, ] <- shares[tot > 0, , drop = FALSE] / tot[tot > 0]
  se <- 0
  check <- NA_real_
  if (exact) {
    check <- max(abs(direct_c - cost), abs(direct_q - qaly))
  } else {
    cost <- cost + mean(pc)
    qaly <- qaly + mean(pq)
    se <- stats::sd(wtp * pq - pc) / sqrt(simulate)
  }
  list(cost = cost, qaly = qaly, se = se, shares = shares, trace = trace, exact = exact,
       check = check)
}

# One batch of `n` people choosing by `pol` (cycles x states), at random a
# share `eps` of the time: the visits per cycle by state and strategy, and the
# moves per cycle by state, strategy and next state.
.pex_rl_simulate <- function(n, pol, eps, sim) {
  N <- sim$N
  S <- sim$S
  A <- sim$A
  cnt <- matrix(0, N, S * A)
  tr <- matrix(0, N, S * A * S)
  s <- sample.int(S, n, replace = TRUE, prob = sim$m0)
  for (t in seq_len(N)) {
    a <- pol[cbind(t, s)]
    rand <- stats::runif(n) < eps
    a[rand] <- sample.int(A, sum(rand), replace = TRUE)
    cell <- s + S * (a - 1L)
    cnt[t, ] <- tabulate(cell, S * A)
    if (t == N) break
    s2 <- s
    for (aa in unique(a)) {
      i <- which(a == aa)
      s2[i] <- .pex_draw_rows(sim$cum[[aa]][[t]][s[i], , drop = FALSE])
    }
    tr[t, ] <- tabulate(cell + S * A * (s2 - 1L), S * A * S)
    s <- s2
  }
  list(cnt = cnt, tr = tr)
}

# The learned values of each strategy in each state and cycle (cycles x
# states x strategies), backward over the counts: the cycle's net benefit plus
# the mean value of the next states seen; NA where never tried. Also the
# counts, and `same`: where a strategy has the default's net benefit in the
# cycle and next states that a chi-squared test cannot tell from the
# default's (p above 0.05), so that the two are the same choice.
.pex_rl_solve <- function(cnt, tr, nmb, nmb0, sim, d_idx) {
  N <- sim$N
  S <- sim$S
  A <- sim$A
  q <- array(NA_real_, c(N, S, A))
  n <- array(0, c(N, S, A))
  same <- array(FALSE, c(N, S, A))
  V <- numeric(S)
  for (t in rev(seq_len(N))) {
    n_sa <- matrix(cnt[t, ], S, A)
    moves <- array(tr[t, ], c(S, A, S))
    gain <- nmb[, t, ]
    if (t == 1L) gain <- gain + nmb0
    gain <- matrix(gain, A, S)
    qt <- matrix(NA_real_, S, A)
    for (a in seq_len(A)) {
      ok <- n_sa[, a] > 0
      if (!any(ok)) next
      ev <- if (t < N) drop(matrix(moves[, a, ], S, S) %*% V) / n_sa[, a] else numeric(S)
      qt[ok, a] <- gain[a, ok] + ev[ok]
    }
    for (a in setdiff(seq_len(A), d_idx)) {
      for (x in which(n_sa[, a] > 0 & n_sa[, d_idx] > 0)) {
        g <- gain[c(a, d_idx), x]
        if (abs(g[1L] - g[2L]) > 1e-12 * max(1, abs(g))) next
        same[t, x, a] <- t == N || .pex_same_moves(moves[x, a, ], moves[x, d_idx, ])
      }
    }
    q[t, , ] <- qt
    n[t, , ] <- n_sa
    V <- apply(qt, 1L, \(z) if (all(is.na(z))) 0 else max(z, na.rm = TRUE))
  }
  list(q = q, n = n, same = same)
}

# Whether two sets of counts of next states could come from the same chances:
# the chi-squared test of homogeneity, p above 0.05.
.pex_same_moves <- function(c1, c2) {
  cols <- c1 + c2 > 0
  if (sum(cols) < 2L) return(TRUE)
  obs <- rbind(c1[cols], c2[cols])
  e <- outer(rowSums(obs), colSums(obs)) / sum(obs)
  stats::pchisq(sum((obs - e)^2 / e), df = sum(cols) - 1L, lower.tail = FALSE) > 0.05
}

# The policy of the learned values (cycles x states): the best tried
# strategy; the default where it is as good, the same choice (`same`) or
# nothing was tried. While learning, a strategy not yet tried comes first.
.pex_rl_greedy <- function(q, d_idx, learning) {
  N <- dim(q$q)[1L]
  S <- dim(q$q)[2L]
  A <- dim(q$q)[3L]
  pol <- matrix(d_idx, N, S)
  for (t in seq_len(N)) {
    qt <- matrix(q$q[t, , ], S, A)
    qt[is.na(qt)] <- -Inf
    best <- max.col(qt, ties.method = "first")
    top <- qt[cbind(seq_len(S), best)]
    dq <- qt[, d_idx]
    near <- is.finite(dq) & top - dq <= 1e-9 * pmax(1, abs(top))
    alike <- matrix(q$same[t, , ], S, A)[cbind(seq_len(S), best)]
    best[near | alike | !is.finite(top)] <- d_idx
    if (learning) {
      un <- matrix(q$n[t, , ] == 0, S, A)
      some <- rowSums(un) > 0
      best[some] <- max.col(un * 1, ties.method = "first")[some]
    }
    pol[t, ] <- best
  }
  pol
}

#' @export
print.pex_pomdp <- function(x, ...) {
  cat("Best policy when the state is hidden, at a willingness to pay of ",
      format(x$wtp, big.mark = ",", scientific = FALSE), " per QALY\n(partially observable ",
      "Markov decision process: ", length(x$times), " cycles, ", length(x$strategies),
      " strategies, ", length(x$observations), " things that can be seen)\n\n", sep = "")
  v <- x$values
  print(data.frame(option = v$option, cost = round(v$cost, 2), qalys = round(v$qaly, 4),
                   net_benefit = round(v$nmb, 2)), row.names = FALSE)
  fixed <- max(v$nmb[-(1:2)])
  cat("\nSeeing the state would be worth ", format(round(v$nmb[2L] - v$nmb[1L], 2), big.mark = ","),
      " more per person; what is seen gives ", format(round(v$nmb[1L] - fixed, 2), big.mark = ","),
      " more than the best strategy followed throughout.\n", sep = "")
  cat("At the start: ", x$first, ".\n", sep = "")
  N <- length(x$times)
  at <- unique(round(seq(1, N, length.out = min(N, 6L))))
  sh <- matrix(x$shares$share, N, length(x$strategies))[at, , drop = FALSE]
  cat("Share of the living on each strategy, by cycle:\n")
  print(data.frame(cycle = at, matrix(paste0(round(100 * sh), "%"), length(at),
                                      dimnames = list(NULL, x$strategies)),
                   check.names = FALSE), row.names = FALSE)
  cat("\nThe policy was worked out at up to ", x$beliefs, " beliefs per cycle; its value is ",
      if (x$exact) "exact (every belief followed)" else
        paste0("from ", format(x$simulate, big.mark = ","), " people's beliefs (standard ",
               "error ", format(signif(v$se[1L], 2)), ")"),
      ".\nA strategy followed throughout matches the engine to ", format(signif(x$check, 2)),
      ".\n", sep = "")
  invisible(x)
}

#' @export
plot.pex_pomdp <- function(x, what = c("auto", "map", "shares"), ...) {
  what <- match.arg(what)
  if (what == "auto") what <- if (length(x$hidden) == 2L) "map" else "shares"
  cols <- .pex_pal[seq_along(x$strategies)]
  N <- length(x$times)
  h <- x$cycle_length
  starts <- (seq_len(N) - 1) * h
  if (what == "map") {
    if (length(x$hidden) != 2L) {
      stop("plot(): the map needs exactly two states that what is seen can confuse.",
           call. = FALSE)
    }
    p <- seq(0, 1, length.out = 41L)
    S <- length(x$states)
    hs <- match(x$hidden, x$states)
    B <- matrix(0, length(p), S)
    B[, hs[1L]] <- 1 - p
    B[, hs[2L]] <- p
    d_idx <- match(x$default, x$strategies)
    pick <- vapply(seq_len(N), function(t) {
      .pex_pomdp_act(x$alpha[[t]], match(x$alpha_strategy[[t]], x$strategies), B, d_idx)
    }, integer(length(p)))
    old <- graphics::par(mar = c(4.5, 4.5, 2.5, 1))
    on.exit(graphics::par(old), add = TRUE)
    graphics::plot(NA, xlim = c(0, N * h), ylim = c(0, 1), xaxs = "i", yaxs = "i", bty = "n",
                   xlab = "Years from the start (cycle start)",
                   ylab = paste0("Chance of ", x$hidden[2L], " (else ", x$hidden[1L], ")"))
    dp <- 1 / (length(p) - 1L)
    for (t in seq_len(N)) {
      graphics::rect(starts[t], pmax(0, p - dp / 2), starts[t] + h, pmin(1, p + dp / 2),
                     col = cols[pick[, t]], border = NA)
    }
    graphics::legend("top", legend = x$strategies, fill = cols, border = NA, bty = "n",
                     horiz = TRUE, inset = c(0, -0.09), xpd = TRUE, cex = 0.9)
    .pex_readout_items(function(i) {
      t <- (i - 1L) %/% length(p) + 1L
      j <- (i - 1L) %% length(p) + 1L
      paste0("Cycle ", t, ", chance of ", x$hidden[2L], " ", round(100 * p[j]), "%: ",
             x$strategies[pick[j, t]])
    }, x = rep(starts + h / 2, each = length(p)), y = rep(p, N))
  } else {
    sh <- t(matrix(x$shares$share, N, length(x$strategies)))
    old <- graphics::par(mar = c(4.5, 4.5, 2.5, 1))
    on.exit(graphics::par(old), add = TRUE)
    mids <- graphics::barplot(sh, col = cols, border = NA, space = 0.1, ylim = c(0, 1),
                              names.arg = seq_len(N), xlab = "Cycle",
                              ylab = "Share of the living on each strategy", las = 1)
    graphics::legend("top", legend = x$strategies, fill = cols, border = NA, bty = "n",
                     horiz = TRUE, inset = c(0, -0.09), xpd = TRUE, cex = 0.9)
    .pex_readout_items(function(i) {
      paste0("Cycle ", i, ": ", paste0(x$strategies, " ", round(100 * sh[, i]), "%",
                                       collapse = ", "))
    }, x = mids, y = rep(0.5, N))
  }
  invisible(x)
}

#' @export
print.pex_rl <- function(x, ...) {
  cat("Policy learned by simulation (reinforcement learning), at a willingness to pay of ",
      format(x$wtp, big.mark = ",", scientific = FALSE), " per QALY:\n",
      format(x$episodes, big.mark = ","), " people in batches of ",
      format(x$batch, big.mark = ","), ", choosing at random ", round(100 * x$explore[1L]),
      "% of the time at first and ", round(100 * x$explore[2L]), "% at the end\n\n", sep = "")
  v <- x$values
  print(data.frame(option = v$option, cost = round(v$cost, 2), qalys = round(v$qaly, 4),
                   net_benefit = round(v$nmb, 2)), row.names = FALSE)
  fixed <- max(v$nmb[-(1:2)])
  cat("\nThe learned policy gives ", format(round(x$regret, 2), big.mark = ","),
      " less net benefit per person than the best policy", sep = "")
  if (v$nmb[2L] - fixed > 1e-9 * max(1, abs(fixed)) && v$nmb[1L] >= fixed) {
    cat(" (", round(100 * (v$nmb[1L] - fixed) / (v$nmb[2L] - fixed)), "% of its gain over the ",
        "best strategy followed throughout)", sep = "")
  }
  cat(".\nIts choices are as good as the best policy's at ", round(100 * x$agreement, 1),
      "% of the decisions people meet under the best policy.\n\nIn each state:\n", sep = "")
  for (r in rownames(x$map)) cat("  ", r, ": ", .pex_mdp_runs(x$map[r, ]), "\n", sep = "")
  cat("\nA strategy followed throughout matches the engine to ", format(signif(x$check, 2)),
      ".\n", sep = "")
  invisible(x)
}

#' @export
plot.pex_rl <- function(x, what = c("learning", "policy"), ...) {
  what <- match.arg(what)
  if (what == "policy") return(invisible(.pex_policy_map(x$map, x$strategies, x$cycle_length)))
  v <- x$values
  fixed <- max(v$nmb[-(1:2)])
  y <- c(x$curve$nmb, v$nmb[2L], fixed)
  old <- graphics::par(mar = c(4.5, 5, 2.5, 1))
  on.exit(graphics::par(old), add = TRUE)
  graphics::plot(x$curve$episodes, x$curve$nmb, type = "o", pch = 16, col = .pex_pal[1L],
                 lwd = 2, ylim = range(y), xlab = "People simulated",
                 ylab = "Net benefit per person", las = 1, bty = "n")
  graphics::abline(h = v$nmb[2L], lty = 2, col = .pex_pal[2L], lwd = 2)
  graphics::abline(h = fixed, lty = 3, col = "grey40", lwd = 2)
  graphics::legend("top", horiz = TRUE, bty = "n", inset = c(0, -0.09), xpd = TRUE, cex = 0.9,
                   legend = c("Learned policy", v$option[2L], "Best strategy throughout"),
                   col = c(.pex_pal[1:2], "grey40"), lty = c(1, 2, 3), lwd = 2)
  .pex_readout_items(function(i) {
    paste0(format(x$curve$episodes[i], big.mark = ","), " people: net benefit ",
           format(round(x$curve$nmb[i], 2), big.mark = ","))
  }, x = x$curve$episodes, y = x$curve$nmb)
  invisible(x)
}

# The chances of what is seen typed as CSV in the app: a column `state` (the
# first) and a column per observation.
.pex_read_observe_csv <- function(text) {
  d <- tryCatch(utils::read.csv(text = text %||% "", check.names = FALSE, strip.white = TRUE,
                                stringsAsFactors = FALSE),
                error = function(e) NULL)
  if (!is.data.frame(d) || ncol(d) < 2L || nrow(d) == 0L) {
    stop("The chances of the test results could not be read: give a header row (state, then ",
         "a name for each result) and a row per state.", call. = FALSE)
  }
  names(d)[1L] <- "state"
  d
}
