# Calibration (D101) ------------------------------------------------------------

#' Calibrate parameters to targets
#'
#' Looks for the values of one or more parameters at which the model's shares
#' of the cohort in states at given times best match observed values, the
#' targets: the values that minimise the weighted sum of squared differences
#' between the model's shares and the targets, with every other input at its
#' base-case value.
#'
#' Each target is the share of one strategy's cohort in one state at a time in
#' years, such as survival (1 minus the share in the dead state), the
#' prevalence of a state or the share free of progression. Between two cycle
#' boundaries the share is joined by a straight line, as in the survival
#' curves of [pex_survival_summary()], so a target at a boundary is compared
#' with the model's share there. The sum is
#' \deqn{\sum_i w_i (m_i - y_i)^2}{sum of w * (m - y)^2}
#' with \eqn{m_i} the model's share, \eqn{y_i} the target and \eqn{w_i} its
#' weight: a weight of 1 / SE^2 gives a chi-squared measure of fit,
#' 1 / target^2 compares relative differences, and 0 leaves a target out.
#'
#' A target that gives the number of people its share was observed in (`n`),
#' such as 112 alive of 140, is a count: it is fitted by its binomial deviance
#' instead of its squared difference (D250),
#' \deqn{D_i = 2\left[x_i \log\frac{x_i}{n_i m_i} + (n_i - x_i)
#'   \log\frac{n_i - x_i}{n_i (1 - m_i)}\right], \quad x_i = n_i y_i,}{%
#' D = 2 [x log(x / (n m)) + (n - x) log((n - x) / (n (1 - m)))], x = n y,}
#' times its weight (1 when missing). The deviance is minus twice the
#' binomial log-likelihood, less its largest value, so the sum of the
#' deviances and of the other targets' squared differences weighted 1 / SE^2
#' is minus twice the log-likelihood of all the targets, up to a constant. A
#' model's share of 0 or 1 where people were observed with the other outcome
#' is infeasible.
#'
#' The search uses [stats::optim()] with its default settings, as heemod's
#' `calibrate_model()` does: Nelder-Mead (the default with two or more
#' parameters), BFGS, L-BFGS-B (which keeps within the bounds) or, for one
#' parameter, Brent's method (the default then), which searches between the
#' bounds. A step outside the bounds, to a value that the parameter's
#' distribution does not allow (such as a beta value outside 0 to 1) or to
#' values at which the model cannot run (such as a probability above 1) is
#' infeasible: its sum is infinite, and Nelder-Mead moves away from it.
#' Brent's method needs every value between the bounds to be feasible, and
#' warns when it meets one that is not. The model must run at each start.
#' Only the strategies with targets are run. `optim()` takes steps of the
#' same size for every parameter, so parameters of very different sizes may
#' need `control = list(parscale = ...)`.
#'
#' Several starts show whether the targets identify the parameters: when
#' searches from different starts reach different values with about the same
#' sum, they do not, and the decision may depend on which values are used.
#' After a search, the calibrated parameters keep their distributions and DSA
#' ranges, so the PSA does not include the uncertainty of the calibration.
#'
#' `method = "SIR"` calibrates the parameters the Bayesian way, by
#' sampling-importance-resampling (Menzies et al., 2017), so that the PSA can
#' include that uncertainty. The parameters' distributions are the priors:
#' `control$n_sim` samples (10,000 by default) are drawn from them with
#' [pex_sample_parameters()] and the seed `control$seed` (1 by default),
#' every other input at its base-case value. Each sample weighs as much as
#' the likelihood of the targets, each normal around the model's share with a
#' variance of 1 / weight (a count, binomial, as above):
#' \deqn{L \propto \exp(-\frac{1}{2} \sum_i w_i (m_i - y_i)^2)}{%
#' L ~ exp(-sum of w * (m - y)^2 / 2)}
#' so the weight of each target must be 1 / SE^2, with SE the standard error
#' of its share. Samples outside the bounds, or at which the model cannot
#' run, weigh 0. The posterior is `control$n_post` samples (1,000 by default)
#' drawn from the prior samples with replacement, in proportion to their
#' weights, and the calibrated values are its means. A small effective sample
#' size of the weights means that few prior samples make up the posterior:
#' draw more. The calibrated parameters need distributions of their own,
#' neither fixed nor drawn from a set of samples or with a Dirichlet group.
#' `pex_set_samples(cal$model, cal$posterior, "Calibration")` gives the model
#' with the calibrated values and the posterior as a set of samples, from
#' which the PSA draws the calibrated parameters together.
#'
#' Two other Bayesian methods need fewer model runs when the posterior is
#' narrow beside the priors (D298); both weigh samples by the priors'
#' densities, those of correlated parameters with the density of the Gaussian
#' copula that the PSA draws them with.
#' `method = "IMIS"` is incremental mixture importance sampling (Raftery and
#' Bao, 2010): after `control$n_sim` prior samples, each of at most
#' `control$rounds` rounds (20) adds `control$n_round` samples (a tenth of
#' `n_sim`, at least 100) from a normal distribution around the sample of
#' highest weight, with the weighted covariance of its `n_round` nearest
#' samples; each sample weighs its likelihood times its prior density divided
#' by the density of the mixture of the prior and the rounds' normal
#' distributions, and the rounds stop once the expected number of distinct
#' samples among `n_post` drawn reaches (1 - 1/e) `n_post`. `method = "MCMC"`
#' runs `control$chains` chains (10) of an adaptive random-walk Metropolis
#' algorithm (Haario et al., 2001) side by side, `control$n_sim` model runs
#' in all (20,000), from prior samples drawn by their likelihoods; proposals
#' are normal with 2.38^2 / d times the priors' covariance, adapted to the
#' chains' states every 50 steps of the first half (the burn-in, discarded).
#' The posterior is `n_post` states taken evenly from the chains; R-hat
#' above 1.1 or few accepted proposals give a warning.
#'
#' A patient-level simulation (D326) is calibrated to the shares of its
#' patients in the states of its state item (the setting `state_item`) at the
#' targets' times, read from its state trace between the trace's times. Each
#' step of the search runs the simulation with the same patients (the
#' model's seed), so the shares change in small steps as patients' events
#' move: use enough patients, and Nelder-Mead, or Brent's method for one
#' parameter (the other methods are refused, and so are the Bayesian ones,
#' which would run the simulation for every sample). The traces kept in the
#' result carry their times as the attribute `time`.
#'
#' @param model A Markov or partitioned survival `pex_model`.
#' @param parameters Names of the parameters to calibrate; by default those of
#'   the model's `calibration_parameters` (see [pex_model()]), whose bounds
#'   and starts are then the defaults of `lower`, `upper` and `start`.
#' @param targets A data frame with a row per target: `strategy`, `state`,
#'   `time` (years, within the time horizon), `share` (from 0 to 1) and
#'   optionally `weight` (at least 0; 1 when missing) and `n` (the people the
#'   share was observed in, at least 1; missing for a share without a count);
#'   by default the model's `calibration_targets`.
#' @param start Where each search starts: by default the base-case values (or
#'   the starts of the model's parameters to calibrate); a numeric vector
#'   named by the parameters or in their order; or a data frame or matrix
#'   with a row per start and a column per parameter. Brent's method searches
#'   the whole range between the bounds, so it takes one start at most, which
#'   only gives the shares at the start. SIR takes none.
#' @param lower,upper Bounds of the parameters, named by the parameters or in
#'   their order. By default there are none (or those of the model's
#'   parameters to calibrate), and for Brent's method they are the lower and
#'   the higher of the parameter's DSA low and high values. SIR gives the
#'   samples outside them no weight.
#' @param method `"Nelder-Mead"`, `"BFGS"`, `"L-BFGS-B"`, `"Brent"`, or one
#'   of the Bayesian calibrations `"SIR"`, `"IMIS"` and `"MCMC"` (see
#'   Details); by default Brent for one parameter and Nelder-Mead for more.
#'   BFGS takes no bounds.
#' @param control A list of settings for [stats::optim()], such as `maxit`,
#'   `reltol` or `parscale`; for SIR, `n_sim`, `n_post` and `seed`; for IMIS,
#'   also `n_round` and `rounds`; for MCMC, `n_sim`, `chains`, `n_post` and
#'   `seed`.
#'
#' @return An object of class `pex_calibration`: a list with
#'   * `model`: the model with the calibrated values as base-case values;
#'   * `method` and `control`;
#'   * `parameters`: a data frame with `name`, `lower`, `upper`, `start` and
#'     `calibrated`;
#'   * `targets`: the targets with their `weight` and the model's shares at
#'     the start, `start`, and at the calibrated values, `calibrated`;
#'   * `start_values` and `values`: matrices with a row per search and a
#'     column per parameter, where each search started and the values it
#'     reached;
#'   * `searches`: a data frame with a row per search: `sum_of_squares`,
#'     `convergence` (the code of [stats::optim()], 0 when it converged),
#'     `message`, `evaluations` (the sets of values tried) and `infeasible`
#'     (the infeasible ones);
#'   * `best`: the search with the lowest sum, whose start and values
#'     `parameters`, `targets` and `model` show;
#'   * `warnings`: the warnings given, without the function's name;
#'   * `traces`: `start` and `calibrated`, each a list with, for each
#'     strategy with targets, the share of its cohort in each state (columns)
#'     at each cycle boundary (rows) at the start and at the calibrated values
#'     of the best search, as `pex_run()` gives them;
#'   * for SIR, also `posterior`, the posterior samples (a matrix with a row
#'     per sample and a column per parameter), `prior`, the prior samples in
#'     the same form, and `sir`: the effective
#'     sample size of the weights `ess`, the distinct samples in the
#'     posterior `unique` and the prior samples that weighed 0 `infeasible`.
#'     Its `parameters` also have the posterior's 2.5% and 97.5% percentiles,
#'     `low` and `high`, with the base-case values as `start` and the
#'     posterior means as `calibrated`; its `targets` have the 2.5% and 97.5%
#'     percentiles of the model's share over the posterior samples, `low` and
#'     `high` (the 95% posterior predictive interval); `searches` has one row,
#'     whose `evaluations` are the prior samples.
#' @references Vanni T, Karnon J, Madan J, et al. Calibrating models in
#'   economic evaluation: a seven-step approach. Pharmacoeconomics.
#'   2011;29(1):35-49.
#'
#'   Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.
#'   Nonidentifiability in model calibration and implications for medical
#'   decision making. Med Decis Making. 2018;38(7):810-821.
#'
#'   Menzies NA, Soeteman DI, Pandya A, Kim JJ. Bayesian methods for
#'   calibrating health policy models: a tutorial. Pharmacoeconomics.
#'   2017;35(6):613-624.
#'
#'   Raftery AE, Bao L. Estimating and projecting trends in HIV/AIDS
#'   generalized epidemics using incremental mixture importance sampling.
#'   Biometrics. 2010;66(4):1162-1173.
#'
#'   Haario H, Saksman E, Tamminen J. An adaptive Metropolis algorithm.
#'   Bernoulli. 2001;7(2):223-242.
#' @seealso [pex_compare_targets()] and [pex_plot_calibration()];
#'   [pex_threshold()] for the value of one parameter at which the decision
#'   changes.
#' @export
#'
#' @examples
#' # The hip replacement model with 2.5 and 0.8 of every 1,000 people in
#' # revision surgery after 19 years, the example's illustrative targets: the
#' # log Weibull shape of the revision hazard and the log relative risk of
#' # revision with the new prosthesis, the example's parameters to calibrate
#' m <- pex_example("thr")
#' m$calibration_targets
#' cal <- pex_calibrate(m)
#' cal
#' pex_plot_calibration(cal)
#' # The same calibration with the parameters and the targets given
#' targets <- data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR",
#'                       time = 19, share = c(2.5, 0.8) / 1000)
#' pex_calibrate(m, c("lngamma", "lnrrNP1"), targets)$parameters
#' # A Bayesian calibration, with standard errors of 0.0005 for the targets
#' # (weights 1 / SE^2); the posterior then goes into the model for the PSA
#' m$calibration_targets$weight <- 1 / 0.0005^2
#' bayes <- pex_calibrate(m, method = "SIR", control = list(n_sim = 2000))
#' bayes
#' m2 <- pex_set_samples(bayes$model, bayes$posterior, "Calibration")
pex_calibrate <- function(model, parameters = NULL, targets = NULL, start = NULL,
                          lower = NULL, upper = NULL, method = NULL, control = list()) {
  model <- .pex_read_model(model, "pex_calibrate")
  .pex_assert_not_tree(model, "pex_calibrate",
                       "a decision tree has no health states whose shares the targets are")
  fn <- "pex_calibrate(): "
  sir <- isTRUE(method %in% .pex_bayes_methods)
  # A simulation (D326) is calibrated to the shares of its patients in the
  # states of its state item, read from its state trace; each step of the
  # search runs it with the same patients.
  des <- identical(model$type, "des")
  if (des) {
    item <- model$settings$state_item
    if (length(item) != 1L || is.na(item) || !nzchar(item)) {
      stop(fn, "a simulation is calibrated to the shares of its patients in its health ",
           "states: set the item that holds each patient's state (the setting state_item).",
           call. = FALSE)
    }
    if (sir) {
      stop(fn, "a Bayesian calibration runs the model for every sample, which is too slow ",
           "for a simulation; use Nelder-Mead, or Brent's method for one parameter.",
           call. = FALSE)
    }
  }
  p <- model$parameters
  # Without 'parameters', the model's parameters to calibrate, whose bounds
  # and starts are the defaults of those arguments.
  section <- NULL
  if (is.null(parameters)) {
    section <- .pex_calibration_parameters(model)
    if (nrow(section$rows) == 0L) {
      stop(fn, "the model has no parameters to calibrate: give 'parameters', or list them ",
           "in the model's calibration_parameters.", call. = FALSE)
    }
    # A bound or start given as an argument replaces the section's, and with
    # it the section's problems; the arguments are checked below.
    # SIR takes no starts, so their problems do not matter (D205).
    kinds <- c("parameter", if (is.null(lower) && is.null(upper)) "bounds",
               if (is.null(start) && !sir) c("starts", "count"),
               if (is.null(start) && is.null(lower) && is.null(upper) && !sir) "outside")
    problem <- .pex_join_problems(section$problems[, kinds, drop = FALSE])
    .pex_stop_on_problems(.pex_row_problems(problem),
                          paste0(fn, "the parameters to calibrate cannot be used"))
    parameters <- section$rows$parameter
  }
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters) ||
      !all(nzchar(parameters))) {
    stop(fn, "'parameters' must name at least one parameter.", call. = FALSE)
  }
  repeated <- parameters[duplicated(parameters)]
  if (length(repeated) > 0L) {
    stop(fn, .pex_q(repeated[1L]), " is named more than once in 'parameters'.", call. = FALSE)
  }
  unknown <- parameters[!parameters %in% p$name]
  if (length(unknown) > 0L) {
    if (unknown[1L] %in% model$calculations$name) {
      stop(fn, .pex_q(unknown[1L]), " is a calculation: calibrate the parameters it uses.",
           call. = FALSE)
    }
    stop(fn, .pex_q(unknown[1L]), " is not a parameter of the model.", call. = FALSE)
  }
  n_par <- length(parameters)
  j <- match(parameters, p$name)

  methods <- c("Nelder-Mead", "BFGS", "L-BFGS-B", "Brent", .pex_bayes_methods)
  method <- method %||% if (n_par == 1L) "Brent" else "Nelder-Mead"
  if (!is.character(method) || length(method) != 1L || !method %in% methods) {
    stop(fn, "'method' must be one of ", .pex_and(methods), ".", call. = FALSE)
  }
  if (des && !method %in% c("Nelder-Mead", "Brent")) {
    stop(fn, "for a simulation, use Nelder-Mead, or Brent's method for one parameter: its ",
         "shares change in small steps as patients' events move, which gradients do not ",
         "follow.", call. = FALSE)
  }
  brent <- method == "Brent"
  if (brent && n_par > 1L) {
    stop(fn, "Brent's method is for one parameter; use Nelder-Mead, BFGS or L-BFGS-B.",
         call. = FALSE)
  }
  default_lower <- if (brent) pmin(p$dsa_low[j], p$dsa_high[j]) else rep(-Inf, n_par)
  default_upper <- if (brent) pmax(p$dsa_low[j], p$dsa_high[j]) else rep(Inf, n_par)
  if (!is.null(section)) {
    given <- !is.na(section$rows$lower)
    default_lower[given] <- section$rows$lower[given]
    given <- !is.na(section$rows$upper)
    default_upper[given] <- section$rows$upper[given]
  }
  lower <- .pex_by_parameter(lower, parameters, default_lower, "lower")
  upper <- .pex_by_parameter(upper, parameters, default_upper, "upper")
  if (brent && !all(is.finite(c(lower, upper)))) {
    stop(fn, "Brent's method needs a lower and an upper bound: give 'lower' and 'upper', ",
         "or the DSA low and high values of ", .pex_q(parameters), ".", call. = FALSE)
  }
  if (method == "BFGS" && any(is.finite(c(lower, upper)))) {
    stop(fn, "BFGS takes no bounds; use L-BFGS-B or Nelder-Mead.", call. = FALSE)
  }
  crossed <- which(!(lower < upper))
  if (length(crossed) > 0L) {
    stop(fn, "the lower bound of ", .pex_q(parameters[crossed[1L]]),
         " must be below its upper bound.", call. = FALSE)
  }
  tg <- if (is.null(targets)) .pex_model_targets(model) else .pex_calibration_targets(targets, model)
  if (sir) {
    if (!is.null(start)) {
      stop(fn, method, " starts from the parameters' distributions and takes no 'start'.",
           call. = FALSE)
    }
    return(.pex_calibrate_sir(model, parameters, lower, upper, tg, control, fn, method))
  }
  start_given <- !is.null(start)
  if (!start_given && !is.null(section)) start <- .pex_section_starts(section, model)
  starts <- .pex_start_values(start, parameters, .pex_base_values(model)[parameters])
  if (brent && nrow(starts) > 1L) {
    stop(fn, "Brent's method searches between the bounds and takes one start at most; for ",
         "several starts, use L-BFGS-B.", call. = FALSE)
  }
  num <- function(x) .pex_num_label(x, 6)
  hint <- if (start_given) "" else if (is.null(section)) ": give a 'start' within them" else
    ": give it a start within them, or other bounds, in the parameters to calibrate"
  for (s in seq_len(nrow(starts))) {
    out <- which(starts[s, ] < lower | starts[s, ] > upper)
    if (length(out) > 0L) {
      k <- out[1L]
      stop(fn, "start ", s, ": ", .pex_q(parameters[k]), " = ", num(starts[s, k]),
           " is outside its bounds (", num(lower[k]), " to ", num(upper[k]), ")", hint, ".",
           call. = FALSE)
    }
  }
  values_text <- function(x) paste0(parameters, " = ", num(x), collapse = ", ")
  fits <- function(x) .pex_value_fits(p[j, ], x)
  if (des) {
    .pex_stop_on_errors(.pex_check_structure(model))
    # The simulation's state trace at the values `x` (the same patients each
    # time: its seed is the model's), and the shares at the targets.
    traces_at <- function(x) {
      mm <- model
      mm$parameters$value[j] <- x
      st <- suppressWarnings(pex_run(mm))$state_trace
      if (is.null(st)) stop("the simulation gives no health states", call. = FALSE)
      st
    }
    target_shares <- function(traces) .pex_des_target_shares(traces, tg)
    trace_matrices <- function(traces) structure(traces$shares, time = traces$time)
  } else {
    .pex_stop_on_errors(.pex_check_and_run(model)$checks)
    # Only the strategies with targets are run; each strategy's trace is
    # computed on its own, so the others would not change them.
    prep <- .pex_prepare(model)
    run <- prep$strategies %in% tg$strategy
    prep$strategies <- prep$strategies[run]
    prep$strat <- prep$strat[run]
    prep$K <- sum(run)
    base <- .pex_base_values(model)
    cells <- .pex_target_cells(tg$time, prep$h, prep$N, if (isTRUE(prep$varying)) prep$times)
    si <- match(tg$strategy, prep$strategies)
    xi <- match(tg$state, prep$states)
    # The traces of the strategies with targets (runs x cycle boundaries x
    # states, for one run) and the shares at the targets.
    traces_at <- function(x) {
      pm <- matrix(base, 1L, length(base), dimnames = list(NULL, names(base)))
      pm[1L, parameters] <- x
      .pex_engine(prep, pm, run_labels = paste("calibration run with", values_text(x)),
                  keep_trace = TRUE)$traces
    }
    target_shares <- function(traces) .pex_target_shares(traces, cells, si, xi)[1L, ]
    # Each strategy's trace as pex_run() gives it: cycle boundaries x states.
    trace_matrices <- function(traces) {
      stats::setNames(lapply(traces, function(a) {
        matrix(a[1L, , ], nrow = dim(a)[2L], dimnames = list(NULL, prep$states))
      }), prep$strategies)
    }
  }
  shares_at <- function(x) target_shares(traces_at(x))
  # The shares at feasible values: within the bounds, allowed by the
  # parameters' distributions and with a model that runs; otherwise NULL,
  # with the model's last error kept for the message of a failed search.
  last_error <- NULL
  feasible_shares <- function(x) {
    if (!all(fits(x)) || !all(x >= lower & x <= upper)) return(NULL)
    m <- tryCatch(shares_at(x), error = function(e) {
      last_error <<- conditionMessage(e)
      NULL
    })
    if (is.null(m) || !all(is.finite(m))) NULL else m
  }
  # optimize(), behind Brent's method, turns an infinite sum into the largest
  # number with a warning each time; the sum is given as that number.
  infinite <- if (brent) .Machine$double.xmax else Inf

  search <- function(s) {
    x0 <- starts[s, ]
    bad <- which(!fits(x0))
    if (length(bad) > 0L) {
      k <- bad[1L]
      stop(fn, "start ", s, ": ", .pex_q(parameters[k]), " = ", num(x0[k]),
           " is not a value its ", p$dist[j[k]], " distribution allows.", call. = FALSE)
    }
    at_start <- tryCatch(shares_at(x0), error = function(e) {
      stop(fn, "the model cannot run at start ", s, " (", values_text(x0), "): ",
           conditionMessage(e), call. = FALSE)
    })
    if (!all(is.finite(at_start))) {
      stop(fn, "the model's shares are not numbers at start ", s, " (", values_text(x0), ").",
           call. = FALSE)
    }
    evaluations <- 0L
    infeasible <- 0L
    last_error <<- NULL
    objective <- function(x) {
      evaluations <<- evaluations + 1L
      m <- feasible_shares(x)
      if (is.null(m)) {
        infeasible <<- infeasible + 1L
        return(infinite)
      }
      .pex_calibration_fit(m, tg)
    }
    res <- tryCatch({
      if (brent || method == "L-BFGS-B") {
        stats::optim(x0, objective, method = method, lower = lower, upper = upper,
                     control = control)
      } else {
        stats::optim(x0, objective, method = method, control = control)
      }
    }, error = \(e) e)
    failed <- inherits(res, "error")
    note <- if (failed) {
      paste0(conditionMessage(res),
             if (!is.null(last_error)) paste0(" (the model: ", last_error, ")"))
    } else if (!isTRUE(res$value < infinite)) {
      failed <- TRUE
      paste0("it ended at infeasible values (", values_text(res$par), ")")
    } else {
      res$message %||% NA_character_
    }
    list(values = if (failed) rep(NA_real_, n_par) else unname(res$par),
         sum = if (failed) NA_real_ else res$value,
         convergence = if (failed) NA_integer_ else as.integer(res$convergence),
         message = note, evaluations = evaluations, infeasible = infeasible,
         at_start = at_start)
  }
  found <- lapply(seq_len(nrow(starts)), search)

  # Each warning is also kept in the result, for the app, the report and the
  # methods.
  warnings_given <- character(0)
  warn <- function(...) {
    msg <- paste0(...)
    warnings_given <<- c(warnings_given, msg)
    warning(fn, msg, call. = FALSE)
  }
  sums <- vapply(found, `[[`, numeric(1), "sum")
  convergence <- vapply(found, `[[`, integer(1), "convergence")
  messages <- vapply(found, `[[`, character(1), "message")
  label <- function(s) if (nrow(starts) > 1L) paste("search", s) else "the search"
  brent_note <- if (brent) {
    paste0("; Brent's method needs every value between the bounds to be feasible (within ",
           "the parameter's distribution, with a model that runs), so narrow the bounds")
  }
  if (!any(is.finite(sums))) {
    stop(fn, "no search could finish: ", paste(unique(messages), collapse = "; "), brent_note,
         ".", call. = FALSE)
  }
  for (s in which(!is.finite(sums))) {
    warn(label(s), " could not finish: ", messages[s])
  }
  for (s in which(!is.na(convergence) & convergence != 0L)) {
    warn(label(s), " did not converge: ", .pex_convergence_text(convergence[s], messages[s]),
         ".")
  }
  if (brent && found[[1L]]$infeasible > 0L) {
    warn("Brent's method met infeasible values in ", found[[1L]]$infeasible, " of ",
         found[[1L]]$evaluations, " evaluations and may have missed the best fit", brent_note,
         ".")
  }
  best <- which.min(sums)
  values <- do.call(rbind, lapply(found, `[[`, "values"))
  colnames(values) <- parameters
  v <- values[best, ]
  near <- function(b) is.finite(b) & abs(v - b) <= 1e-4 * pmax(1, abs(b))
  for (k in which(near(lower) | near(upper))) {
    side <- if (near(lower)[k]) "lower" else "upper"
    bound <- if (side == "lower") lower[k] else upper[k]
    warn("the calibrated value of ", .pex_q(parameters[k]), " (", num(v[k]),
         ") is at or near its ", side, " bound (", num(bound),
         "): the best fit may lie beyond it.")
  }
  # The same for the edge of the feasible values, such as a beta value close
  # to 0 or a probability close to 1.
  step <- 1e-4 * pmax(1, abs(v))
  for (k in which(!(near(lower) | near(upper)))) {
    below <- above <- v
    below[k] <- v[k] - step[k]
    above[k] <- v[k] + step[k]
    if (is.null(feasible_shares(below)) || is.null(feasible_shares(above))) {
      warn("the calibrated value of ", .pex_q(parameters[k]), " (", num(v[k]),
           ") is at or near the edge of the feasible values (those allowed by the ",
           "parameter's distribution, with a model that runs): the best fit may lie ",
           "beyond them.")
    }
  }

  calibrated <- model
  calibrated$parameters$value[j] <- unname(v)
  traces <- list(start = traces_at(starts[best, ]), calibrated = traces_at(v))
  structure(list(
    model = calibrated,
    method = method,
    control = control,
    parameters = data.frame(name = parameters, lower = lower, upper = upper,
                            start = unname(starts[best, ]), calibrated = unname(v),
                            stringsAsFactors = FALSE),
    targets = data.frame(tg, start = found[[best]]$at_start,
                         calibrated = target_shares(traces$calibrated),
                         stringsAsFactors = FALSE),
    start_values = starts,
    values = values,
    searches = data.frame(sum_of_squares = sums, convergence = convergence,
                          message = messages,
                          evaluations = vapply(found, `[[`, integer(1), "evaluations"),
                          infeasible = vapply(found, `[[`, integer(1), "infeasible"),
                          stringsAsFactors = FALSE),
    best = best,
    warnings = warnings_given,
    traces = lapply(traces, trace_matrices)
  ), class = "pex_calibration")
}

