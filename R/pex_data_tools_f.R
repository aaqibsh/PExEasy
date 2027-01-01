# Transitions from patient records and forecasts (items 192, 193, 194) ----------------

# A name made of a text for parameters and calculations: letters, digits and
# underscores, starting with a letter.
.pex_safe_id <- function(x) {
  x <- gsub("[^A-Za-z0-9_]+", "_", x)
  x <- gsub("^_+|_+$", "", x)
  ifelse(grepl("^[A-Za-z]", x), x, paste0("s", x))
}

# Parameters, calculations and correlations added to a model, refused when a
# name is taken by another kind of row or by a table.
.pex_add_rows <- function(model, params = NULL, calcs = NULL, fn) {
  x <- unclass(model)
  new <- c(params$name, calcs$name)
  if (anyDuplicated(new) > 0L) {
    stop(fn, "(): the names made would repeat ", .pex_q(new[duplicated(new)][1L]),
         "; rename the states or covariates.", call. = FALSE)
  }
  taken <- c(if (!is.null(params)) c(x$calculations$name, unique(x$tables$name)),
             if (!is.null(calcs)) c(x$parameters$name, unique(x$tables$name)))
  clash <- intersect(new, setdiff(taken, new))
  if (length(clash) > 0L) {
    stop(fn, "(): ", .pex_q(clash[1L]), " is already a name in the model.", call. = FALSE)
  }
  if (!is.null(params)) {
    p <- .pex_df(params, "parameters")
    x$parameters <- rbind(x$parameters[!x$parameters$name %in% p$name, , drop = FALSE], p)
  }
  if (!is.null(calcs)) {
    cl <- .pex_df(calcs, "calculations")
    x$calculations <- rbind(x$calculations[!x$calculations$name %in% cl$name, , drop = FALSE],
                            cl)
  }
  x
}

# Rows of transitions for `from` states replaced, in the strategies `strategies`.
.pex_replace_transitions <- function(x, strategies, from, rows) {
  tr <- x$transitions
  keep <- !(tr$strategy %in% strategies & tr$from %in% from)
  x$transitions <- rbind(tr[keep, , drop = FALSE], .pex_df(rows, "transitions"))
  x
}

#' Transition counts from patient records
#'
#' Counts the moves between health states at consecutive visits of each
#' patient (item 192): the patient's state at one visit and at the next. The
#' counts give the transition probabilities over the time between visits,
#' and, as the counts of a Dirichlet distribution, their uncertainty
#' (Briggs, Claxton and Sculpher 2006, chapter 4); [pex_add_transition_counts()]
#' writes both into a model.
#'
#' @param data A data frame with a row per patient visit.
#' @param id,time,state The names of its columns of the patient, the time of
#'   the visit and the state then.
#' @param states The states, in order; by default those in the data.
#'
#' @return An object of class `pex_transition_counts`: `counts` (a matrix,
#'   from states in rows, to states in columns), `probabilities` (each row
#'   divided by its total), `n` (moves from each state) and `interval`, the
#'   median time between consecutive visits, which should match the model's
#'   cycle length.
#' @references Briggs A, Claxton K, Sculpher M. Decision modelling for health
#'   economic evaluation. Oxford University Press; 2006.
#' @seealso [pex_add_transition_counts()]
#' @export
#'
#' @examples
#' visits <- data.frame(id = rep(1:4, each = 3), year = rep(0:2, 4),
#'                      state = c("Well", "Well", "Sick", "Well", "Sick", "Dead",
#'                                "Well", "Well", "Well", "Sick", "Sick", "Dead"))
#' pex_transition_counts(visits, "id", "year", "state")
pex_transition_counts <- function(data, id, time, state, states = NULL) {
  fn <- "pex_transition_counts"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  for (col in c(id, time, state)) {
    if (!(is.character(col) && length(col) == 1L && col %in% names(data))) {
      stop(fn, "(): 'data' has no column ", .pex_q(col), ".", call. = FALSE)
    }
  }
  d <- data[order(data[[id]], data[[time]]), , drop = FALSE]
  s <- as.character(d[[state]])
  if (anyNA(s) || anyNA(d[[time]]) || !is.numeric(d[[time]])) {
    stop(fn, "(): the states and times must not be missing, and the times must be numbers.",
         call. = FALSE)
  }
  states <- states %||% unique(s)
  if (!all(s %in% states)) {
    stop(fn, "(): the data has the state ", .pex_q(setdiff(s, states)[1L]), ", not in 'states'.",
         call. = FALSE)
  }
  same <- d[[id]][-1L] == d[[id]][-nrow(d)]
  from <- s[-nrow(d)][same]
  to <- s[-1L][same]
  gaps <- diff(d[[time]])[same]
  if (length(from) == 0L) stop(fn, "(): no patient has two visits.", call. = FALSE)
  counts <- table(factor(from, levels = states), factor(to, levels = states))
  counts <- matrix(as.numeric(counts), length(states), dimnames = list(from = states,
                                                                       to = states))
  n <- rowSums(counts)
  probs <- counts / ifelse(n > 0, n, NA_real_)
  structure(list(counts = counts, probabilities = probs, n = n,
                 interval = stats::median(gaps)), class = "pex_transition_counts")
}

