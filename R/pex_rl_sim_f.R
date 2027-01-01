# Reinforcement learning on simulations (survey F08): decide() in a
# simulation's formulas, and pex_rl() learning its choices.

# A decision's option at a decision point (survey F08): `options` choices,
# numbered from 1, for the patient's observed `state`, a whole number. Outside
# pex_rl() it is `default`.
.pex_decide <- function(state, options, default = 1) {
  .pex_decide_check(state, options, default)
  default
}

.pex_decide_check <- function(state, options, default) {
  if (is.logical(state)) state <- as.numeric(state)
  if (!(is.numeric(state) && length(state) == 1L && is.finite(state) && state == round(state))) {
    stop("decide(): the state must be one whole number, such as 1 + (age >= 65).",
         call. = FALSE)
  }
  if (!(is.numeric(options) && length(options) == 1L && is.finite(options) && options >= 1 &&
        options == round(options))) {
    stop("decide(): the options must be one whole number of at least 1.", call. = FALSE)
  }
  if (!(is.numeric(default) && length(default) == 1L && default %in% seq_len(options))) {
    stop("decide(): the default must be one of the options, 1 to ", options, ".",
         call. = FALSE)
  }
  invisible(state)
}

# pex_rl() on a simulation (survey F08): Monte Carlo control over the
# decisions of decide(), each strategy learning its own. Patients run in
# batches, each batch a base-case run with its own seed; a decision is taken
# at random with the batch's chance of exploring, else the option with the
# best mean net benefit so far in its strategy and state (ties to the
# default). Each decision's return is its patient's net benefit, whose part
# before the decision no option changes. Exploration uses numbers of its own,
# so the simulation's random numbers are those of an ordinary run. The
# learned policy is then checked with `check` new patients: in each strategy
# and state, each other option is tried with the same patients and random
# numbers, and one whose paired gain in net benefit per patient is more than
# twice its standard error replaces the learned option (patient-level net
# benefit varies widely, so the means learned can mislead); the policy so
# checked is compared with each option taken always, the same random numbers
# again.
.pex_rl_sim <- function(model, wtp, episodes, batch, explore, seed, check) {
  fn <- "pex_rl"
  .pex_stop_on_errors(.pex_check_structure(model))
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop(fn, "(): 'wtp' must be one number of at least 0.", call. = FALSE)
  }
  episodes <- .pex_policy_whole(episodes, "episodes", 1, 1e8, fn)
  batch <- .pex_policy_whole(batch, "batch", 1, episodes, fn)
  check <- .pex_policy_whole(check %||% batch, "check", 1, 1e8, fn)
  if (!is.numeric(explore) || !length(explore) %in% 1:2 || any(!is.finite(explore)) ||
      any(explore < 0 | explore > 1)) {
    stop(fn, "(): 'explore' must be one or two chances from 0 to 1.", call. = FALSE)
  }
  explore <- rep_len(explore, 2L)
  .pex_check_seed(seed, fn)
  prep <- .pex_des_prepare(model)
  if (!isTRUE(prep$decides)) {
    stop(fn, "(): the simulation makes no decision: write decide(state, options) in a ",
         "reaction's formula, such as decide(1 + progressed, 2).", call. = FALSE)
  }
  pm <- rbind(.pex_base_values(model))
  # What has been learned: each strategy and state's options' sums of
  # returns and counts, and the options they have.
  learned <- new.env(parent = emptyenv())
  pick <- function(key, options, default) {
    q <- learned[[key]]
    if (is.null(q) || length(q$n) != options) return(default)
    mean_q <- ifelse(q$n > 0, q$sum / pmax(q$n, 1), -Inf)
    best <- which(mean_q == max(mean_q))
    if (default %in% best) default else best[1L]
  }
  # The agent for one run: `mode` "learn" (explore with chance `eps`), a
  # policy (options named by strategy and state, others the default) or an
  # option taken always; `u` its own uniform numbers.
  agent <- function(mode, eps = 0, u = numeric(0)) {
    # Each decision logged in vectors that double when full.
    seen <- new.env(parent = emptyenv())
    seen$k <- 0L
    seen$n <- 0L
    seen$patient <- integer(1024L)
    seen$strategy <- character(1024L)
    seen$key <- character(1024L)
    seen$option <- integer(1024L)
    seen$options <- integer(1024L)
    decide <- function(state, options, default = 1) {
      state <- .pex_decide_check(state, options, default)
      env <- parent.frame()
      i <- as.integer(get("i", envir = env, inherits = TRUE))
      arm <- as.character(get("arm", envir = env, inherits = TRUE))
      key <- paste(arm, state, sep = "\r")
      option <- if (is.numeric(mode) && is.null(names(mode))) {
        min(mode, options)
      } else if (is.numeric(mode)) {
        if (is.na(mode[key])) default else min(mode[[key]], options)
      } else if (identical(mode, "learn")) {
        seen$k <- seen$k + 2L
        if (seen$k > length(u)) {
          # More numbers of its own, R's random state kept for the patients.
          keep <- .pex_keep_random()
          set.seed(length(u) + 7L)
          u <<- c(u, stats::runif(length(u) + 64L))
          keep()
        }
        if (u[seen$k - 1L] < eps) as.integer(ceiling(u[seen$k] * options)) else
          pick(key, options, default)
      } else {
        pick(key, options, default)
      }
      option <- max(1L, as.integer(option))
      n <- seen$n + 1L
      seen$n <- n
      if (n > length(seen$patient)) {
        for (v in c("patient", "strategy", "key", "option", "options")) {
          x <- seen[[v]]
          length(x) <- 2L * length(x)
          seen[[v]] <- x
        }
      }
      seen$patient[n] <- i
      seen$strategy[n] <- arm
      seen$key[n] <- key
      seen$option[n] <- option
      seen$options[n] <- as.integer(options)
      option
    }
    list(decide = decide, seen = seen)
  }
  # The decisions of a run, in order.
  decisions <- function(a) {
    n <- a$seen$n
    list(patient = a$seen$patient[seq_len(n)], strategy = a$seen$strategy[seq_len(n)],
         key = a$seen$key[seq_len(n)], option = a$seen$option[seq_len(n)],
         options = a$seen$options[seq_len(n)])
  }
  run <- function(a, patients, run_seed) {
    p <- prep
    p$agent <- a$decide
    p$patients <- as.integer(patients)
    p$seed <- as.integer(run_seed)
    res <- .pex_des_engine(p, pm, keep_patients = TRUE)
    pt <- res$patients
    pt$nmb <- wtp * pt$qaly - pt$cost
    pt
  }
  restore <- .pex_keep_random()
  on.exit(restore(), add = TRUE)
  n_batch <- ceiling(episodes / batch)
  eps <- if (n_batch == 1L) explore[1L] else seq(explore[1L], explore[2L], length.out = n_batch)
  curve <- numeric(n_batch)
  base_seed <- as.integer(model$settings$simulation_seed %||% 1L)
  for (b in seq_len(n_batch)) {
    patients <- min(batch, episodes - (b - 1L) * batch)
    # Each batch's seed within R's integers, the same as before for seeds up
    # to 2147 (the product was not reduced, so larger seeds stopped, D417).
    set.seed(((seed * 1000003) %% 2147483647 + b) %% 2147483647)
    u <- stats::runif(4L * patients + 64L)
    a <- agent("learn", eps[b], u)
    pt <- run(a, patients, base_seed + b)
    curve[b] <- mean(pt$nmb)
    lg <- decisions(a)
    if (length(lg$key) == 0L) next
    ret <- pt$nmb[match(paste(lg$strategy, lg$patient), paste(pt$strategy, pt$patient))]
    for (k in unique(lg$key)) {
      w <- which(lg$key == k)
      K <- lg$options[w[1L]]
      q <- learned[[k]] %||% list(sum = numeric(K), n = numeric(K))
      if (any(lg$options[w] != K) || length(q$n) != K) {
        stop(fn, "(): decide() gives a different number of options for the same state; give ",
             "each decision a state of its own.", call. = FALSE)
      }
      q$sum <- q$sum + vapply(seq_len(K), \(o) sum(ret[w][lg$option[w] == o]), numeric(1))
      q$n <- q$n + tabulate(lg$option[w], K)
      learned[[k]] <- q
    }
  }
  keys <- sort(ls(learned, all.names = TRUE))
  if (length(keys) == 0L) {
    stop(fn, "(): no patient met a decision: decide() is in reactions to events that did not ",
         "happen.", call. = FALSE)
  }
  parts <- strsplit(keys, "\r", fixed = TRUE)
  options_of <- vapply(keys, \(k) length(learned[[k]]$n), integer(1))
  learned_option <- vapply(keys, \(k) pick(k, options_of[[k]], 1L), integer(1))
  # The check, decision by decision, with new patients and the same random
  # numbers for each option tried.
  check_seed <- base_seed + n_batch + 1L
  strategy_of <- vapply(parts, `[`, "", 1L)
  map <- learned_option
  base_pt <- run(agent(map), check, check_seed)
  checked_gain <- stats::setNames(numeric(length(keys)), keys)
  for (k in keys) {
    own <- base_pt$strategy == strategy_of[match(k, keys)]
    best <- NULL
    for (a in setdiff(seq_len(options_of[[k]]), map[[k]])) {
      trial <- map
      trial[[k]] <- a
      pt <- run(agent(trial), check, check_seed)
      d <- pt$nmb[own] - base_pt$nmb[own][match(pt$patient[own], base_pt$patient[own])]
      se <- if (length(d) > 1L) stats::sd(d) / sqrt(length(d)) else Inf
      if (mean(d) > 2 * se && mean(d) > (best$gain %||% 0)) best <- list(option = a, gain = mean(d))
    }
    if (!is.null(best)) {
      map[[k]] <- best$option
      checked_gain[[k]] <- best$gain
      base_pt <- run(agent(map), check, check_seed)
    }
  }
  policy <- data.frame(
    strategy = strategy_of,
    state = as.numeric(vapply(parts, `[`, "", 2L)),
    option = unname(map), learned = unname(learned_option),
    met = vapply(keys, \(k) sum(learned[[k]]$n), numeric(1), USE.NAMES = FALSE))
  policy$means <- vapply(keys, function(k) {
    q <- learned[[k]]
    paste(ifelse(q$n > 0, format(round(q$sum / pmax(q$n, 1), 2), nsmall = 2, trim = TRUE),
                 "-"), collapse = " | ")
  }, "", USE.NAMES = FALSE)
  policy <- policy[order(policy$strategy, policy$state), , drop = FALSE]
  rownames(policy) <- NULL
  # The policy checked against simulated outcomes: new patients, the same
  # random numbers for the learned policy and each option taken always.
  K <- max(options_of)
  arms <- c("Learned policy", paste("Always option", seq_len(K)))
  rows <- lapply(seq_along(arms), function(j) {
    pt <- if (j == 1L) base_pt else run(agent(j - 1L), check, check_seed)
    stats::aggregate(cbind(cost, qaly, nmb) ~ strategy, data = pt, FUN = mean)
  })
  cmp <- do.call(rbind, lapply(seq_along(arms), function(j) cbind(policy = arms[j], rows[[j]])))
  cmp <- cmp[order(match(cmp$strategy, prep$strategies), match(cmp$policy, arms)), ]
  rownames(cmp) <- NULL
  best_fixed <- c(tapply(cmp$nmb[cmp$policy != arms[1L]], cmp$strategy[cmp$policy != arms[1L]],
                         max))
  learned_nmb <- stats::setNames(cmp$nmb[cmp$policy == arms[1L]],
                                 cmp$strategy[cmp$policy == arms[1L]])
  gain <- learned_nmb - best_fixed[names(learned_nmb)]
  table <- do.call(rbind, lapply(split(policy, policy$strategy), function(p) {
    data.frame(name = paste0("policy_", .pex_rl_sim_name(p$strategy[1L])), x = p$state,
               y = p$option, by = NA_real_)
  }))
  rownames(table) <- NULL
  structure(list(policy = policy, check = cmp, gain = gain, curve = curve, table = table,
                 wtp = wtp, episodes = episodes, batch = batch, check_patients = check,
                 seed = seed), class = "pex_rl_sim")
}