# The Bayesian methods of pex_calibrate() (D205, D298).
.pex_bayes_methods <- c("SIR", "IMIS", "MCMC")

# A Bayesian calibration (D205, D298): the parameters' distributions are the
# priors, and each target's share is normal around the model's with a
# variance of 1 / weight (or binomial, D250). The samples are run in chunks; a
# chunk that stops (a probability above 1 in one sample, say) is run again one
# sample at a time, and the samples that cannot run weigh 0. SIR weighs prior
# samples by their likelihoods; IMIS adds rounds of samples from normal
# distributions around the sample of highest weight (Raftery and Bao, 2010);
# MCMC runs chains of an adaptive random-walk Metropolis algorithm side by
# side, one engine call per step (Haario et al., 2001).
.pex_calibrate_sir <- function(model, parameters, lower, upper, tg, control, fn,
                               method = "SIR") {
  settings <- switch(method, SIR = c("n_sim", "n_post", "seed"),
                     IMIS = c("n_sim", "n_round", "rounds", "n_post", "seed"),
                     MCMC = c("n_sim", "chains", "n_post", "seed"))
  if (!is.list(control) || (length(control) > 0L &&
                            (is.null(names(control)) || !all(names(control) %in% settings)))) {
    stop(fn, method, " takes the settings ", .pex_and(settings), " in 'control'.",
         call. = FALSE)
  }
  count <- function(x, arg, max) {
    tryCatch(.pex_check_n(x, arg, max), error = \(e) stop(fn, conditionMessage(e), call. = FALSE))
  }
  n_sim <- count(control$n_sim %||% if (method == "MCMC") 20000 else 10000, "control$n_sim", 1e6)
  n_post <- count(control$n_post %||% 1000, "control$n_post", 1e5)
  n_round <- count(control$n_round %||% max(100, n_sim %/% 10), "control$n_round", 1e5)
  rounds <- count(control$rounds %||% 20, "control$rounds", 1000)
  chains <- count(control$chains %||% 10, "control$chains", 1000)
  if (method == "MCMC" && (chains < 2L || n_sim < 20 * chains)) {
    stop(fn, "MCMC needs at least 2 chains and 20 model runs per chain in 'control$n_sim'.",
         call. = FALSE)
  }
  seed <- control$seed %||% 1
  if (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed)) {
    stop(fn, "'control$seed' must be a number.", call. = FALSE)
  }
  p <- model$parameters
  j <- match(parameters, p$name)
  why <- c(fixed = "is fixed: give it a distribution",
           samples = paste("is drawn from a set of samples (an earlier calibration's posterior,",
                           "say): give it a distribution of its own"),
           dirichlet = paste("is drawn with its Dirichlet group: calibrate parameters with",
                             "distributions of their own"))
  k <- match(TRUE, p$dist[j] %in% names(why))
  if (!is.na(k)) {
    stop(fn, if (method == "SIR") "SIR draws the parameters from their distributions, the " else
      paste0(method, " takes the parameters' distributions as their "), "priors, but ",
      .pex_q(parameters[k]), " ", why[[p$dist[j[k]]]], ".", call. = FALSE)
  }
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)

  warnings_given <- character(0)
  warn <- function(...) {
    msg <- paste0(...)
    warnings_given <<- c(warnings_given, msg)
    warning(fn, msg, call. = FALSE)
  }
  shares_only <- is.na(tg$n) & tg$weight > 0
  if (any(shares_only) && all(tg$weight[shares_only] == 1)) {
    warn("every target has the weight 1, which the likelihood takes as a standard error of 1, ",
         "as wide as a share can be, so the posterior is close to the prior: give each target ",
         "the weight 1 / SE^2, with SE the standard error of its share.")
  }

  # Only the strategies with targets are run, as in pex_calibrate().
  prep <- .pex_prepare(model)
  run <- prep$strategies %in% tg$strategy
  prep$strategies <- prep$strategies[run]
  prep$strat <- prep$strat[run]
  prep$K <- sum(run)
  cells <- .pex_target_cells(tg$time, prep$h, prep$N, if (isTRUE(prep$varying)) prep$times)
  si <- match(tg$strategy, prep$strategies)
  xi <- match(tg$state, prep$states)
  base <- .pex_base_values(model)
  n_tg <- nrow(tg)
  d <- length(parameters)
  traces_of <- function(x, labels) {
    pm <- matrix(base, nrow(x), length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
    pm[, parameters] <- x
    .pex_engine(prep, pm, run_labels = labels, keep_trace = TRUE)$traces
  }
  in_bounds <- function(x) {
    ok <- rep(TRUE, nrow(x))
    for (k in seq_len(d)) {
      v <- x[, k]
      ok <- ok & is.finite(v) & v >= lower[k] & v <= upper[k] &
        .pex_value_fits(p[rep(j[k], nrow(x)), , drop = FALSE], v)
    }
    ok
  }
  # The priors' joint density: the marginal densities times, for correlated
  # parameters, the density of the Gaussian copula that the PSA draws them
  # with, whose matrix for the calibrated ones is theirs of the whole model's.
  r_all <- .pex_correlation_matrix(model)
  linked <- if (is.null(r_all)) integer(0) else which(parameters %in% rownames(r_all))
  if (length(linked) >= 2L) {
    r_sub <- r_all[parameters[linked], parameters[linked], drop = FALSE]
    r_gap <- solve(r_sub) - diag(length(linked))
    r_logdet <- as.numeric(determinant(r_sub)$modulus)
  }
  log_prior <- function(x) {
    out <- rep(0, nrow(x))
    for (k in seq_len(d)) out <- out + .pex_log_density(p[j[k], ], x[, k])
    if (length(linked) >= 2L) {
      u <- vapply(linked, \(k) .pex_cdf(p[j[k], ], x[, k]), numeric(nrow(x)))
      z <- stats::qnorm(pmin(pmax(matrix(u, nrow(x)), 1e-15), 1 - 1e-15))
      out <- out - 0.5 * r_logdet - 0.5 * rowSums((z %*% r_gap) * z)
    }
    out[!in_bounds(x)] <- -Inf
    out
  }
  last_error <- NULL
  size <- max(1L, min(1000L, .pex_max_cells %/% ((prep$N + 1L) * prep$S * prep$K)))
  # The model's shares at the targets (rows x targets) and log-likelihoods of
  # the rows of x: NA and -Inf outside the bounds or where the model cannot run.
  evaluate <- function(x, labels) {
    ok <- in_bounds(x)
    sh <- matrix(NA_real_, nrow(x), n_tg)
    one <- function(r) {
      tryCatch(.pex_target_shares(traces_of(x[r, , drop = FALSE], labels[r]), cells, si, xi),
               error = function(e) {
                 last_error <<- conditionMessage(e)
                 matrix(NA_real_, 1L, n_tg)
               })
    }
    todo <- which(ok)
    # With no row within the bounds (every chain's proposal outside them, say),
    # none is run: each has -Inf (D417).
    for (from in seq_len(ceiling(length(todo) / size)) * size - size + 1L) {
      rows <- todo[from:min(length(todo), from + size - 1L)]
      part <- tryCatch(
        .pex_target_shares(traces_of(x[rows, , drop = FALSE], labels[rows]), cells, si, xi),
        error = \(e) NULL)
      if (is.null(part)) part <- do.call(rbind, lapply(rows, one))
      sh[rows, ] <- part
    }
    feasible <- ok & rowSums(!is.finite(sh)) == 0L
    ll <- rep(-Inf, nrow(x))
    if (any(feasible)) ll[feasible] <- -0.5 * .pex_calibration_fit(sh[feasible, , drop = FALSE], tg)
    list(shares = sh, log_lik = ll)
  }
  # A Cholesky factor of a covariance, with a little added to its diagonal
  # when it is singular (points that coincide, say), else of `fallback`.
  chol_of <- function(s, fallback) {
    for (eps in c(0, 10^(-10:-4))) {
      r <- tryCatch(chol(s + diag(eps * max(mean(diag(s)), 1e-12), d)), error = \(e) NULL)
      if (!is.null(r)) return(r)
    }
    chol(fallback)
  }

  n_prior <- if (method == "MCMC") min(n_sim, 10000L) else n_sim
  draws <- pex_sample_parameters(model, n_prior, seed = seed)[, parameters, drop = FALSE]
  if (!any(in_bounds(draws))) {
    stop(fn, "no prior sample is within the bounds: widen them, or check the parameters' ",
         "distributions.", call. = FALSE)
  }
  sigma0 <- stats::cov(draws) + diag(1e-12 * pmax(apply(abs(draws), 2L, max), 1), d)
  evaluated <- if (method == "MCMC") seq_len(min(n_prior, 50L * chains)) else seq_len(n_prior)
  ev <- evaluate(draws[evaluated, , drop = FALSE], paste("prior sample", evaluated))
  if (!any(is.finite(ev$log_lik))) {
    stop(fn, "the model could not run at any prior sample within the bounds",
         if (!is.null(last_error)) paste0(" (the model: ", last_error, ")"), ".", call. = FALSE)
  }
  x_all <- draws[evaluated, , drop = FALSE]
  ll_all <- ev$log_lik
  sh_all <- ev$shares
  info <- list()
  if (method %in% c("SIR", "IMIS")) {
    log_w <- ll_all
    if (method == "IMIS") {
      # The samples' density under the mixture they were drawn from: the
      # prior for the first n_sim, a normal component for each round's.
      lp_all <- log_prior(x_all)
      comps <- list()
      log_q <- function() {
        n_all <- nrow(x_all)
        terms <- matrix(log(n_sim / n_all) + lp_all, ncol = 1L)
        for (cm in comps) {
          z <- forwardsolve(t(cm$R), t(sweep(x_all, 2L, cm$mean)))
          terms <- cbind(terms, log(n_round / n_all) - 0.5 * colSums(z^2) -
                           sum(log(diag(cm$R))) - d / 2 * log(2 * pi))
        }
        top <- apply(terms, 1L, max)
        top + log(rowSums(exp(terms - top)))
      }
      done <- 0L
      repeat {
        log_w <- ll_all + lp_all - log_q()
        # A sample outside the bounds (a log prior of -Inf) weighs nothing,
        # rather than -Inf - -Inf (D417).
        log_w[!is.finite(lp_all) | is.na(log_w)] <- -Inf
        w <- exp(log_w - max(log_w))
        w <- w / sum(w)
        # Raftery and Bao's stop: the expected number of distinct samples
        # among n_post drawn is at least (1 - 1/e) n_post.
        if (sum(1 - (1 - w)^n_post) >= (1 - exp(-1)) * n_post || done == rounds) break
        best <- which.max(w)
        mu <- x_all[best, ]
        near <- order(stats::mahalanobis(x_all, mu, sigma0))[seq_len(min(n_round, nrow(x_all)))]
        wt <- w[near] + 1 / nrow(x_all)
        centred <- sweep(x_all[near, , drop = FALSE], 2L, mu)
        r <- chol_of(crossprod(centred * sqrt(wt / sum(wt))), sigma0)
        new <- sweep(matrix(stats::rnorm(n_round * d), n_round, d) %*% r, 2L, mu, "+")
        colnames(new) <- parameters
        comps[[length(comps) + 1L]] <- list(mean = mu, R = r)
        done <- done + 1L
        ev <- evaluate(new, paste0("IMIS round ", done, ", sample ", seq_len(n_round)))
        x_all <- rbind(x_all, new)
        ll_all <- c(ll_all, ev$log_lik)
        lp_all <- c(lp_all, log_prior(new))
        sh_all <- rbind(sh_all, ev$shares)
      }
      info$rounds <- done
    }
    # Weights scaled by the largest so that they do not all round to 0.
    w <- exp(log_w - max(log_w))
    w <- w / sum(w)
    ess <- 1 / sum(w^2)
    picked <- sample.int(nrow(x_all), n_post, replace = TRUE, prob = w)
    posterior <- x_all[picked, , drop = FALSE]
    post_shares <- sh_all[picked, , drop = FALSE]
    info <- c(info, list(ess = ess, unique = length(unique(picked)),
                         infeasible = sum(!is.finite(ll_all))))
    if (ess < 100) {
      warn("the posterior rests on few samples (an effective sample size of ",
           format(round(ess, 1)), " of ", nrow(x_all), "): draw more samples, or check that ",
           "the targets' weights are 1 / SE^2.")
    }
  } else {
    # MCMC: chains from prior samples drawn by their likelihoods, proposals
    # normal with 2.38^2 / d times a covariance adapted to the chains' states
    # in the first half of the steps (the burn-in, discarded).
    steps <- ceiling(n_sim / chains)
    burn <- steps %/% 2L
    fine <- which(is.finite(ll_all))
    from <- fine[sample.int(length(fine), chains, replace = length(fine) < chains,
                            prob = exp(ll_all[fine] - max(ll_all[fine])))]
    cur <- x_all[from, , drop = FALSE]
    cur_ll <- ll_all[from]
    cur_lp <- log_prior(cur)
    cur_sh <- sh_all[from, , drop = FALSE]
    scale <- 2.38^2 / d
    r <- chol_of(scale * sigma0, scale * sigma0)
    states <- matrix(NA_real_, burn * chains, d)
    keep <- array(NA_real_, c(steps - burn, chains, d))
    keep_sh <- array(NA_real_, c(steps - burn, chains, n_tg))
    accepted <- 0
    for (t in seq_len(steps)) {
      if (t <= burn && t >= 100L && t %% 50L == 0L) {
        r <- chol_of(scale * stats::cov(states[seq_len((t - 1L) * chains), , drop = FALSE]),
                     scale * sigma0)
      }
      prop <- cur + matrix(stats::rnorm(chains * d), chains, d) %*% r
      colnames(prop) <- parameters
      lp <- log_prior(prop)
      ev <- evaluate(prop, paste0("MCMC step ", t, ", chain ", seq_len(chains)))
      log_r <- ev$log_lik + lp - cur_ll - cur_lp
      acc <- !is.na(log_r) & log(stats::runif(chains)) < log_r
      cur[acc, ] <- prop[acc, ]
      cur_ll[acc] <- ev$log_lik[acc]
      cur_lp[acc] <- lp[acc]
      cur_sh[acc, ] <- ev$shares[acc, ]
      if (t <= burn) {
        states[(t - 1L) * chains + seq_len(chains), ] <- cur
      } else {
        keep[t - burn, , ] <- cur
        keep_sh[t - burn, , ] <- cur_sh
        accepted <- accepted + sum(acc)
      }
    }
    len <- steps - burn
    # Gelman and Rubin's R-hat of each parameter over the chains.
    rhat <- vapply(seq_len(d), function(k) {
      m <- matrix(keep[, , k], len, chains)
      within <- mean(apply(m, 2L, stats::var))
      if (!is.finite(within) || within == 0) return(NA_real_)
      sqrt(((len - 1) / len * within + stats::var(colMeans(m))) / within)
    }, 0)
    picked <- round(seq(1, len * chains, length.out = n_post))
    posterior <- matrix(keep, ncol = d)[picked, , drop = FALSE]
    post_shares <- matrix(keep_sh, ncol = n_tg)[picked, , drop = FALSE]
    dimnames(keep) <- list(NULL, NULL, parameters)
    info <- list(acceptance = accepted / (len * chains), rhat = stats::setNames(rhat, parameters),
                 steps = steps, burn = burn, unique = nrow(unique(posterior)),
                 infeasible = sum(!is.finite(ll_all)), chains = keep)
    if (anyNA(rhat) || max(rhat) > 1.1) {
      warn("the chains do not agree (R-hat ",
           if (anyNA(rhat)) "not estimable" else paste0("up to ", format(round(max(rhat), 2))),
           ", above 1.1): run more steps, or check the targets.")
    }
    if (info$acceptance < 0.05) {
      warn("the chains accepted few proposals (", format(round(100 * info$acceptance, 1)),
           "%): the posterior may be too narrow for the steps; check the bounds and targets.")
    }
  }
  colnames(posterior) <- parameters
  rownames(posterior) <- NULL
  # The model's share at each target over the posterior samples: its 95%
  # posterior predictive interval (D207).
  predictive <- apply(post_shares, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
  means <- colMeans(posterior)
  pct <- apply(posterior, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)

  traces <- list(start = traces_of(matrix(base[parameters], 1L), "the base case"),
                 calibrated = traces_of(matrix(means, 1L), "the posterior means"))
  start_shares <- .pex_target_shares(traces$start, cells, si, xi)[1L, ]
  calibrated_shares <- .pex_target_shares(traces$calibrated, cells, si, xi)[1L, ]
  trace_matrices <- function(traces) {
    stats::setNames(lapply(traces, function(a) {
      matrix(a[1L, , ], nrow = dim(a)[2L], dimnames = list(NULL, prep$states))
    }), prep$strategies)
  }
  calibrated <- model
  calibrated$parameters$value[j] <- unname(means)
  runs <- if (method == "MCMC") length(evaluated) + info$steps * chains else nrow(x_all)
  structure(list(
    model = calibrated,
    method = method,
    control = c(list(n_sim = n_sim),
                switch(method, IMIS = list(n_round = n_round, rounds = rounds),
                       MCMC = list(chains = chains)),
                list(n_post = n_post, seed = seed)),
    parameters = data.frame(name = parameters, lower = unname(lower), upper = unname(upper),
                            start = unname(base[parameters]), calibrated = unname(means),
                            low = unname(pct[1L, ]), high = unname(pct[2L, ]),
                            stringsAsFactors = FALSE),
    targets = data.frame(tg, start = start_shares, calibrated = calibrated_shares,
                         low = predictive[1L, ], high = predictive[2L, ],
                         stringsAsFactors = FALSE),
    start_values = matrix(base[parameters], 1L, dimnames = list(NULL, parameters)),
    values = matrix(means, 1L, dimnames = list(NULL, parameters)),
    searches = data.frame(sum_of_squares = .pex_calibration_fit(calibrated_shares, tg),
                          convergence = NA_integer_, message = NA_character_,
                          evaluations = runs, infeasible = info$infeasible,
                          stringsAsFactors = FALSE),
    best = 1L,
    posterior = posterior,
    prior = unname(draws),
    sir = if (method != "MCMC") info,
    mcmc = if (method == "MCMC") info,
    warnings = warnings_given,
    traces = lapply(traces, trace_matrices)
  ), class = "pex_calibration")
}

# The distribution function of a parameter's distribution at x (D298), as
# .pex_quantile() inverts it.
.pex_cdf <- function(par, x) {
  v <- par$value
  se <- par$se
  switch(par$dist,
    normal = stats::pnorm(x, v, se),
    beta = {
      a <- ((1 - v) / se^2 - 1 / v) * v^2
      stats::pbeta(x, a, a * (1 / v - 1))
    },
    gamma = stats::pgamma(x, shape = v^2 / se^2, scale = se^2 / v),
    lognormal = stats::plnorm(x, log(v), se),
    uniform = stats::punif(x, par$min, par$max),
    triangular = {
      a <- par$min
      b <- par$max
      y <- pmin(pmax(x, a), b)
      ifelse(y <= v, (y - a)^2 / ((b - a) * (v - a)), 1 - (b - y)^2 / ((b - a) * (b - v)))
    },
    pert = {
      r <- par$max - par$min
      stats::pbeta((x - par$min) / r, 1 + 4 * (v - par$min) / r, 1 + 4 * (par$max - v) / r)
    },
    truncnormal = ,
    truncgamma = ,
    trunclognormal = {
      a <- if (is.na(par$min)) -Inf else par$min
      b <- if (is.na(par$max)) Inf else par$max
      p <- .pex_trunc_cdf(par$dist, v, se)
      pa <- p(a)
      pmin(pmax((p(x) - pa) / (p(b) - pa), 0), 1)
    },
    shiftedgamma = stats::pgamma(x - par$min, shape = (v - par$min)^2 / se^2,
                                 scale = se^2 / (v - par$min)),
    shiftedlognormal = stats::plnorm(x - par$min, log(v - par$min), se),
    rep(NA_real_, length(x)))
}

# The distribution function of a truncated distribution before it is cut
# (D209, D329), as .pex_quantile() parametrises it.
.pex_trunc_cdf <- function(dist, v, se) {
  switch(dist,
         truncnormal = function(x) stats::pnorm(x, v, se),
         truncgamma = function(x) stats::pgamma(x, shape = v^2 / se^2, scale = se^2 / v),
         trunclognormal = function(x) stats::plnorm(x, log(v), se))
}

# The log density of a parameter's distribution at x (D298), as
# .pex_quantile() draws it; -Inf where it has none.
.pex_log_density <- function(par, x) {
  v <- par$value
  se <- par$se
  out <- switch(par$dist,
    normal = stats::dnorm(x, v, se, log = TRUE),
    beta = {
      a <- ((1 - v) / se^2 - 1 / v) * v^2
      stats::dbeta(x, a, a * (1 / v - 1), log = TRUE)
    },
    gamma = stats::dgamma(x, shape = v^2 / se^2, scale = se^2 / v, log = TRUE),
    lognormal = stats::dlnorm(x, log(v), se, log = TRUE),
    uniform = stats::dunif(x, par$min, par$max, log = TRUE),
    triangular = {
      a <- par$min
      b <- par$max
      dens <- ifelse(x < a | x > b, 0, ifelse(x < v, 2 * (x - a) / ((b - a) * (v - a)),
                                             2 * (b - x) / ((b - a) * (b - v))))
      dens[x == v] <- 2 / (b - a)
      log(dens)
    },
    pert = {
      r <- par$max - par$min
      stats::dbeta((x - par$min) / r, 1 + 4 * (v - par$min) / r, 1 + 4 * (par$max - v) / r,
                   log = TRUE) - log(r)
    },
    truncnormal = ,
    truncgamma = ,
    trunclognormal = {
      a <- if (is.na(par$min)) -Inf else par$min
      b <- if (is.na(par$max)) Inf else par$max
      p <- .pex_trunc_cdf(par$dist, v, se)
      dens <- switch(par$dist,
                     truncnormal = stats::dnorm(x, v, se, log = TRUE),
                     truncgamma = stats::dgamma(x, shape = v^2 / se^2, scale = se^2 / v,
                                                log = TRUE),
                     trunclognormal = stats::dlnorm(x, log(v), se, log = TRUE))
      ifelse(x < a | x > b, -Inf, dens - log(p(b) - p(a)))
    },
    shiftedgamma = stats::dgamma(x - par$min, shape = (v - par$min)^2 / se^2,
                                 scale = se^2 / (v - par$min), log = TRUE),
    shiftedlognormal = stats::dlnorm(x - par$min, log(v - par$min), se, log = TRUE),
    rep(-Inf, length(x)))
  out[is.na(out)] <- -Inf
  out
}

# The model's shares at the targets in each run (runs x targets), from the
# traces the engine keeps, joined by a straight line between cycle boundaries.
# A simulation's shares at the targets `tg` (D326): each target's share of
# the strategy's patients in the state, linear between the times of the state
# trace `st`; a state the simulation does not have stops with its states.
.pex_des_target_shares <- function(st, tg) {
  vapply(seq_len(nrow(tg)), function(k) {
    sh <- st$shares[[tg$strategy[k]]]
    col <- if (is.null(sh)) NA_integer_ else match(tg$state[k], colnames(sh))
    if (is.na(col)) {
      have <- colnames(sh %||% st$shares[[1L]])
      stop("the simulation has no state ", .pex_q(tg$state[k]), " in ", .pex_q(tg$strategy[k]),
           " (its states: ", paste(.pex_q(have), collapse = ", "), ")", call. = FALSE)
    }
    if (length(st$time) == 1L) return(sh[1L, col])
    stats::approx(st$time, sh[, col], xout = tg$time[k], rule = 2)$y
  }, numeric(1))
}

.pex_target_shares <- function(traces, cells, si, xi) {
  out <- matrix(NA_real_, dim(traces[[1L]])[1L], length(si))
  for (i in seq_along(si)) {
    tr <- traces[[si[i]]]
    out[, i] <- (1 - cells$w1[i]) * tr[, cells$k0[i] + 1L, xi[i]] +
      cells$w1[i] * tr[, cells$k1[i] + 1L, xi[i]]
  }
  out
}

# The set of samples of a model that holds a Bayesian calibration's posterior
# (D205), or NA: the set's samples are the posterior's, column by column, and
# its parameters are drawn from it.
.pex_posterior_in <- function(cal, model) {
  post <- cal$posterior
  sm <- model$samples
  if (is.null(post) || is.null(sm) || nrow(sm) == 0L) return(NA_character_)
  p <- model$parameters
  if (!isTRUE(all(p$dist[match(colnames(post), p$name)] == "samples"))) return(NA_character_)
  pars <- rep(colnames(post), each = nrow(post))
  for (set in unique(sm$set)) {
    rows <- sm$set == set
    if (identical(sm$parameter[rows], pars) && isTRUE(all(sm$value[rows] == as.vector(post)))) {
      return(set)
    }
  }
  NA_character_
}

# The model with a calibration's calibrated values as base-case values; for a
# Bayesian calibration, also with its posterior as a set of samples (`set`,
# by default "Calibration" or the first such name not taken), from which the
# PSA draws the calibrated parameters together (D205).
.pex_use_calibration <- function(cal, model, set = NULL) {
  if (isTRUE(cal$method %in% .pex_bayes_methods) && is.na(.pex_posterior_in(cal, model))) {
    if (is.null(set)) {
      taken <- unique(model$samples$set)
      set <- "Calibration"
      k <- 1L
      while (set %in% taken) {
        k <- k + 1L
        set <- paste("Calibration", k)
      }
    }
    model <- pex_set_samples(model, cal$posterior, set)
  }
  p <- model$parameters
  p$value[match(cal$parameters$name, p$name)] <- cal$parameters$calibrated
  model$parameters <- p
  model
}

# A value per parameter from NULL (the default), a vector in the order of the
# parameters or a vector named by some of them.
.pex_by_parameter <- function(x, parameters, default, what) {
  out <- rep_len(as.numeric(default), length(parameters))
  if (is.null(x)) return(out)
  named <- !is.null(names(x))
  ok <- is.numeric(x) && !anyNA(x) &&
    (if (named) all(names(x) %in% parameters) && !anyDuplicated(names(x))
     else length(x) == length(parameters))
  if (!ok) {
    stop("pex_calibrate(): '", what, "' must have one value per parameter, or be named by ",
         "the parameters.", call. = FALSE)
  }
  if (named) out[match(names(x), parameters)] <- x else out[] <- x
  out
}

# The starts as a matrix with a row per start and a column per parameter.
.pex_start_values <- function(start, parameters, default) {
  fn <- "pex_calibrate(): "
  n <- length(parameters)
  if (is.null(start)) start <- default
  if (is.data.frame(start)) start <- as.matrix(start)
  if (is.matrix(start)) {
    cols <- colnames(start)
    if (is.null(cols) && ncol(start) == n) cols <- parameters
    if (!setequal(cols, parameters) || length(cols) != n) {
      stop(fn, "the columns of 'start' must be the parameters: ",
           paste(parameters, collapse = ", "), ".", call. = FALSE)
    }
    colnames(start) <- cols
    start <- start[, parameters, drop = FALSE]
  } else {
    if (!is.null(names(start))) {
      if (!setequal(names(start), parameters) || length(start) != n) {
        stop(fn, "the names of 'start' must be the parameters: ",
             paste(parameters, collapse = ", "), ".", call. = FALSE)
      }
      start <- start[parameters]
    } else if (length(start) != n) {
      stop(fn, "'start' must have one value per parameter.", call. = FALSE)
    }
    start <- matrix(start, 1L, n)
  }
  if (!is.numeric(start) || nrow(start) == 0L || !all(is.finite(start))) {
    stop(fn, "the start values must be finite numbers.", call. = FALSE)
  }
  dimnames(start) <- list(NULL, parameters)
  start
}

# The measure of fit of the model's shares `m` to the targets `tg` (D101,
# D250): the weighted sum of squared differences, a target with a count of
# people (`n`) counted by its weighted binomial deviance instead, so that
# both are minus twice a log-likelihood, up to a constant (for weights of
# 1 / SE^2 on the shares). `m` is a vector of the targets' shares or a matrix
# with a row per sample; one value per row. Targets weighing 0 are left out,
# and a share of 0 or 1 that the counts rule out gives Inf.
.pex_calibration_fit <- function(m, tg) {
  m <- if (is.matrix(m)) m else matrix(m, 1L)
  used <- which(tg$weight > 0)
  counted <- used[!is.na(tg$n[used])]
  plain <- setdiff(used, counted)
  fit <- numeric(nrow(m))
  if (length(plain) > 0L) {
    d <- m[, plain, drop = FALSE] - rep(tg$share[plain], each = nrow(m))
    fit <- fit + drop(d^2 %*% tg$weight[plain])
  }
  if (length(counted) > 0L) {
    n <- rep(tg$n[counted], each = nrow(m))
    x <- n * rep(tg$share[counted], each = nrow(m))
    p <- m[, counted, drop = FALSE]
    # a log(a / b), 0 when a is 0.
    xlog <- function(a, b) ifelse(a > 0, a * log(a / b), 0)
    deviance <- 2 * (xlog(x, n * p) + xlog(n - x, n * (1 - p)))
    fit <- fit + drop(matrix(deviance, nrow(m)) %*% tg$weight[counted])
  }
  fit
}

# The targets given to pex_calibrate(), with a weight for each (1 when
# missing), or an error that names the rows that cannot be used.
.pex_calibration_targets <- function(targets, model) {
  fn <- "pex_calibrate(): "
  cols <- c("strategy", "state", "time", "share")
  if (!is.data.frame(targets) || !all(cols %in% names(targets)) || nrow(targets) == 0L) {
    stop(fn, "'targets' must be a data frame with the columns strategy, state, time and ",
         "share (and weight), and a row per target.", call. = FALSE)
  }
  number <- function(x, name) {
    if (is.numeric(x) || all(is.na(x))) return(as.numeric(x))
    stop(fn, "the column ", name, " of 'targets' must hold numbers.", call. = FALSE)
  }
  tg <- data.frame(strategy = as.character(targets$strategy),
                   state = as.character(targets$state), time = number(targets$time, "time"),
                   share = number(targets$share, "share"),
                   weight = if (is.null(targets$weight)) rep(1, nrow(targets)) else
                     number(targets$weight, "weight"),
                   n = if (is.null(targets$n)) rep(NA_real_, nrow(targets)) else
                     number(targets$n, "n"),
                   stringsAsFactors = FALSE)
  .pex_usable_targets(tg, model)
}

# The model's calibration targets, for pex_calibrate().
.pex_model_targets <- function(model) {
  tg <- model$calibration_targets
  if (is.null(tg$n)) tg$n <- rep(NA_real_, nrow(tg))
  if (nrow(tg) == 0L) {
    stop("pex_calibrate(): the model has no calibration targets: give 'targets', or list ",
         "them in the model's calibration_targets.", call. = FALSE)
  }
  .pex_usable_targets(tg, model)
}

# Targets whose rows can all be used, with a weight of 1 where it is missing;
# otherwise an error that names the rows.
.pex_usable_targets <- function(tg, model) {
  .pex_stop_on_problems(.pex_row_problems(.pex_target_problems(tg, model)),
                        "pex_calibrate(): the targets cannot be used")
  tg$weight[is.na(tg$weight)] <- 1
  if (!any(tg$weight > 0)) {
    stop("pex_calibrate(): at least one target must have a weight above 0.", call. = FALSE)
  }
  tg
}

# "row 2: ..." for each group of rows with the same problem (NA: none).
.pex_row_problems <- function(problem) {
  vapply(.pex_row_groups(problem), \(g) paste0(g$item, ": ", g$problem), "")
}

# Why each target cannot be used (NA when it can): it needs a strategy and a
# state of the model, a time within the time horizon, a share from 0 to 1 and
# a weight of at least 0 (a missing weight counts as 1), and a count of people
# of at least 1, or none (D250).
.pex_target_problems <- function(tg, model) {
  s <- model$settings
  horizon <- .pex_horizon_years(s)
  missing_text <- function(x) is.na(x) | !nzchar(x)
  time <- tg$time
  share <- tg$share
  weight <- tg$weight
  people <- tg$n %||% rep(NA_real_, nrow(tg))
  problems <- cbind(
    ifelse(missing_text(tg$strategy), "the strategy is missing",
           ifelse(tg$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(tg$strategy), " is not a strategy of the model"))),
    ifelse(missing_text(tg$state), "the state is missing",
           ifelse(identical(model$type, "des") | tg$state %in% model$states$name,
                  NA_character_,
                  paste0(.pex_q(tg$state), " is not a state of the model"))),
    ifelse(is.na(time), "the time is missing",
           ifelse(time < 0, "the time cannot be negative",
                  ifelse(time > horizon * (1 + 1e-12),
                         paste0("the time is after the time horizon (",
                                format(signif(horizon, 6)), " years)"),
                         NA_character_))),
    ifelse(is.na(share), "the share is missing",
           ifelse(share >= 0 & share <= 1, NA_character_,
                  paste0("the share must be between 0 and 1",
                         ifelse(share > 1 & share <= 100, " (0.85 for 85%)", "")))),
    ifelse(is.na(weight) | (is.finite(weight) & weight >= 0), NA_character_,
           "the weight must be a number of at least 0"),
    ifelse(is.na(people) | (is.finite(people) & people >= 1), NA_character_,
           "the people observed must be a number of at least 1, or blank for a share"))
  .pex_join_problems(problems)
}