#' @export
print.pex_transition_counts <- function(x, ...) {
  cat("Moves between visits (from rows to columns); median time between visits",
      format(signif(x$interval, 4)), "\n")
  print(x$counts)
  cat("\nProbabilities:\n")
  print(round(x$probabilities, 4))
  invisible(x)
}

#' Transition probabilities and their Dirichlet uncertainty in a model
#'
#' Writes counts of moves between states into a Markov model (item 192): for
#' each state with moves, a parameter of each move's probability with a
#' Dirichlet distribution of the counts for the PSA (D183), and the
#' transitions of the chosen strategies from that state set to those
#' parameters. Moves never seen have probability 0 unless a prior adds to
#' every count; a state left in one way only moves that way with
#' probability 1, and a state no one left, such as death, keeps everyone
#' unless the model already has its transitions.
#'
#' @param model A Markov model whose states are those of the counts.
#' @param counts The result of [pex_transition_counts()], or a matrix of counts
#'   with the states as row and column names.
#' @param strategies The strategies whose transitions are set; by default
#'   all.
#' @param prior A number added to every count of a state that has moves, such
#'   as 1 for a uniform prior; 0 by default.
#'
#' @return The model with the parameters (named `p_<from>_<to>`), the
#'   Dirichlet groups (`from_<from>`) and the transitions.
#' @seealso [pex_transition_counts()]
#' @export
#'
#' @examples
#' visits <- data.frame(
#'   id = rep(1:4, each = 3), year = rep(0:2, 4),
#'   state = c("Healthy", "Healthy", "Sick", "Healthy", "Sick", "Dead",
#'             "Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"))
#' tc <- pex_transition_counts(visits, "id", "year", "state")
#' m <- pex_model(states = data.frame(name = c("Healthy", "Sick", "Dead"),
#'                                    dead = c(FALSE, FALSE, TRUE)),
#'                strategies = "Usual care")
#' m <- pex_add_transition_counts(m, tc, prior = 1)
#' m$dirichlet
pex_add_transition_counts <- function(model, counts, strategies = NULL, prior = 0) {
  fn <- "pex_add_transition_counts"
  model <- .pex_read_model(model, fn)
  if (!identical(model$type, "markov")) {
    stop(fn, "(): 'model' must be a Markov model.", call. = FALSE)
  }
  cm <- if (inherits(counts, "pex_transition_counts")) counts$counts else counts
  if (!is.matrix(cm) || !is.numeric(cm) || nrow(cm) != ncol(cm) || is.null(rownames(cm)) ||
      !identical(rownames(cm), colnames(cm)) || any(!is.finite(cm) | cm < 0)) {
    stop(fn, "(): 'counts' must be a square matrix of counts named by state.", call. = FALSE)
  }
  if (!(is.numeric(prior) && length(prior) == 1L && is.finite(prior) && prior >= 0)) {
    stop(fn, "(): 'prior' must be a number of 0 or more.", call. = FALSE)
  }
  states <- rownames(cm)
  unknown <- setdiff(states, model$states$name)
  if (length(unknown) > 0L) {
    stop(fn, "(): the model has no state ", .pex_q(unknown[1L]), ".", call. = FALSE)
  }
  all_strategies <- model$strategies$name
  strategies <- strategies %||% all_strategies
  if (!all(strategies %in% all_strategies)) {
    stop(fn, "(): 'strategies' must name strategies of the model.", call. = FALSE)
  }
  ids <- .pex_safe_id(states)
  params <- list()
  groups <- list()
  rows <- list()
  from_set <- character(0)
  for (i in seq_along(states)) {
    if (sum(cm[i, ]) <= 0) {
      # A state no one left, such as death, keeps everyone, unless the model
      # already has its transitions.
      for (s in strategies) {
        if (!any(model$transitions$strategy == s & model$transitions$from == states[i])) {
          rows[[length(rows) + 1L]] <- data.frame(strategy = s, from = states[i],
                                                  to = states[i], expression = "1",
                                                  stringsAsFactors = FALSE)
        }
      }
      next
    }
    w <- cm[i, ] + prior
    to <- which(w > 0)
    from_set <- c(from_set, states[i])
    if (length(to) == 1L) {
      exprs <- "1"
    } else {
      nm <- paste0("p_", ids[i], "_", ids[to])
      params[[length(params) + 1L]] <- data.frame(
        name = nm, description = paste0("Probability of moving from ", states[i], " to ",
                                        states[to], " (", w[to], " of ", sum(w), " moves)"),
        value = unname(w[to] / sum(w)), dist = "dirichlet",
        source = "Counts of moves between visits", stringsAsFactors = FALSE)
      groups[[length(groups) + 1L]] <- data.frame(group = paste0("from_", ids[i]),
                                                  parameter = nm, count = unname(w[to]),
                                                  stringsAsFactors = FALSE)
      exprs <- nm
    }
    for (s in strategies) {
      rows[[length(rows) + 1L]] <- data.frame(strategy = s, from = states[i],
                                              to = states[to], expression = exprs,
                                              stringsAsFactors = FALSE)
    }
  }
  if (length(rows) == 0L) stop(fn, "(): the counts have no moves.", call. = FALSE)
  params <- if (length(params)) do.call(rbind, params)
  x <- .pex_add_rows(model, params = params, fn = fn)
  if (length(groups)) {
    g <- .pex_df(do.call(rbind, groups), "dirichlet")
    x$dirichlet <- rbind(x$dirichlet[!x$dirichlet$parameter %in% g$parameter, , drop = FALSE], g)
  }
  x <- .pex_replace_transitions(x, strategies, from_set, do.call(rbind, rows))
  .pex_as_model(x)
}

