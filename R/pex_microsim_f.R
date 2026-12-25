# A Markov model run person by person (D292).

#' Run a Markov model person by person
#'
#' Runs a Markov model as a microsimulation (D292): each of `n` people starts
#' in a state drawn from the starting shares and moves each cycle by a draw
#' from their own state's row of transition probabilities. Formulas see each
#' person's own `cycle_in_state` and `time_in_state`, so a risk that changes
#' with the time spent in a state needs no tunnel states and no limit on the
#' cycles tracked. Costs, QALYs and life years count as in [pex_run()], with
#' the start, end or trapezoid correction and the model's discounting, and
#' each strategy's mean comes with its Monte Carlo standard error.
#'
#' Transitions given as rates, Simpson's rule, the general population's
#' floor on death and utilities that fall with age are not run person by
#' person: the function refuses them.
#'
#' @param model A Markov model with transition probabilities.
#' @param n The number of people.
#' @param seed The seed of the draws; the same seed gives the same people.
#'
#' @return A list of class `pex_microsim` with `summary` (each strategy's
#'   mean `cost`, `qaly` and `ly`, discounted and not, and the standard
#'   errors `cost_se`, `qaly_se`) and `people` (each person's totals).
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' ms <- pex_microsim(pex_example("hiv"), n = 2000)
#' ms$summary
pex_microsim <- function(model, n = 1000L, seed = 1L) {
  fn <- "pex_microsim"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  s <- model$settings
  if (model$type != "markov") refuse("the model must be a Markov model.")
  if (identical(s$transitions, "rates")) {
    refuse("transitions given as rates are not run person by person.")
  }
  if (!s$correction %in% c("start", "end", "trapezoid")) {
    refuse("use the start, end or trapezoid correction.")
  }
  if (!is.na(s$mortality_table %||% NA) || !is.na(s$utility_norms %||% NA)) {
    refuse("the general population's floor on death and utility norms are not run ",
           "person by person.")
  }
  if (!is.numeric(n) || length(n) != 1L || n < 1 || n != round(n)) {
    refuse("'n' must be a whole number of people.")
  }
  n <- as.integer(n)
  base <- pex_run(model)
  prep <- .pex_prepare(model)
  S <- prep$S
  h <- prep$h
  N <- prep$N
  cats <- prep$cats
  n_cat <- length(cats)
  w <- switch(s$correction, start = c(1, 0), end = c(0, 1), trapezoid = c(0.5, 0.5))
  df_c <- .pex_discount_factors(prep$r_c, prep$disc_times, prep$disc_after, prep$r_c_after)
  df_e <- .pex_discount_factors(prep$r_e, prep$disc_times, prep$disc_after, prep$r_e_after)
  pars <- stats::setNames(model$parameters$value, model$parameters$name)
  # The draws use their own seed and leave the session's random numbers as they were.
  if (exists(".Random.seed", envir = globalenv())) {
    old <- get(".Random.seed", envir = globalenv())
    on.exit(assign(".Random.seed", old, envir = globalenv()))
  } else {
    on.exit(rm(".Random.seed", envir = globalenv()))
  }
  set.seed(seed)
  people <- list()
  for (k in seq_along(prep$strat)) {
    st <- prep$strat[[k]]
    env <- new.env(parent = prep$sandbox)
    for (p in prep$par_names) assign(p, unname(pars[[p]]), envir = env)
    for (p in names(prep$par_scale)) assign(p, unname(pars[[p]]) * prep$par_scale[[p]], envir = env)
    assign("cycle_length", h, envir = env)
    for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
    state <- sample.int(S, n, replace = TRUE, prob = base$trace[[st$name]][1L, ])
    cis <- rep(1, n)
    cost_u <- cost_d <- matrix(0, n, n_cat)
    qaly_u <- qaly_d <- ly_u <- ly_d <- numeric(n)
    values <- function(v) {
      V <- matrix(0, n, S)
      for (cl in st$sv[[v]]) V[, cl$j] <- .pex_eval(cl$expr, env, n, cl$where)
      V
    }
    calcs <- function() {
      for (i in prep$calc_order) {
        assign(prep$calc_names[i], .pex_eval(prep$calc_expr[[i]], env, n, prep$calc_where[i]),
               envir = env)
      }
    }
    # Values counted once at the start (D98), as in the cohort.
    if (isTRUE(st$has_bv)) {
      assign("cycle", 1L, envir = env)
      assign("time", 0, envir = env)
      assign("cycle_in_state", cis, envir = env)
      assign("time_in_state", 0 * cis, envir = env)
      calcs()
      for (v in seq_along(st$bv)) {
        V <- matrix(0, n, S)
        for (cl in st$bv[[v]]) V[, cl$j] <- .pex_eval(cl$expr, env, n, cl$where)
        got <- V[cbind(seq_len(n), state)]
        if (v == 1L) {
          qaly_u <- qaly_u + got
          qaly_d <- qaly_d + got
        } else if (v - 1L <= n_cat) {
          cost_u[, v - 1L] <- cost_u[, v - 1L] + got
          cost_d[, v - 1L] <- cost_d[, v - 1L] + got
        }
      }
    }
    alive <- !prep$dead
    for (t in seq_len(N)) {
      assign("cycle", t, envir = env)
      assign("time", (t - 1) * h, envir = env)
      assign("cycle_in_state", cis, envir = env)
      assign("time_in_state", (cis - 1) * h, envir = env)
      calcs()
      P <- matrix(0, n, S)
      comp <- list()
      for (cl in st$cells) {
        rows <- which(state == cl$i)
        if (!length(rows)) next
        if (cl$comp) {
          comp[[length(comp) + 1L]] <- cl
          next
        }
        P[rows, cl$j] <- .pex_eval(cl$expr, env, n, cl$where)[rows]
      }
      for (cl in comp) {
        rows <- which(state == cl$i)
        P[rows, cl$j] <- 1 - rowSums(P[rows, -cl$j, drop = FALSE])
      }
      if (any(P < -1e-9 | P > 1 + 1e-9)) {
        refuse("a transition probability is outside 0 to 1 in cycle ", t, " of ",
               .pex_q(st$name), ".")
      }
      cum <- P %*% upper.tri(diag(S), diag = TRUE)
      new <- pmin(1L + as.integer(rowSums(cum < stats::runif(n))), S)
      pick <- \(V, at) V[cbind(seq_len(n), at)]
      U <- values(1L)
      q_t <- (w[1L] * pick(U, state) + w[2L] * pick(U, new)) * h
      l_t <- (w[1L] * alive[state] + w[2L] * alive[new]) * h
      qaly_u <- qaly_u + q_t
      qaly_d <- qaly_d + q_t * df_e[t]
      ly_u <- ly_u + l_t
      ly_d <- ly_d + l_t * df_e[t]
      moved <- new != state
      for (c in seq_len(n_cat)) {
        V <- values(c + 1L)
        c_t <- (w[1L] * pick(V, state) + w[2L] * pick(V, new)) * prep$cat_h[c]
        if (isTRUE(st$has_entry) && any(moved)) {
          E <- matrix(0, n, S)
          for (cl in st$ev[[c + 1L]]) E[, cl$j] <- .pex_eval(cl$expr, env, n, cl$where)
          c_t <- c_t + moved * pick(E, new)
        }
        cost_u[, c] <- cost_u[, c] + c_t
        cost_d[, c] <- cost_d[, c] + c_t * df_c[t]
      }
      if (isTRUE(st$has_entry) && any(moved)) {
        E <- matrix(0, n, S)
        for (cl in st$ev[[1L]]) E[, cl$j] <- .pex_eval(cl$expr, env, n, cl$where)
        qaly_u <- qaly_u + moved * pick(E, new)
        qaly_d <- qaly_d + moved * pick(E, new) * df_e[t]
      }
      cis <- ifelse(moved, 1, cis + 1)
      state <- new
    }
    people[[st$name]] <- data.frame(
      strategy = st$name, person = seq_len(n),
      cost = drop(cost_d %*% prep$cat_w), qaly = qaly_d, ly = ly_d,
      cost_undisc = drop(cost_u %*% prep$cat_w), qaly_undisc = qaly_u, ly_undisc = ly_u)
  }
  everyone <- do.call(rbind, unname(people))
  summ <- do.call(rbind, lapply(people, function(d) {
    data.frame(strategy = d$strategy[1L], cost = mean(d$cost), qaly = mean(d$qaly),
               ly = mean(d$ly), cost_undisc = mean(d$cost_undisc),
               qaly_undisc = mean(d$qaly_undisc), ly_undisc = mean(d$ly_undisc),
               cost_se = stats::sd(d$cost) / sqrt(n), qaly_se = stats::sd(d$qaly) / sqrt(n))
  }))
  rownames(summ) <- NULL
  structure(list(summary = summ, people = everyone, n = n, seed = seed, model = model),
            class = "pex_microsim")
}

#' @export
print.pex_microsim <- function(x, ...) {
  cat("Microsimulation of", x$n, "people per strategy (seed", x$seed, ")\n")
  print(x$summary, row.names = FALSE)
  invisible(x)
}