# The problems of each row, a column per kind (NA: none), joined by "; " (NA
# when the row has none).
.pex_join_problems <- function(problems) {
  vapply(seq_len(nrow(problems)), function(k) {
    x <- problems[k, ]
    if (all(is.na(x))) NA_character_ else paste(x[!is.na(x)], collapse = "; ")
  }, "")
}

# The starts of a parameter to calibrate: numeric(0) for a blank text (the
# base-case value), the numbers, or NULL when the text is not finite numbers
# separated by spaces or semicolons (a comma, as in 0,5, is refused).
.pex_parse_starts <- function(text) {
  text <- trimws(text)
  if (!nzchar(text)) return(numeric(0))
  if (grepl(",", text, fixed = TRUE)) return(NULL)
  parts <- strsplit(text, "[;[:space:]]+")[[1L]]
  x <- .pex_as_number(parts[nzchar(parts)])
  if (length(x) == 0L || !all(is.finite(x))) NULL else x
}

# The model's parameters to calibrate (`rows`), why each row cannot be used
# (`problem`, NA when it can; `problems`, a column per kind: parameter, bounds,
# starts, outside and count) and the starts of each (`starts`, as
# .pex_parse_starts() gives them).
.pex_calibration_parameters <- function(model) {
  cp <- model$calibration_parameters
  num <- function(x) .pex_num_label(x, 6)
  starts <- lapply(cp$start, .pex_parse_starts)
  bad <- vapply(starts, is.null, logical(1))
  counts <- vapply(starts, \(x) max(1L, length(x)), integer(1))
  most <- max(c(1L, counts[!bad]))
  lo <- ifelse(is.na(cp$lower), -Inf, cp$lower)
  hi <- ifelse(is.na(cp$upper), Inf, cp$upper)
  outside <- vapply(seq_len(nrow(cp)), function(k) {
    x <- starts[[k]]
    x <- x[x < lo[k] | x > hi[k]]
    if (length(x) == 0L) return(NA_character_)
    where <- if (is.finite(lo[k]) && is.finite(hi[k])) {
      paste0("outside the bounds (", num(lo[k]), " to ", num(hi[k]), ")")
    } else if (x[1L] > hi[k]) {
      paste0("above the upper bound (", num(hi[k]), ")")
    } else {
      paste0("below the lower bound (", num(lo[k]), ")")
    }
    paste0("the start ", num(x[1L]), " is ", where)
  }, "")
  name <- cp$parameter
  problems <- cbind(
    parameter = ifelse(
      !nzchar(name), "the parameter is missing",
      ifelse(!name %in% model$parameters$name,
             ifelse(name %in% model$calculations$name,
                    paste0(.pex_q(name), " is a calculation: calibrate the parameters it uses"),
                    paste0(.pex_q(name), " is not a parameter of the model")),
             ifelse(duplicated(name), paste0(.pex_q(name), " is named in an earlier row"),
                    NA_character_))),
    bounds = ifelse(!is.na(cp$lower) & !is.na(cp$upper) & !(cp$lower < cp$upper),
                    "the lower bound must be below the upper bound", NA_character_),
    starts = ifelse(bad, paste("the starts must be numbers separated by spaces or semicolons,",
                               "with a point for decimals"), NA_character_),
    outside = outside,
    count = ifelse(!bad & counts != 1L & counts != most,
                   paste0("it has ", counts, " starts where another row has ", most,
                          ": give it 1 start or ", most),
                   NA_character_))
  list(rows = cp, problem = .pex_join_problems(problems), problems = problems, starts = starts)
}