# A multinomial logit's log-likelihood, gradient and information at `beta`
# (columns of X by the destinations other than the reference, flattened).
.pex_mlogit_parts <- function(beta, X, Y, w) {
  p <- ncol(X)
  K <- ncol(Y)
  B <- matrix(beta, p, K)
  eta <- X %*% B
  m <- pmax(0, apply(eta, 1L, max))
  e <- exp(eta - m)
  denom <- exp(-m) + rowSums(e)
  P <- e / denom
  ll <- sum(w * (rowSums(Y * eta) - m - log(denom)))
  grad <- as.vector(crossprod(X, w * (Y - P)))
  list(ll = ll, grad = grad, P = P)
}

#' Transitions from a multinomial logistic regression
#'
#' Fits, for each state people start an interval in, a multinomial logistic
#' regression of the state they are in at its end on their characteristics
#' (item 194), as hesim's multi-state cohort models do: the probability of
#' each destination is exp(x b_k) / (1 + sum_j exp(x b_j)), staying in the
#' same state (or the first destination seen) being the reference. The fit is
#' by maximum likelihood in base R; [pex_add_mlogit()] writes the transitions
#' into a model.
#'
#' @param data A data frame with a row per patient and interval.
#' @param from,to The names of its columns of the state at the start and at
#'   the end of each interval.
#' @param covariates The names of numeric columns that the probabilities
#'   depend on; none for probabilities alone.
#' @param weights The name of a column of weights, or `NULL`.
#'
#' @return An object of class `pex_mlogit`: `fits`, a list by starting state
#'   of `coefficients` (a matrix, destinations other than the reference in
#'   rows and the intercept and covariates in columns), `vcov`, `reference`,
#'   `n` and `loglik`; and `covariates`.
#' @seealso [pex_add_mlogit()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(from = "Well", age = runif(300, 40, 80))
#' p_sick <- plogis(-4 + 0.05 * d$age)
#' d$to <- ifelse(runif(300) < p_sick, "Sick", "Well")
#' fit <- pex_fit_mlogit(d, "from", "to", "age")
#' fit$fits$Well$coefficients
pex_fit_mlogit <- function(data, from, to, covariates = character(), weights = NULL) {
  fn <- "pex_fit_mlogit"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  cols <- c(from, to, covariates, weights)
  missing <- setdiff(cols, names(data))
  if (length(missing) > 0L) {
    stop(fn, "(): 'data' has no column ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  for (cv in c(covariates, weights)) {
    if (!is.numeric(data[[cv]]) || anyNA(data[[cv]])) {
      stop(fn, "(): column ", .pex_q(cv), " must hold numbers, none missing.", call. = FALSE)
    }
  }
  if (anyNA(data[[from]]) || anyNA(data[[to]])) {
    stop(fn, "(): the states must not be missing.", call. = FALSE)
  }
  starts <- unique(as.character(data[[from]]))
  fits <- lapply(starts, function(s) {
    d <- data[as.character(data[[from]]) == s, , drop = FALSE]
    dest <- unique(as.character(d[[to]]))
    if (length(dest) < 2L) {
      return(list(coefficients = matrix(numeric(0), 0L, length(covariates) + 1L),
                  vcov = matrix(numeric(0), 0L, 0L), reference = dest, n = nrow(d),
                  loglik = 0))
    }
    ref <- if (s %in% dest) s else dest[1L]
    others <- setdiff(dest, ref)
    X <- cbind(`(Intercept)` = 1, as.matrix(d[covariates]))
    Y <- vapply(others, \(k) as.numeric(as.character(d[[to]]) == k), numeric(nrow(d)))
    Y <- matrix(Y, nrow(d))
    w <- if (is.null(weights)) rep(1, nrow(d)) else d[[weights]]
    start <- numeric(ncol(X) * length(others))
    opt <- stats::optim(start, \(b) -.pex_mlogit_parts(b, X, Y, w)$ll,
                        \(b) -.pex_mlogit_parts(b, X, Y, w)$grad, method = "BFGS",
                        control = list(maxit = 1000L, reltol = 1e-12))
    if (opt$convergence != 0L) {
      stop(fn, "(): the fit from ", .pex_q(s), " did not converge.", call. = FALSE)
    }
    parts <- .pex_mlogit_parts(opt$par, X, Y, w)
    # The information matrix: sum of w (diag(P) - P P') kronecker x x'.
    p <- ncol(X)
    K <- length(others)
    info <- matrix(0, p * K, p * K)
    for (a in seq_len(K)) {
      for (b in seq_len(K)) {
        wab <- w * parts$P[, a] * ((a == b) - parts$P[, b])
        info[(a - 1L) * p + seq_len(p), (b - 1L) * p + seq_len(p)] <- crossprod(X, wab * X)
      }
    }
    vc <- tryCatch(solve(info), error = function(e) {
      stop(fn, "(): the fit from ", .pex_q(s), " has no standard errors: some move is too ",
           "rare or a covariate does not vary.", call. = FALSE)
    })
    coefs <- matrix(opt$par, K, p, byrow = TRUE, dimnames = list(others, colnames(X)))
    labels <- as.vector(t(outer(others, colnames(X), paste, sep = ":")))
    # The order of vcov is by destination, then coefficient, as in `labels`.
    dimnames(vc) <- list(labels, labels)
    list(coefficients = coefs, vcov = vc, reference = ref, n = nrow(d), loglik = parts$ll)
  })
  names(fits) <- starts
  structure(list(fits = fits, covariates = covariates), class = "pex_mlogit")
}

#' @export
print.pex_mlogit <- function(x, ...) {
  for (s in names(x$fits)) {
    f <- x$fits[[s]]
    cat("From ", s, " (", f$n, " intervals; reference: ", paste(f$reference, collapse = ", "),
        ")\n", sep = "")
    if (nrow(f$coefficients) > 0L) print(round(f$coefficients, 4))
    cat("\n")
  }
  invisible(x)
}

#' A multinomial logistic regression's transitions in a model
#'
#' Writes the fit of [pex_fit_mlogit()] into a Markov model (item 194): a
#' parameter of each coefficient, normally distributed with its standard
#' error and correlated with the others of its starting state by their
#' covariance for the PSA, a parameter of each covariate at the profile
#' given, a calculation of each destination's linear predictor, and the
#' transitions of the chosen strategies (the reference destination by the
#' complement, C). A destination no one starts from, such as death, keeps
#' everyone unless the model already has its transitions. The fit's interval
#' should match the model's cycle length.
#'
#' @param model A Markov model whose states include those of the fit.
#' @param fit The result of [pex_fit_mlogit()].
#' @param profile The covariates' values for the cohort, named; by default
#'   none.
#' @param strategies The strategies whose transitions are set; by default
#'   all.
#'
#' @return The model with the parameters (`b_<from>_<to>_<term>` and
#'   `x_<covariate>`), calculations (`eta_<from>_<to>`), correlations and
#'   transitions.
#' @seealso [pex_fit_mlogit()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(from = "Well", age = runif(300, 40, 80))
#' d$to <- ifelse(runif(300) < plogis(-4 + 0.05 * d$age), "Sick", "Well")
#' fit <- pex_fit_mlogit(d, "from", "to", "age")
#' m <- pex_model(states = data.frame(name = c("Well", "Sick"), dead = FALSE),
#'                strategies = "Usual care",
#'                transitions = data.frame(strategy = "Usual care", from = "Sick",
#'                                         to = "Sick", expression = "1"))
#' m <- pex_add_mlogit(m, fit, profile = c(age = 60))
#' m$transitions
pex_add_mlogit <- function(model, fit, profile = NULL, strategies = NULL) {
  fn <- "pex_add_mlogit"
  model <- .pex_read_model(model, fn)
  if (!identical(model$type, "markov")) {
    stop(fn, "(): 'model' must be a Markov model.", call. = FALSE)
  }
  if (!inherits(fit, "pex_mlogit")) {
    stop(fn, "(): 'fit' must be the result of pex_fit_mlogit().", call. = FALSE)
  }
  covs <- fit$covariates
  if (length(covs) > 0L) {
    if (!is.numeric(profile) || is.null(names(profile)) || !all(covs %in% names(profile)) ||
        any(!is.finite(profile[covs]))) {
      stop(fn, "(): 'profile' must give a number for each covariate: ",
           paste(.pex_q(covs), collapse = ", "), ".", call. = FALSE)
    }
  }
  states <- unique(c(names(fit$fits), unlist(lapply(fit$fits, function(f) {
    c(f$reference, rownames(f$coefficients))
  }))))
  unknown <- setdiff(states, model$states$name)
  if (length(unknown) > 0L) {
    stop(fn, "(): the model has no state ", .pex_q(unknown[1L]), ".", call. = FALSE)
  }
  all_strategies <- model$strategies$name
  strategies <- strategies %||% all_strategies
  if (!all(strategies %in% all_strategies)) {
    stop(fn, "(): 'strategies' must name strategies of the model.", call. = FALSE)
  }
  terms <- c("(Intercept)", covs)
  term_ids <- c("int", .pex_safe_id(covs))
  x_names <- paste0("x_", .pex_safe_id(covs))
  params <- list(if (length(covs)) {
    .pex_df(data.frame(name = x_names, description = paste("Value of", covs, "for the cohort"),
                       value = unname(profile[covs]), dist = "fixed", stringsAsFactors = FALSE),
            "parameters")
  })
  calcs <- list()
  rows <- list()
  covariances <- list()
  for (s in names(fit$fits)) {
    f <- fit$fits[[s]]
    sid <- .pex_safe_id(s)
    if (nrow(f$coefficients) == 0L) {
      for (st in strategies) {
        rows[[length(rows) + 1L]] <- data.frame(strategy = st, from = s, to = f$reference,
                                                expression = "1", stringsAsFactors = FALSE)
      }
      next
    }
    dest <- rownames(f$coefficients)
    se <- sqrt(diag(f$vcov))
    names_b <- character(0)
    etas <- character(0)
    for (k in seq_along(dest)) {
      b <- paste0("b_", sid, "_", .pex_safe_id(dest[k]), "_", term_ids)
      names_b <- c(names_b, b)
      params[[length(params) + 1L]] <- .pex_df(data.frame(
        name = b, description = paste0("Log odds ratio of ", dest[k], " against ",
                                       f$reference, " from ", s, ": ", terms),
        value = unname(f$coefficients[k, ]), dist = "normal",
        se = unname(se[(k - 1L) * length(terms) + seq_along(terms)]),
        source = "Multinomial logistic regression", stringsAsFactors = FALSE), "parameters")
      eta <- paste0("eta_", sid, "_", .pex_safe_id(dest[k]))
      etas <- c(etas, eta)
      calcs[[length(calcs) + 1L]] <- data.frame(
        name = eta, description = paste0("Linear predictor of ", dest[k], " from ", s),
        expression = paste(c(b[1L], if (length(covs)) paste(b[-1L], "*", x_names)),
                           collapse = " + "), stringsAsFactors = FALSE)
    }
    denom <- paste0("(1 + ", paste0("exp(", etas, ")", collapse = " + "), ")")
    vc <- f$vcov
    dimnames(vc) <- list(names_b, names_b)
    covariances[[length(covariances) + 1L]] <- vc
    for (st in strategies) {
      rows[[length(rows) + 1L]] <- data.frame(
        strategy = st, from = s, to = c(dest, f$reference),
        expression = c(paste0("exp(", etas, ") / ", denom), "C"), stringsAsFactors = FALSE)
    }
  }
  # A destination no one starts from, such as death, keeps everyone, unless
  # the model already has its transitions.
  for (st in strategies) {
    for (k in setdiff(states, names(fit$fits))) {
      if (!any(model$transitions$strategy == st & model$transitions$from == k)) {
        rows[[length(rows) + 1L]] <- data.frame(strategy = st, from = k, to = k,
                                                expression = "1", stringsAsFactors = FALSE)
      }
    }
  }
  params <- do.call(rbind, Filter(Negate(is.null), params))
  x <- .pex_add_rows(model, params = params,
                     calcs = if (length(calcs)) do.call(rbind, calcs), fn = fn)
  x <- .pex_replace_transitions(x, strategies, unique(do.call(rbind, rows)$from),
                                do.call(rbind, rows))
  out <- .pex_as_model(x)
  for (vc in covariances) out <- pex_set_covariance(out, vc)
  out
}

#' Forecasts for the budget impact
#'
#' Projects a number, such as the people eligible for a treatment or the
#' share taking it up, from past years into the years of a budget impact
#' analysis (item 193): by a straight line, by constant growth (a straight
#' line in the logarithm) or, for shares between 0 and 1, by a logistic
#' curve (a straight line in the log odds), each fitted by least squares,
#' with a prediction interval.
#'
#' Two methods of time series follow the recent years more than the early
#' ones (item 229), for years equally spaced and forecasts on the same
#' spacing: `"smoothing"`, Holt's exponential smoothing of a level and a
#' trend ([stats::HoltWinters()] without seasons), and `"arima"`, a linear
#' trend with autoregressive moving-average errors ([stats::arima()] with the
#' years as a regressor; with differencing, the trend is a drift). Both need
#' a series long enough to estimate them, about six years or more, and work
#' on the scale `scale`.
#'
#' @param years,values The past years and their values.
#' @param future The years to forecast.
#' @param method `"linear"`, `"growth"` (values above 0), `"logistic"`
#'   (shares strictly between 0 and 1), `"smoothing"` or `"arima"`.
#' @param level The level of the prediction interval.
#' @param scale For `"smoothing"` and `"arima"`: `"natural"`, `"log"`
#'   (values above 0) or `"logit"` (shares strictly between 0 and 1); the
#'   forecasts and their intervals are brought back from it.
#' @param order For `"arima"`: the orders of the autoregression, the
#'   differencing and the moving average, three whole numbers.
#'
#' @return A data frame with `year`, `forecast`, `lower` and `upper`.
#' @seealso [pex_budget_impact()]
#' @export
#'
#' @examples
#' pex_forecast(2019:2024, c(1200, 1260, 1310, 1390, 1450, 1500), 2025:2029)
#' pex_forecast(2020:2024, c(0.05, 0.09, 0.16, 0.24, 0.33), 2025:2027, "logistic")
#' y <- c(980, 1010, 1070, 1100, 1180, 1210, 1290, 1330, 1390, 1450)
#' pex_forecast(2015:2024, y, 2025:2027, "smoothing")
pex_forecast <- function(years, values, future,
                         method = c("linear", "growth", "logistic", "smoothing", "arima"),
                         level = 0.95, scale = c("natural", "log", "logit"),
                         order = c(1, 0, 0)) {
  fn <- "pex_forecast"
  method <- match.arg(method)
  ok <- function(v) is.numeric(v) && length(v) > 0L && all(is.finite(v))
  if (!ok(years) || !ok(values) || length(years) != length(values) || length(years) < 3L) {
    stop(fn, "(): 'years' and 'values' must be three or more numbers each, as many of each.",
         call. = FALSE)
  }
  if (!ok(future)) stop(fn, "(): 'future' must be numbers.", call. = FALSE)
  if (!(is.numeric(level) && length(level) == 1L && level > 0 && level < 1)) {
    stop(fn, "(): 'level' must be between 0 and 1.", call. = FALSE)
  }
  if (method %in% c("smoothing", "arima")) {
    return(.pex_forecast_series(years, values, future, method, level, match.arg(scale),
                                order, fn))
  }
  link <- switch(method, linear = identity, growth = log, logistic = stats::qlogis)
  inverse <- switch(method, linear = identity, growth = exp, logistic = stats::plogis)
  if (method == "growth" && any(values <= 0)) {
    stop(fn, "(): constant growth needs values above 0.", call. = FALSE)
  }
  if (method == "logistic" && any(values <= 0 | values >= 1)) {
    stop(fn, "(): a logistic curve needs shares strictly between 0 and 1.", call. = FALSE)
  }
  y <- link(values)
  fit <- stats::lm(y ~ years)
  pred <- stats::predict(fit, newdata = data.frame(years = future), interval = "prediction",
                         level = level)
  data.frame(year = future, forecast = inverse(pred[, "fit"]), lower = inverse(pred[, "lwr"]),
             upper = inverse(pred[, "upr"]))
}

# Forecasts by exponential smoothing or ARIMA (item 229): equally spaced years,
# forecasts on the same spacing, on the natural, log or logit scale.
.pex_forecast_series <- function(years, values, future, method, level, scale, order, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  step <- diff(years)
  if (any(step <= 0) || any(abs(step - step[1L]) > 1e-8 * max(1, abs(step[1L])))) {
    refuse("the methods of time series need years equally spaced and in order.")
  }
  ahead <- (future - years[length(years)]) / step[1L]
  if (any(ahead < 1 - 1e-8) || any(abs(ahead - round(ahead)) > 1e-8)) {
    refuse("'future' must be later years on the spacing of 'years'.")
  }
  ahead <- as.integer(round(ahead))
  link <- switch(scale, natural = identity, log = log, logit = stats::qlogis)
  inverse <- switch(scale, natural = identity, log = exp, logit = stats::plogis)
  if (scale == "log" && any(values <= 0)) refuse("the log scale needs values above 0.")
  if (scale == "logit" && any(values <= 0 | values >= 1)) {
    refuse("the logit scale needs shares strictly between 0 and 1.")
  }
  y <- link(values)
  h <- max(ahead)
  z <- stats::qnorm(1 - (1 - level) / 2)
  if (method == "smoothing") {
    p <- tryCatch({
      # R's optimiser can stop at a bound with a warning from its default
      # start and reach the same fit without one from another, so a fit
      # that warns is made again from a second start.
      fit <- tryCatch(stats::HoltWinters(stats::ts(y), gamma = FALSE), warning = \(w) NULL) %||%
        stats::HoltWinters(stats::ts(y), gamma = FALSE, optim.start = c(alpha = 0.5, beta = 0.1))
      stats::predict(fit, n.ahead = h, prediction.interval = TRUE, level = level)
    }, error = function(e) {
      refuse("exponential smoothing cannot be fitted to these years (", conditionMessage(e),
             "); use more years or a straight line.")
    })
    mid <- as.numeric(p[, "fit"])
    lo <- as.numeric(p[, "lwr"])
    hi <- as.numeric(p[, "upr"])
  } else {
    if (!is.numeric(order) || length(order) != 3L || any(!is.finite(order)) ||
        any(order < 0) || any(order != round(order))) {
      refuse("'order' must be three whole numbers of 0 or more.")
    }
    p <- tryCatch({
      fit <- stats::arima(y, order = order, xreg = years)
      stats::predict(fit, n.ahead = h, newxreg = years[length(years)] + step[1L] * seq_len(h))
    }, error = function(e) {
      refuse("the ARIMA model cannot be fitted to these years (", conditionMessage(e),
             "); use more years, a smaller order or a straight line.")
    })
    mid <- as.numeric(p$pred)
    lo <- mid - z * as.numeric(p$se)
    hi <- mid + z * as.numeric(p$se)
  }
  data.frame(year = future, forecast = inverse(mid[ahead]), lower = inverse(lo[ahead]),
             upper = inverse(hi[ahead]))
}