# A strategy's name as part of a table's name.
.pex_rl_sim_name <- function(x) {
  x <- gsub("[^A-Za-z0-9_]+", "_", x)
  if (!grepl("^[A-Za-z]", x)) x <- paste0("s_", x)
  x
}

#' @export
print.pex_rl_sim <- function(x, ...) {
  cat("Decisions of a simulation learned by reinforcement learning (survey F08)\n")
  cat(format(x$episodes, big.mark = ","), " patients in batches of ",
      format(x$batch, big.mark = ","), ", willingness to pay ", format(x$wtp, big.mark = ","),
      "\n\n", sep = "")
  cat("Policy (each option's mean net benefit per patient, in order):\n")
  print(x$policy, row.names = FALSE)
  cat("\nChecked with ", format(x$check_patients, big.mark = ","),
      " new patients, the same random numbers for each:\n", sep = "")
  print(format(x$check, digits = 6), row.names = FALSE)
  cat("\nNet benefit per patient of the learned policy over the best option taken always:\n")
  print(round(x$gain, 2))
  invisible(x)
}

#' @export
plot.pex_rl_sim <- function(x, ...) {
  b <- seq_along(x$curve)
  graphics::plot(b * x$batch, x$curve, type = "b", pch = 16, col = .pex_palette()[1L],
                 xlab = "Patients simulated", ylab = "Net benefit per patient (all strategies)",
                 main = "Learning curve", ...)
  invisible(x)
}