# The starts of the model's parameters to calibrate as a matrix with a row per
# search: a blank start is the base-case value, and a single start is kept in
# every search.
.pex_section_starts <- function(section, model) {
  base <- .pex_base_values(model)[section$rows$parameter]
  starts <- Map(\(x, b) if (length(x) == 0L) unname(b) else x, section$starts, base)
  n <- max(lengths(starts))
  matrix(vapply(starts, \(x) rep_len(x, n), numeric(n)), nrow = n,
         dimnames = list(NULL, section$rows$parameter))
}

# The sections of the warnings of .pex_check_calibration(). A calibration runs
# on the base case alone, so the runs of scenarios and subgroups leave them out.
.pex_calibration_sections <- c("Calibration targets", "Parameters to calibrate")

# The model checks of the calibration targets and the parameters to calibrate,
# which change no result: a warning per problem, naming its rows.
.pex_check_calibration <- function(log, model) {
  tg <- model$calibration_targets
  .pex_warn_rows(log, "Calibration targets", .pex_target_problems(tg, model),
                 ending = c(paste("the row is left out of the comparison with the targets, and",
                                  "the calibration cannot run until it is fixed."),
                            paste("these rows are left out of the comparison with the targets,",
                                  "and the calibration cannot run until they are fixed.")))
  # A blank weight counts as 1.
  w <- tg$weight
  if (nrow(tg) > 0L && !any(is.na(w) | (is.finite(w) & w > 0))) {
    log$add("warning", "Calibration targets", "Weights",
            "Calibration targets: no target has a weight above 0, so the calibration cannot ",
            "run; give at least one a weight above 0 (blank: 1).")
  }
  .pex_warn_rows(log, "Parameters to calibrate", .pex_calibration_parameters(model)$problem,
                 ending = c("the calibration cannot run until the row is fixed.",
                            "the calibration cannot run until these rows are fixed."))
}

# Where each target's time falls: the cycle boundaries k0 and k1 (counted from
# 0) whose shares it joins, with the weight w1 on the later one; a time at a
# boundary takes the share there.
.pex_target_cells <- function(time, h, N, times = NULL) {
  # With cycles that change length (item 137), the position among the
  # boundaries `times`.
  pos <- if (is.null(times)) time / h else stats::approx(times, 0:N, time, rule = 2)$y
  k0 <- pmin(floor(pos + 1e-9), N)
  w1 <- pos - k0
  w1[w1 < 1e-9] <- 0
  list(k0 = k0, k1 = pmin(k0 + 1, N), w1 = w1)
}

# TRUE where a value can be its parameter's base value: the checks of
# .pex_check_parameters() that depend on the value and stop the model (a beta
# value strictly between 0 and 1 with SE^2 below v (1 - v), a Dirichlet value
# strictly between 0 and 1, a gamma or lognormal value above 0, a triangular
# or PERT mode from min to max).
.pex_value_fits <- function(p, x) {
  ok <- is.finite(x)
  beta <- p$dist == "beta"
  ok[beta] <- ok[beta] & x[beta] > 0 & x[beta] < 1 & p$se[beta]^2 < x[beta] * (1 - x[beta])
  share <- p$dist == "dirichlet"
  ok[share] <- ok[share] & x[share] > 0 & x[share] < 1
  positive <- p$dist %in% c("gamma", "lognormal", "truncgamma", "trunclognormal")
  ok[positive] <- ok[positive] & x[positive] > 0
  tri <- p$dist %in% c("triangular", "pert")
  ok[tri] <- ok[tri] & x[tri] >= p$min[tri] & x[tri] <= p$max[tri]
  cut <- p$dist %in% c("truncnormal", "truncgamma", "trunclognormal")
  ok[cut] <- ok[cut] & (is.na(p$min[cut]) | x[cut] >= p$min[cut]) &
    (is.na(p$max[cut]) | x[cut] <= p$max[cut])
  moved <- p$dist %in% c("shiftedgamma", "shiftedlognormal")
  ok[moved] <- ok[moved] & x[moved] > p$min[moved]
  ok
}

# Why stats::optim() stopped without converging.
.pex_convergence_text <- function(code, message) {
  detail <- if (is.na(message)) "" else paste0(": ", message)
  switch(as.character(code),
         "1" = "the iteration limit was reached (raise control$maxit)",
         "10" = "the Nelder-Mead simplex degenerated",
         "51" = paste0("L-BFGS-B warned", detail),
         "52" = paste0("L-BFGS-B stopped", detail),
         paste0("stats::optim() returned code ", code, detail))
}

#' @export
print.pex_calibration <- function(x, ...) {
  plural <- function(n, word) paste0(n, " ", word, if (n != 1L) "s")
  cat("Calibration of ", plural(nrow(x$parameters), "parameter"), " to ",
      plural(nrow(x$targets), "target"), " (", x$method, ")\n\n", sep = "")
  tables <- .pex_calibration_tables(x)
  print(tables$parameters, row.names = FALSE, right = FALSE)
  cat("\n")
  print(tables$targets, row.names = FALSE, right = FALSE)
  if (isTRUE(x$method %in% .pex_bayes_methods)) {
    cat("\nSum of squared differences at the calibrated values: ",
        format(signif(x$searches$sum_of_squares, 3)), "\nPosterior: ", x$control$n_post,
        " samples", sep = "")
    if (x$method == "MCMC") {
      m <- x$mcmc
      cat(" (", m$unique, " distinct) from ", x$control$chains, " chains of ", m$steps,
          " steps after a burn-in of ", m$burn, "; ", format(round(100 * m$acceptance, 1)),
          "% accepted; largest R-hat ",
          if (anyNA(m$rhat)) "not estimable" else format(round(max(m$rhat), 3)), "\n", sep = "")
    } else {
      s <- x$sir
      cat(" (", s$unique, " distinct) from ", x$searches$evaluations, " samples",
          if (x$method == "IMIS") {
            paste0(" (", x$control$n_sim, " prior, ", s$rounds, " rounds of ",
                   x$control$n_round, ")")
          },
          " (", s$infeasible, " weighing 0); effective sample size ", format(round(s$ess, 1)),
          "\n", sep = "")
    }
    return(invisible(x))
  }
  sr <- x$searches[x$best, ]
  status <- if (is.na(sr$convergence) || sr$convergence != 0L) "did not converge" else "converged"
  cat("\nSum of squared differences: ", format(signif(sr$sum_of_squares, 3)), "; ", status,
      " after ", plural(sr$evaluations, "evaluation"),
      if (sr$infeasible > 0L) paste0(" (", sr$infeasible, " infeasible)"), "\n", sep = "")
  if (!is.null(tables$searches)) {
    cat("\n")
    print(tables$searches, row.names = FALSE, right = FALSE)
  }
  invisible(x)
}

# The tables of a calibration as the print method, the app and the report show
# them: the parameters (with their bounds when one is finite), the targets
# (with their weights when one is not 1) and, after several searches, each
# search. An infinite bound is "none".
.pex_calibration_tables <- function(x) {
  num <- function(v) .pex_num_label(v, 6)
  bound <- function(v) ifelse(is.finite(v), num(v), "none")
  p <- x$parameters
  parameters <- data.frame(Parameter = p$name, Start = num(p$start),
                           Calibrated = num(p$calibrated))
  # A Bayesian calibration's posterior percentiles (D205).
  if (isTRUE(x$method %in% .pex_bayes_methods)) {
    parameters[["2.5%"]] <- num(p$low)
    parameters[["97.5%"]] <- num(p$high)
  }
  if (any(is.finite(c(p$lower, p$upper)))) {
    parameters$Lower <- bound(p$lower)
    parameters$Upper <- bound(p$upper)
  }
  tg <- x$targets
  years <- ifelse(tg$time == 1, " year", " years")
  targets <- data.frame(Target = paste0(tg$strategy, ", ", tg$state, " at ", num(tg$time), years),
                        Share = num(tg$share), Start = num(tg$start),
                        Calibrated = num(tg$calibrated))
  # A Bayesian calibration's posterior predictive interval (D207).
  if (!is.null(tg$low)) {
    targets[["2.5%"]] <- num(tg$low)
    targets[["97.5%"]] <- num(tg$high)
  }
  if (any(tg$weight != 1)) targets$Weight <- num(tg$weight)
  if (any(!is.na(tg$n %||% NA))) targets$People <- ifelse(is.na(tg$n), "-", num(tg$n))
  searches <- NULL
  if (nrow(x$searches) > 1L) {
    searches <- data.frame(Search = seq_len(nrow(x$searches)), check.names = FALSE)
    for (k in seq_len(ncol(x$values))) searches[[colnames(x$values)[k]]] <- num(x$values[, k])
    searches[["Sum of squares"]] <- format(signif(x$searches$sum_of_squares, 3))
    searches$Converged <- ifelse(!is.na(x$searches$convergence) & x$searches$convergence == 0L,
                                 "yes", "no")
    searches$Search <- paste0(searches$Search, ifelse(searches$Search == x$best, " (best)", ""))
  }
  list(parameters = parameters, targets = targets, searches = searches)
}

# Alignments of those tables for the app and the report: text on the left,
# numbers on the right.
.pex_calibration_align <- function(df, table) {
  n <- ncol(df)
  if (table == "searches") paste0("l", strrep("r", n - 2L), "l") else paste0("l", strrep("r", n - 1L))
}

# What a calibration did, in a sentence for the app, the report and the
# methods file.
.pex_calibration_sentence <- function(x) {
  plural <- function(n, word) paste0(n, " ", word, if (n != 1L) "s")
  fit <- function(v) format(signif(v, 3))
  if (isTRUE(x$method %in% .pex_bayes_methods)) {
    tg <- x$targets
    big <- function(v) format(v, big.mark = ",", scientific = FALSE)
    fit_end <- paste0("the calibrated values are its means: the ", .pex_fit_words(tg, TRUE),
                      " was ", fit(.pex_calibration_fit(tg$start, tg)), " at the start and ",
                      fit(x$searches$sum_of_squares), " at the calibrated values.")
    likelihood <- paste0("the likelihood of ", plural(nrow(tg), "target"), ", each normal ",
                         "around the model's share with a variance of 1 divided by its weight")
    if (x$method == "MCMC") {
      m <- x$mcmc
      return(paste0(
        "The Bayesian calibration ran ", x$control$chains, " Markov chains of ",
        big(m$steps), " steps of an adaptive random-walk Metropolis algorithm on ",
        plural(nrow(x$parameters), "parameter"), ", with their distributions as the priors ",
        "and ", likelihood, ". The first ", big(m$burn), " steps of each were discarded; ",
        format(round(100 * m$acceptance, 1)), "% of the later proposals were accepted, and ",
        "the largest R-hat was ", if (anyNA(m$rhat)) "not estimable" else
          format(round(max(m$rhat), 3)), ". The posterior is ", big(x$control$n_post),
        " samples taken evenly from the chains (", big(m$unique), " distinct), and ", fit_end))
    }
    s <- x$sir
    drawn <- if (x$method == "IMIS") {
      paste0(big(x$searches$evaluations), " samples of ", plural(nrow(x$parameters),
             "parameter"), " by incremental mixture importance sampling: ", big(x$control$n_sim),
             " from their distributions, the priors, and ", plural(s$rounds, "round"), " of ",
             big(x$control$n_round), " from a normal distribution around the sample of highest ",
             "weight. Each sample was weighed by ", likelihood, ", times its prior density ",
             "divided by the density of the mixture it was drawn from")
    } else {
      paste0(big(x$control$n_sim), " samples of ", plural(nrow(x$parameters), "parameter"),
             " from their distributions, the priors, and weighed each by ", likelihood)
    }
    return(paste0(
      "The Bayesian calibration drew ", drawn,
      if (s$infeasible > 0L) {
        paste0(" (", plural(s$infeasible, "sample"), " outside the bounds or at which the ",
               "model could not run weighed 0)")
      },
      ". The posterior is ", big(x$control$n_post), " samples drawn from them with ",
      "replacement in proportion to the weights (", big(s$unique), " distinct; an effective ",
      "sample size of ", format(round(s$ess, 1), big.mark = ","), "), and ", fit_end))
  }
  method <- c("Nelder-Mead" = "the Nelder-Mead method", BFGS = "the BFGS method",
              "L-BFGS-B" = "the L-BFGS-B method", Brent = "Brent's method")[[x$method]]
  n <- nrow(x$searches)
  sr <- x$searches[x$best, ]
  tg <- x$targets
  status <- if (is.na(sr$convergence) || sr$convergence != 0L) "did not converge" else "converged"
  paste0("The calibration fitted ", plural(nrow(x$parameters), "parameter"), " to ",
         plural(nrow(tg), "target"), " with ", method,
         if (n > 1L) paste0(", from ", n, " starts"), ". ",
         if (n > 1L) paste0("The best search (", x$best, ") ") else "The search ", status,
         " after ", plural(sr$evaluations, "evaluation"),
         if (sr$infeasible > 0L) paste0(" (", sr$infeasible, " infeasible)"),
         ": the ", .pex_fit_words(tg), " was ", fit(.pex_calibration_fit(tg$start, tg)),
         " at the start and ", fit(sr$sum_of_squares), " at the calibrated values.")
}

# Whether a calibration ran on this version of the model, whose calibrated
# parameters may have other values: the base case need not use them. The
# targets and the parameters to calibrate, which change no result, must be as
# they were (D101).
.pex_calibration_matches <- function(cal, model) {
  p <- model$parameters
  j <- match(cal$parameters$name, p$name)
  if (anyNA(j)) return(FALSE)
  # A model that uses a Bayesian calibration holds its posterior as a set of
  # samples (D205): it is compared with the calibration's model holding it.
  base <- cal$model
  set <- .pex_posterior_in(cal, model)
  if (!is.na(set)) {
    base <- tryCatch(.pex_use_calibration(cal, base, set), error = \(e) NULL)
    if (is.null(base)) return(FALSE)
  }
  p$value[j] <- base$parameters$value[match(cal$parameters$name, base$parameters$name)]
  model$parameters <- p
  .pex_same_results(model, base) &&
    identical(model$calibration_targets, cal$model$calibration_targets) &&
    identical(model$calibration_parameters, cal$model$calibration_parameters)
}

# Whether the base case uses the calibrated values, exactly.
.pex_uses_calibration <- function(cal, model) {
  p <- model$parameters
  isTRUE(all(p$value[match(cal$parameters$name, p$name)] == cal$parameters$calibrated)) &&
    (!isTRUE(cal$method %in% .pex_bayes_methods) || !is.na(.pex_posterior_in(cal, model)))
}

.pex_calibration_use_sentence <- function(cal, model) {
  p <- model$parameters
  if (!isTRUE(all(p$value[match(cal$parameters$name, p$name)] == cal$parameters$calibrated))) {
    return(paste("The base case does not use the calibrated values: the results are those of",
                 "the base-case values of the parameters."))
  }
  if (!isTRUE(cal$method %in% .pex_bayes_methods)) {
    return("The base case uses the calibrated values.")
  }
  set <- .pex_posterior_in(cal, model)
  if (is.na(set)) {
    return(paste("The base case uses the calibrated values, but the PSA does not draw the",
                 "calibrated parameters from the posterior samples."))
  }
  paste0("The base case uses the calibrated values, and the PSA draws the calibrated ",
         "parameters together from the posterior samples (the set ", .pex_q(set), ").")
}

# The comparison with the calibration targets as the app and the report show
# it (pex_compare_targets()), and its sum of squared differences.
.pex_targets_table <- function(cmp) {
  num <- function(v) .pex_num_label(v, 4)
  out <- data.frame(Strategy = cmp$strategy, State = cmp$state,
                    `Time (years)` = .pex_report_num(cmp$time), Target = num(cmp$share),
                    Model = num(cmp$model), Difference = num(cmp$difference),
                    check.names = FALSE)
  if (any(cmp$weight != 1)) out$Weight <- .pex_report_num(cmp$weight)
  if (any(!is.na(cmp$n %||% NA))) out$People <- ifelse(is.na(cmp$n), "-", .pex_report_num(cmp$n))
  out
}

.pex_targets_sum <- function(cmp) {
  words <- .pex_fit_words(cmp)
  paste0(toupper(substr(words, 1L, 1L)), substring(words, 2L), ": ",
         format(signif(.pex_calibration_fit(cmp$model, cmp), 3)), ".")
}

# The name of the measure of fit (D250), for the targets `tg`: "sum of squared
# differences", weighted when a weight is not 1, with "and binomial
# deviances" when a target has a count; `from` adds "from the targets".
.pex_fit_words <- function(tg, from = FALSE) {
  counts <- any(!is.na(tg$n %||% NA))
  paste0(if (counts || any(tg$weight != 1)) "weighted ", "sum of squared differences",
         if (counts) " and binomial deviances", if (from) " from the targets")
}

.pex_targets_note <- paste(
  "The model's share of each strategy's cohort in the state at the time of each target, from",
  "the base case's trace, joined by straight lines between the cycle boundaries; the",
  "difference is the model's share minus the target.")

#' Compare the model with its calibration targets
#'
#' The share of each strategy's cohort in a state at a time, as the model gives
#' it, next to the model's calibration targets (see [pex_model()]). Between
#' two cycle boundaries the share is joined by a straight line, as
#' [pex_calibrate()] does. Targets that cannot be used, which [pex_validate()]
#' reports, are left out.
#'
#' @param results The result of [pex_run()] for a Markov or partitioned
#'   survival model.
#'
#' @return A data frame with a row per target: `strategy`, `state`, `time`,
#'   `share` (the target), `weight` (1 when blank), `n` (the people observed
#'   for a count, else `NA`), `model` (the model's share) and `difference`
#'   (the model's share minus the target). Without counts, the weighted sum
#'   of squared differences that [pex_calibrate()] minimises is
#'   `sum(weight * difference^2)`.
#' @seealso [pex_calibrate()], [pex_plot_calibration()]
#' @export
#'
#' @examples
#' cmp <- pex_compare_targets(pex_run(pex_example("thr")))
#' cmp
#' sum(cmp$weight * cmp$difference^2)
pex_compare_targets <- function(results) {
  if (!inherits(results, "pex_results")) {
    stop("pex_compare_targets(): 'results' must be the result of pex_run().", call. = FALSE)
  }
  model <- results$model
  .pex_assert_not_tree(model, "pex_compare_targets",
                       "a decision tree has no health states whose shares the targets are")
  tg <- model$calibration_targets
  tg <- .pex_rows(tg, is.na(.pex_target_problems(tg, model)))
  weight <- tg$weight
  weight[is.na(weight)] <- 1
  s <- model$settings
  share <- if (identical(model$type, "des")) {
    # A simulation's shares come from its state trace (D326); a state it
    # does not have gives NA.
    st <- results$state_trace
    vapply(seq_len(nrow(tg)), function(i) {
      if (is.null(st)) return(NA_real_)
      tryCatch(.pex_des_target_shares(st, tg[i, , drop = FALSE]), error = \(e) NA_real_)
    }, numeric(1))
  } else {
    cells <- .pex_target_cells(tg$time, s$cycle_length, s$n_cycles, .pex_varying_times(s))
    vapply(seq_len(nrow(tg)), function(i) {
      tr <- results$trace[[tg$strategy[i]]]
      (1 - cells$w1[i]) * tr[cells$k0[i] + 1L, tg$state[i]] +
        cells$w1[i] * tr[cells$k1[i] + 1L, tg$state[i]]
    }, numeric(1))
  }
  data.frame(strategy = tg$strategy, state = tg$state, time = tg$time, share = tg$share,
             weight = weight, n = tg$n %||% rep(NA_real_, nrow(tg)), model = share,
             difference = share - tg$share, stringsAsFactors = FALSE)
}

# The chains of an MCMC calibration (item 180): each parameter's states over
# the steps after the burn-in, a line per chain, or their autocorrelation at
# lags 0 to 50, the mean over the chains.
.pex_plot_chains <- function(mcmc, show) {
  keep <- mcmc$chains
  pars <- dimnames(keep)[[3L]]
  d <- length(pars)
  nc <- min(d, 3L)
  op <- graphics::par(mfrow = c(ceiling(d / nc), nc), mar = c(4.2, 4.2, 2.5, 1))
  on.exit(graphics::par(op))
  out <- list()
  for (k in seq_len(d)) {
    m <- matrix(keep[, , k], dim(keep)[1L])
    if (show == "trace") {
      .pex_frame(c(1, nrow(m)), range(m),
                 paste0(pars[k], " (R-hat ", format(round(mcmc$rhat[[k]], 3)), ")"),
                 "Step after the burn-in", "Value")
      for (j in seq_len(ncol(m))) {
        graphics::lines(seq_len(nrow(m)), m[, j],
                        col = grDevices::adjustcolor(.pex_series_col(j), alpha.f = 0.6))
      }
      out[[pars[k]]] <- m
    } else {
      lags <- 0:min(50L, nrow(m) - 2L)
      ac <- rowMeans(vapply(seq_len(ncol(m)), function(j) {
        v <- m[, j] - mean(m[, j])
        den <- sum(v^2)
        if (den == 0) return(rep(NA_real_, length(lags)))
        vapply(lags, \(l) sum(v[seq_len(length(v) - l)] * v[l + seq_len(length(v) - l)]) / den, 0)
      }, numeric(length(lags))), na.rm = TRUE)
      .pex_frame(range(lags), c(min(0, ac, na.rm = TRUE), 1), pars[k], "Lag",
                 "Autocorrelation")
      graphics::abline(h = 0, col = .pex_ink[["secondary"]], lty = 2)
      graphics::segments(lags, 0, lags, ac, col = .pex_series_col(1L), lwd = 2)
      out[[pars[k]]] <- data.frame(lag = lags, autocorrelation = ac)
    }
  }
  invisible(out)
}

#' Plot the calibration targets over the model's shares
#'
#' Draws a panel for each state with targets: the share of each strategy's
#' cohort in the state over time, and its targets as points. For the results
#' of [pex_run()], the base case and the model's calibration targets that can
#' be used; for a calibration, the shares at the calibrated values (solid
#' lines) and at the start of the best search (dashed), and its targets. A
#' Bayesian calibration (`method = "SIR"`) also draws the 95% posterior
#' predictive interval of the model's share at each target: the 2.5% and
#' 97.5% percentiles of the share over the posterior samples.
#'
#' With `show = "parameters"`, a Bayesian calibration draws a panel for each
#' calibrated parameter instead: the densities of its prior samples (gray)
#' and of its posterior samples (colored), with the posterior mean, the
#' calibrated value, as a vertical line.
#'
#' With `show = "trace"` or `show = "autocorrelation"`, a calibration by
#' `method = "MCMC"` draws its convergence diagnostics (item 180): each
#' parameter's chains over the steps after the burn-in, which should overlap
#' and wander over the same range, with each parameter's R-hat, or the
#' autocorrelation of each parameter's states at lags up to 50, averaged over
#' the chains, which should fall towards 0.
#'
#' @param x The result of [pex_run()] for a model with calibration targets,
#'   or of [pex_calibrate()].
#' @param show `"targets"` (the default), for a Bayesian calibration
#'   `"parameters"`, or for an MCMC calibration `"trace"` or
#'   `"autocorrelation"`.
#'
#' @return The targets drawn, invisibly, with the model's shares (`model`, or
#'   `start` and `calibrated` for a calibration); for `show = "parameters"`,
#'   each parameter's prior and posterior mean and percentiles.
#' @seealso [pex_compare_targets()], [pex_calibrate()]
#' @export
#'
#' @examples
#' pex_plot_calibration(pex_run(pex_example("thr")))
pex_plot_calibration <- function(x, show = "targets") {
  fn <- "pex_plot_calibration(): "
  shows <- c("targets", "parameters", "trace", "autocorrelation")
  if (!is.character(show) || length(show) != 1L || !show %in% shows) {
    stop(fn, "'show' must be \"targets\", \"parameters\", \"trace\" or ",
         "\"autocorrelation\".", call. = FALSE)
  }
  if (show %in% c("trace", "autocorrelation")) {
    if (!inherits(x, "pex_calibration") || is.null(x$mcmc$chains)) {
      stop(fn, "show = \"", show, "\" draws the chains of pex_calibrate(method = \"MCMC\").",
           call. = FALSE)
    }
    return(.pex_plot_chains(x$mcmc, show))
  }
  if (show == "parameters") {
    if (!inherits(x, "pex_calibration") || !isTRUE(x$method %in% .pex_bayes_methods)) {
      stop(fn, "show = \"parameters\" draws the priors and posteriors of a Bayesian ",
           "calibration, from pex_calibrate(method = \"SIR\").", call. = FALSE)
    }
    return(.pex_plot_posteriors(x))
  }
  if (inherits(x, "pex_calibration")) {
    targets <- x$targets
    traces <- x$traces$calibrated
    start <- x$traces$start
  } else if (inherits(x, "pex_results")) {
    targets <- pex_compare_targets(x)
    traces <- if (identical(x$model$type, "des") && !is.null(x$state_trace)) {
      structure(x$state_trace$shares, time = x$state_trace$time)
    } else {
      x$trace
    }
    start <- NULL
  } else {
    stop(fn, "'x' must be the result of pex_run() or pex_calibrate().", call. = FALSE)
  }
  if (nrow(targets) == 0L) {
    stop(fn, "the model has no calibration targets that can be used.", call. = FALSE)
  }
  model <- x$model
  s <- model$settings
  # A simulation's traces carry their own times (D326).
  des <- identical(model$type, "des")
  cohort_time <- .pex_cycle_times(s)
  time_of <- function(tr) attr(tr, "time") %||% cohort_time
  time <- time_of(traces)
  all_strategies <- model$strategies$name
  shown <- intersect(all_strategies, targets$strategy)
  k <- match(shown, all_strategies)
  states <- if (des) unique(targets$state[targets$state %in% colnames(traces[[1L]])])
            else intersect(model$states$name, targets$state)
  if (length(states) == 0L) {
    stop(fn, "no target's state is a state of the simulation.", call. = FALSE)
  }
  n_panels <- length(states)
  nc <- if (n_panels <= 3L) n_panels else 2L
  interval <- !is.null(targets$high)
  keys <- c(shown, if (!is.null(start)) "At the start", "Target",
            if (interval) "95% posterior interval")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par()
  on.exit(graphics::par(op))
  op2 <- graphics::par(mfrow = c(ceiling(n_panels / nc), nc),
                       oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size.
  if (n_panels <= nc) graphics::par(cex = 1)
  for (st in states) {
    here <- targets$state == st
    lines_here <- shown[shown %in% targets$strategy[here]]
    curves <- c(lapply(lines_here, \(g) traces[[g]][, st]),
                if (!is.null(start)) lapply(lines_here, \(g) start[[g]][, st]))
    top <- max(c(targets$share[here], targets$high[here], unlist(curves)))
    .pex_frame(range(c(time, if (!is.null(start)) time_of(start))),
               c(0, if (top > 0) top * 1.08 else 1), st, "Years",
               if (des) "Share of the patients" else "Share of the cohort", ypct = top >= 0.05)
    for (g in lines_here) {
      col <- .pex_series_col(match(g, all_strategies))
      if (!is.null(start)) {
        graphics::lines(time_of(start), start[[g]][, st], col = col, lty = 2, lwd = 1.5)
      }
      graphics::lines(time, traces[[g]][, st], col = col, lwd = 2)
    }
    # A Bayesian calibration's 95% posterior predictive intervals (D207).
    if (!is.null(targets$high)) {
      for (g in lines_here) {
        at <- here & targets$strategy == g
        graphics::segments(targets$time[at], targets$low[at], targets$time[at],
                           targets$high[at], col = .pex_series_col(match(g, all_strategies)),
                           lwd = 3)
      }
    }
    # Points on top of every line, with a ring of the background.
    for (g in lines_here) {
      at <- here & targets$strategy == g
      graphics::points(targets$time[at], targets$share[at], pch = 21, cex = 1.4, lwd = 1.5,
                       col = "white", bg = .pex_series_col(match(g, all_strategies)))
    }
    # The line under the plot in the app (D123): each strategy's shares, at
    # the start of a calibration, and its targets, read only at their times.
    .pex_readout_panel(do.call(c, lapply(lines_here, function(g) {
      at <- here & targets$strategy == g
      c(list(list(name = g, x = time, y = traces[[g]][, st])),
        if (!is.null(start)) {
          list(list(name = paste(g, "at the start"), x = time_of(start), y = start[[g]][, st]))
        },
        list(list(name = paste("Target for", g), x = targets$time[at], y = targets$share[at],
                  exact = TRUE)),
        if (!is.null(targets$high)) {
          list(list(name = paste("2.5% for", g), x = targets$time[at], y = targets$low[at],
                    exact = TRUE),
               list(name = paste("97.5% for", g), x = targets$time[at], y = targets$high[at],
                    exact = TRUE))
        })
    })), \(x) paste("At", .pex_readout_n(x, "year", "years")), "percent", name = st)
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  ink <- .pex_ink[["secondary"]]
  n <- length(shown)
  .pex_legend(legend = keys,
              col = c(.pex_series_col(k), if (!is.null(start)) ink, "white",
                      if (interval) ink),
              lty = c(rep(1, n), if (!is.null(start)) 2, NA, if (interval) NA),
              lwd = c(rep(2, n), if (!is.null(start)) 1.5, 1.5, if (interval) 3),
              pch = c(rep(NA, n), if (!is.null(start)) NA, 21, if (interval) 124),
              pt.bg = c(rep(NA, n), if (!is.null(start)) NA, ink, if (interval) NA),
              pt.cex = 1.4, merge = FALSE, ncol = lg$ncol)
  invisible(targets)
}

# The priors and posteriors of a Bayesian calibration's parameters (D207): a
# panel for each, with the densities of its prior samples (grey) and of its
# posterior samples (coloured) on the same bins, and its posterior mean.
.pex_plot_posteriors <- function(cal) {
  p <- cal$parameters
  n_par <- nrow(p)
  nc <- min(n_par, 3L)
  ink <- .pex_ink[["secondary"]]
  col <- .pex_series_col(1L)
  op <- .pex_par()
  on.exit(graphics::par(op))
  op2 <- graphics::par(mfrow = c(ceiling(n_par / nc), nc), oma = c(3, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  if (n_par <= nc) graphics::par(cex = 1)
  for (j in seq_len(n_par)) {
    prior <- cal$prior[, j]
    prior <- prior[is.finite(prior)]
    post <- cal$posterior[, j]
    breaks <- pretty(range(c(prior, post)), n = 30L)
    hp <- graphics::hist(prior, breaks = breaks, plot = FALSE)
    hq <- graphics::hist(post, breaks = breaks, plot = FALSE)
    top <- max(c(hp$density, hq$density))
    .pex_frame(range(breaks), c(0, top * 1.08), p$name[j], p$name[j], "Density")
    lo <- utils::head(breaks, -1L)
    hi <- breaks[-1L]
    graphics::rect(lo, 0, hi, hp$density, col = grDevices::adjustcolor(ink, 0.35), border = NA)
    graphics::rect(lo, 0, hi, hq$density, col = grDevices::adjustcolor(col, 0.55),
                   border = NA)
    graphics::abline(v = p$calibrated[j], col = col, lwd = 2)
    .pex_readout_panel(list(list(name = "Prior", x = hp$mids, y = hp$density, exact = TRUE),
                            list(name = "Posterior", x = hq$mids, y = hq$density,
                                 exact = TRUE)),
                       \(x) paste(p$name[j], "=", .pex_num_label(x, 4)), "number",
                       name = p$name[j])
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  .pex_legend(legend = c("Prior", "Posterior", "Posterior mean"),
              col = c(grDevices::adjustcolor(ink, 0.35), grDevices::adjustcolor(col, 0.55), col),
              pch = c(15, 15, NA), pt.cex = 2, lty = c(NA, NA, 1), lwd = c(NA, NA, 2),
              merge = FALSE, ncol = 3L)
  pct <- function(v) stats::quantile(v, c(0.025, 0.975), names = FALSE)
  invisible(data.frame(
    parameter = p$name, prior_mean = colMeans(cal$prior, na.rm = TRUE),
    prior_low = apply(cal$prior, 2L, \(v) pct(v[is.finite(v)])[1L]),
    prior_high = apply(cal$prior, 2L, \(v) pct(v[is.finite(v)])[2L]),
    posterior_mean = p$calibrated, posterior_low = p$low, posterior_high = p$high,
    stringsAsFactors = FALSE))
}
