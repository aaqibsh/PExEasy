# PExEasy methods text: the analyses' sections ---------------------------------

# How each sensitivity analysis was run, from its own settings.
.pex_methods_analyses <- function(model, analyses, wtp, population, evppi_se = FALSE) {
  out <- list(.pex_doc_h(2, "Sensitivity analyses"))
  # Repeated runs of the base case and subgroups have sections of their own.
  if (all(lengths(analyses[!names(analyses) %in% c("replicate", "subgroups")]) == 0L)) {
    return(c(out, list(.pex_doc_p("No sensitivity analysis was run."))))
  }
  s <- model$settings
  money <- function(x) .pex_money(x, s$currency)
  num <- function(v) .pex_num_label(v, 6)
  code <- .pex_doc_code
  comparator <- .pex_comparator(model)
  several <- nrow(model$strategies) > 1L
  # Each run of a simulation's threshold and two-way analyses had the same
  # patients (D169).
  des <- model$type == "des"
  same <- if (des) {
    paste0("the same ", if (s$patients == 1) "patient" else
             paste(formatC(s$patients, format = "d", big.mark = ","), "patients"),
           " and random numbers")
  }
  out <- c(out, list(.pex_doc_p("The analyses below were run on this version of the model; ",
                                "their results are in the report of the model.")))
  if (!is.null(analyses$dsa)) {
    n <- length(unique(analyses$dsa$runs$parameter))
    out <- c(out, list(
      .pex_doc_h(3, "One-way sensitivity analysis"),
      .pex_doc_p(if (n == 1L) "The only parameter" else paste("Each of the", n, "parameters"),
                 " with a low and a high value (DSA low and DSA high under Inputs) was set to ",
                 "its low and then to its high value, every other input at its base-case ",
                 "value. ",
                 if (several) {
                   paste0("The outcome was the incremental net monetary benefit of each strategy ",
                          "against ", comparator, " at ", money(s$wtp), " per QALY, shown as a ",
                          "tornado diagram.")
                 } else {
                   "With one strategy, there was nothing to compare."
                 })))
  }
  if (length(analyses$threshold) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Threshold analysis")),
             lapply(analyses$threshold, function(th) {
               .pex_doc_p("For ", code(th$parameter), ", the value at which the incremental net ",
                          "monetary benefit of ", th$intervention, " against ", th$comparator,
                          " at ", money(th$wtp), " per QALY was 0 was searched for from ",
                          num(th$range[1L]), " to ", num(th$range[2L]), ": the ",
                          if (des) "simulation" else "model", " was run at ", nrow(th$curve),
                          " evenly spaced values, every other input at its base-case value",
                          if (des) paste(" and every run with", same), ", and each change of ",
                          "sign between neighbouring values was located by root finding (",
                          code("uniroot()"), " in R)", if (des) " to a millionth of the range",
                          ".")
             }))
  }
  if (length(analyses$oneway) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Optimal strategy over each parameter's range")),
             lapply(analyses$oneway, function(ow) {
               pars <- ow$parameters
               n <- sum(ow$curve$parameter == pars$parameter[1L] &
                          ow$curve$strategy == ow$curve$strategy[1L])
               ranges <- lapply(seq_len(nrow(pars)), function(i) {
                 list(if (i > 1L) if (i == nrow(pars)) " and " else ", ", code(pars$parameter[i]),
                      " (from ", num(pars$low[i]), " to ", num(pars$high[i]), ")")
               })
               .pex_doc_p(if (nrow(pars) == 1L) "The parameter " else "The parameters ", ranges,
                          if (nrow(pars) == 1L) " was" else " were each", " set to ", n,
                          " evenly spaced values across its range, one at a time and every ",
                          "other input at its base-case value",
                          if (des) paste(" and each value a run of the simulation with", same),
                          ". At each value, the optimal strategy was the one with the highest ",
                          "net monetary benefit at ", money(ow$wtp), " per QALY (ties went to ",
                          "the strategy listed first); where it differed between neighbouring ",
                          "values, the value at which the two strategies' net benefits were ",
                          "equal was located by root finding (", code("uniroot()"), " in R)",
                          if (des) " to a millionth of the range", ".")
             }))
  }
  if (length(analyses$twoway) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Two-way sensitivity analysis")),
             lapply(analyses$twoway, function(tw) {
               n <- length(tw$x_values)
               # A two-way PSA (D203): the same samples at every combination.
               psa <- isTRUE(tw$n_sim > 0L)
               how <- c(switch(tw$sampling %||% "random", latin = "a Latin hypercube",
                               sobol = "randomly shifted Sobol points"),
                        if (!is.null(tw$seed)) paste("random seed", tw$seed))
               .pex_doc_p(code(tw$x), " (from ", num(tw$x_values[1L]), " to ",
                          num(tw$x_values[n]), ") and ", code(tw$y), " (from ",
                          num(tw$y_values[1L]), " to ", num(tw$y_values[n]), ") were varied ",
                          "together over a grid of ", n, " \u00d7 ", n, " evenly spaced values, ",
                          if (psa) {
                            paste0("the other parameters drawn from their distributions in ",
                                   formatC(tw$n_sim, format = "d", big.mark = ","),
                                   " samples, the same at every combination",
                                   if (length(how) > 0L) {
                                     paste0(" (", paste(how, collapse = "; "), ")")
                                   })
                          } else {
                            "every other input at its base-case value"
                          },
                          if (des) paste(" and each combination a run of the simulation with",
                                         same),
                          ". At each combination, the optimal strategy was the one with the ",
                          "highest ", if (psa) "expected ", "net monetary benefit at ",
                          money(tw$wtp), " per QALY (ties went to the strategy listed first)",
                          if (psa) {
                            paste0(", and the probability that a strategy was cost-effective ",
                                   "was the share of the samples in which its net monetary ",
                                   "benefit was the highest. A Dirichlet group holding a varied ",
                                   "parameter gave what the parameter left to its other ",
                                   "parameters, in proportion to their draws; parameters ",
                                   "correlated with the varied ones kept their draws")
                          }, ".")
             }))
  }
  if (!is.null(analyses$scenarios)) {
    sm <- analyses$scenarios$model
    rows <- sm$scenarios[sm$scenarios$scenario %in% analyses$scenarios$runs$scenario, ,
                         drop = FALSE]
    n <- length(unique(rows$scenario))
    out <- c(out, list(
      .pex_doc_h(3, "Scenario analysis"),
      .pex_doc_p(if (n == 1L) "The scenario was" else paste("Each of the", n, "scenarios was"),
                 " the base case with the changes below, run as a model of its own",
                 if (several) {
                   paste0("; its results were compared with ", comparator, " at ", money(s$wtp),
                          " per QALY")
                 }, "."),
      .pex_doc_table(data.frame(Scenario = rows$scenario, Change = rows$input,
                                Value = rows$value),
                     caption = "Scenarios", code = 3L)))
    ch <- .pex_scenario_changes(sm)[sm$scenarios$scenario %in% rows$scenario, , drop = FALSE]
    rounded <- which(!is.na(ch$note))
    if (any(.pex_uses_own_name(ch))) {
      out <- c(out, list(.pex_doc_p("In a scenario's formula for a calculation, the ",
                                    "calculation's own name stood for its base-case formula.")))
    }
    if (length(rounded) > 0L) {
      out <- c(out, list(.pex_doc_p(paste0(
        "In ", ch$scenario[rounded], ", the time horizon of ", ch$text[rounded],
        " years was rounded to ", ch$n_cycles[rounded], " cycles (",
        .pex_report_num(ch$n_cycles[rounded] * sm$settings$cycle_length), " years).",
        collapse = " "))))
    }
  }
  # What a probability of a Dirichlet group set by an analysis leaves of the
  # group goes to the others (D183).
  set_values <- !is.null(analyses$dsa) || length(analyses$threshold) > 0L ||
    length(analyses$twoway) > 0L || length(analyses$oneway) > 0L ||
    !is.null(analyses$scenarios)
  if (set_values && length(.pex_dirichlet_groups(model)) > 0L) {
    out <- c(out, list(.pex_doc_p(
      "Where an analysis or scenario set some of the probabilities drawn together in a group ",
      "(Probabilities drawn together, under Inputs), the others of the group took what they ",
      "left of the group's total, shared in proportion to their base-case values, so that the ",
      "group still added up to it.")))
  }
  if (!is.null(analyses$psa)) {
    out <- c(out, .pex_methods_psa(model, analyses$psa, wtp, population, analyses$evsi,
                                   analyses$enbs, evppi_se, analyses$evppi_curve))
  }
  if (model$type == "des") {
    n <- format(s$patients, big.mark = ",")
    out <- c(out, list(.pex_doc_p(
      if (!is.null(analyses$dsa) || !is.null(analyses$scenarios)) {
        paste0("Each one-way or scenario run simulated the same ", n, " patients with the same ",
               "random numbers as the base case, so that the differences between runs came from ",
               "the inputs rather than from chance. ")
      },
      if (!is.null(analyses$psa)) {
        paste0("Each sample of the probabilistic analysis simulated ", n, " patients of its own, ",
               "so its results include the Monte Carlo error of a sample of ", n, " patients.")
      })))
  }
  out
}

# Whether each change of a scenario or subgroup gives a calculation a formula
# that uses the calculation's own name, which stands for its base-case formula.
.pex_uses_own_name <- function(ch) {
  vapply(seq_len(nrow(ch)), function(k) {
    ch$kind[k] == "calculation" &&
      tryCatch(ch$input[k] %in% all.names(str2lang(ch$text[k])), error = \(e) FALSE)
  }, logical(1))
}

# The key point of a subgroup analysis; NULL without one.
.pex_methods_subgroup_point <- function(sg) {
  if (is.null(sg)) return(NULL)
  n <- nrow(sg$model$subgroups)
  paste0("Subgroups: ", n, " subgroup", if (n != 1L) "s", ", each run as a model of its own; ",
         "the population's results were their means weighted by their shares.")
}

# The subgroups (D87): each run as a model of its own, and the population as
# their means weighted by their shares (Zaric 2003).
# How the PSA of every scenario (D185) and of every subgroup (D187) was run.
.pex_methods_psa_runs <- function(psa_scenarios, psa_subgroups) {
  if (is.null(psa_scenarios) && is.null(psa_subgroups)) return(NULL)
  samples <- function(x) formatC(x$runs[[1L]]$n_sim, format = "d", big.mark = ",")
  c(list(.pex_doc_h(2, "Probabilistic analysis of every scenario and subgroup")),
    if (!is.null(psa_scenarios)) {
      n <- length(psa_scenarios$runs) - 1L
      list(.pex_doc_p(
        "The probabilistic analysis of the base case and of each of the ", n, " scenario",
        if (n != 1L) "s", " drew ", samples(psa_scenarios), " samples each, with the same ",
        "seed: the parameters a scenario does not change took the same values in every ",
        "sample of every analysis, so that the analyses differ by the scenarios, not by the ",
        "samples. Each analysis gives the probability that each strategy is the most ",
        "cost-effective at each threshold."))
    },
    if (!is.null(psa_subgroups)) {
      n <- nrow(psa_subgroups$model$subgroups)
      list(.pex_doc_p(
        "The probabilistic analysis of the base case, of each of the ", n, " subgroup",
        if (n != 1L) "s", " and of the population they make up drew ",
        samples(psa_subgroups), " samples each: the parameters the subgroups do not change ",
        "took the same values in every analysis, and the population's costs and effects in ",
        "each sample were the subgroups', weighted by their shares, which were taken as ",
        "known."))
    })
}

# How the distributional cost-effectiveness analysis (D229) shared the health
# gained by the patients and lost elsewhere among the groups.
.pex_methods_dcea <- function(d) {
  if (is.null(d)) return(NULL)
  s <- d$settings
  groups <- unique(d$groups$group)
  list(
    .pex_doc_h(2, "Distributional cost-effectiveness analysis"),
    .pex_doc_p(
      "The health gained and lost was shared among ", length(groups), " groups (",
      .pex_and(groups), "), from the worst off to the best off in lifetime health, as in ",
      "aggregate distributional cost-effectiveness analysis (Love-Koh et al. 2019). For ",
      .pex_num_label(s$patients, 6), " patients treated, each strategy's incremental QALYs ",
      "per patient went to the groups by their shares of the patients, and its incremental ",
      "cost, divided by ", .pex_money(s$threshold, s$currency), ", the cost of a QALY lost ",
      "elsewhere in the health system, was taken from the groups by their shares of that ",
      "health opportunity cost; each group's net health benefit is the difference."),
    .pex_doc_p(
      "Inequality in lifetime health before and after the decision was measured by the gap ",
      "between the last and the first group, the slope index of inequality, the Atkinson ",
      "index with inequality aversion ", format(s$aversion), " and the Kolm index with ",
      "aversion ", format(s$kolm), "; the change in each index's equally distributed ",
      "equivalent health, times the population, is the net health benefit weighted for ",
      "equity (Robson et al. 2017 for the aversions of the general public in England)."))
}

# The black-box checks of pex_verify() (D224) and what they found.
.pex_methods_verify <- function(x) {
  if (is.null(x)) return(NULL)
  found <- table(factor(x$status, c("pass", "check", "fail", "not run")))
  list(
    .pex_doc_h(2, "Verification"),
    .pex_doc_p(
      "The model was checked as reviewers check models by hand (black-box checks): run ",
      "again with every utility set to 1, every cost set to 0 and no discounting, and its ",
      "base case checked for likely mistakes. Of the ", nrow(x), " checks, ",
      found[["pass"]], " passed, ", found[["check"]], " found something to check, ",
      found[["fail"]], " failed and ", found[["not run"]], " were not run."),
    .pex_doc_table(data.frame(Check = x$check, Status = unname(.pex_verify_status[x$status]),
                              Found = x$message),
                   "lll", caption = "Verification checks"))
}

.pex_methods_subgroups <- function(sg) {
  if (is.null(sg)) return(NULL)
  model <- sg$model
  s <- model$settings
  sgs <- model$subgroups
  sv <- model$subgroup_values
  n <- nrow(sgs)
  math <- .pex_doc_math
  sub_s <- math("s", "<i>s</i>")
  equal <- all(.pex_blank_weight(sgs$weight))
  share <- sg$runs$weight[match(sgs$name, sg$runs$subgroup)]
  several <- nrow(model$strategies) > 1L
  c(list(
    .pex_doc_h(2, "Subgroups"),
    .pex_doc_p("The base case and each of the ", n, " subgroup", if (n != 1L) "s",
               " below were run as models of their own, each subgroup with the changes listed",
               if (several) {
                 paste0("; each strategy was compared with ", .pex_comparator(model), " at ",
                        .pex_money(s$wtp, s$currency), " per QALY")
               },
               ". The ", if (model$type != "decision_tree") "discounted ",
               "costs, QALYs and life years per person of the population were ",
               "the subgroups' means weighted by their shares",
               if (equal) " (equal shares, as no weights were given)", ":"),
    .pex_doc_eq(paste0("\\bar{y} = \\sum_{s=1}^{S} w_s\\, y_s, \\qquad ",
                       "w_s = \\frac{v_s}{\\sum_{r=1}^{S} v_r}"),
                paste0("<i>y&#772;</i> = &sum;<sub><i>s</i>=1</sub><sup><i>S</i></sup> ",
                       "<i>w</i><sub><i>s</i></sub> <i>y</i><sub><i>s</i></sub>, &emsp; ",
                       "<i>w</i><sub><i>s</i></sub> = <i>v</i><sub><i>s</i></sub> / ",
                       "&sum;<sub><i>r</i>=1</sub><sup><i>S</i></sup> ",
                       "<i>v</i><sub><i>r</i></sub>"))),
    .pex_doc_where(
      list(math("y_s", "<i>y</i><sub><i>s</i></sub>"), " = the cost, QALYs or life years per ",
           "person of subgroup ", sub_s),
      list(math("w_s", "<i>w</i><sub><i>s</i></sub>"), " = the share of subgroup ", sub_s,
           " in the population (the table below)"),
      list(math("v_s", "<i>v</i><sub><i>s</i></sub>"), " = the weight of subgroup ", sub_s,
           if (equal) " (1 for every subgroup)"),
      list(math("S", "<i>S</i>"), " = the number of subgroups (", n, ")")),
    list(
      .pex_doc_p(if (several) {
                   paste0("The population's incremental costs and QALYs, and its ICER, were ",
                          "computed from these means, not as means of the subgroups' ICERs. ")
                 },
                 "When the outcomes are not linear in the characteristics that differ between ",
                 "the subgroups, the population's results can differ from those of a single ",
                 "run at the population's average characteristics (Zaric, 2003)."),
      .pex_doc_table(data.frame(Subgroup = sgs$name, Description = sgs$description,
                                Share = .pex_share(share)), caption = "Subgroups"),
      .pex_doc_table(data.frame(Subgroup = sv$subgroup, Change = sv$input, Value = sv$value),
                     caption = "Changes in each subgroup", code = 3L)),
    if (any(.pex_uses_own_name(.pex_subgroup_changes(model)$values))) {
      list(.pex_doc_p("In a subgroup's formula for a calculation, the calculation's own name ",
                      "stood for its base-case formula."))
    },
    if (any(sv$input == "time_horizon") && model$type %in% c("markov", "psm")) {
      list(.pex_doc_p("A subgroup that changes time_horizon was run over a time horizon of ",
                      "its own, in whole cycles, and its costs, QALYs and life years per ",
                      "person are those of that horizon."))
    },
    if (model$type == "des") {
      list(.pex_doc_p("Each subgroup simulated ", format(s$patients, big.mark = ","),
                      " patients with the seed of the base case, so that the subgroups shared ",
                      "its random numbers."))
    })
}

# The repeated runs of a simulation that measured its Monte Carlo error.
.pex_methods_replicate <- function(replicate) {
  if (is.null(replicate)) return(NULL)
  model <- replicate$model
  s <- model$settings
  math <- .pex_doc_math
  r <- math("r", "<i>r</i>")
  several <- nrow(model$strategies) > 1L
  c(list(
    .pex_doc_h(2, "Monte Carlo error"),
    .pex_doc_p("The base case was run ", format(replicate$n), " times for each of ",
               .pex_and(format(replicate$patients, big.mark = ",", trim = TRUE)),
               " patients, every parameter at its base-case value. Each run simulated patients ",
               "of its own: from the simulation seed (", format(s$simulation_seed), "), each ",
               "patient drew its random numbers from a stream of its own (the streams of the ",
               "L'Ecuyer-CMRG generator, from R's parallel package), each run's patients taking ",
               "the streams after those of the run before, so the first run had the patients ",
               "of the base case. The spread of a ",
               "result between the runs is its Monte Carlo error: the imprecision that the ",
               "stochastic (first-order) uncertainty between patients (Briggs et al., 2012) ",
               "leaves in a mean over a finite number of simulated patients, which more ",
               "patients reduce."),
    .pex_doc_p("For each number of patients, the mean, the standard deviation and the ",
               "coefficient of variation over the runs were reported for each strategy's ",
               "discounted cost, QALYs and life years per patient",
               if (several) {
                 paste0(" and, against ", .pex_comparator(model), ", for its incremental cost ",
                        "and QALYs, its ICER and its incremental net monetary benefit at ",
                        .pex_money(s$wtp, s$currency), " per QALY")
               },
               ". The coefficient of variation of a result was:"),
    .pex_doc_eq(paste0("\\mathrm{CV} = 100 \\times \\frac{s}{\\lvert \\bar{x} \\rvert}, ",
                       "\\qquad \\bar{x} = \\frac{1}{n} \\sum_{r=1}^{n} x_r, \\qquad ",
                       "s = \\sqrt{\\frac{1}{n - 1} \\sum_{r=1}^{n} ",
                       "\\left(x_r - \\bar{x}\\right)^2}"),
                paste0("CV = 100 &times; <i>s</i> / |<i>x&#772;</i>|, &emsp; <i>x&#772;</i> = ",
                       "(1/<i>n</i>) &sum;<sub><i>r</i>=1</sub><sup><i>n</i></sup> <i>x</i>",
                       "<sub><i>r</i></sub>, &emsp; <i>s</i> = &radic;[(1/(<i>n</i> &minus; 1)) ",
                       "&sum;<sub><i>r</i>=1</sub><sup><i>n</i></sup> (<i>x</i><sub><i>r</i>",
                       "</sub> &minus; <i>x&#772;</i>)<sup>2</sup>]"))),
    .pex_doc_where(list(math("n", "<i>n</i>"), " = ", format(replicate$n), ", the number of runs"),
                   list(math("x_r", "<i>x</i><sub><i>r</i></sub>"), " = the result of run ", r)),
    list(.pex_doc_p("A coefficient of variation that stays large with the largest number of ",
                    "patients shows a result that needs more patients. The ICER, a ratio of ",
                    "two differences, varies the most.")))
}

# `evsi` lists the values of studies estimated from the PSA (pex_evsi()), and
# `enbs` their net benefits (pex_enbs()); `evppi_se` is TRUE when the EVPPIs
# have standard errors; `evppi_curve` is the EVPPI across thresholds (D246).
.pex_methods_psa <- function(model, psa, wtp, population, evsi = NULL, enbs = NULL,
                             evppi_se = FALSE, evppi_curve = NULL) {
  s <- model$settings
  money <- function(x) .pex_money(x, s$currency)
  math <- .pex_doc_math
  code <- .pex_doc_code
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  comparator <- .pex_comparator(model)
  several <- nrow(model$strategies) > 1L
  p <- psa$model$parameters
  k <- sum(p$dist != "fixed")
  named <- any(!p$dist %in% c("fixed", "samples"))
  sizes <- .pex_samples_sizes(psa$model)
  n_sim <- format(psa$n_sim, big.mark = ",")
  i <- math("i", "<i>i</i>")
  j <- math("j", "<i>j</i>")
  mu <- math("\\mu", "&mu;")
  sigma <- math("\\sigma", "&sigma;")
  nmb_i <- "\\mathrm{NMB}^{(i)}_j(\\lambda)"
  dists <- list(
    normal = list("Normal: mean ", mu, " and standard deviation ", sigma, "."),
    lognormal = list("Lognormal: the logarithm of the parameter is normal with mean ",
                     math("\\log \\mu", "log &mu;"), " and standard deviation ", sigma,
                     " (the SE on the log scale), so ", mu, " is the median."),
    beta = list("Beta: shape parameters ",
                math("\\alpha = \\mu \\left(\\mu (1 - \\mu) / \\sigma^2 - 1\\right)",
                     "&alpha; = &mu;(&mu;(1 &minus; &mu;)/&sigma;<sup>2</sup> &minus; 1)"),
                " and ", math("\\beta = \\alpha (1 - \\mu) / \\mu", "&beta; = &alpha;(1 &minus; &mu;)/&mu;"),
                ", by the method of moments."),
    gamma = list("Gamma: shape ", math("a = \\mu^2 / \\sigma^2", "<i>a</i> = &mu;<sup>2</sup>/&sigma;<sup>2</sup>"),
                 " and scale ", math("b = \\sigma^2 / \\mu", "<i>b</i> = &sigma;<sup>2</sup>/&mu;"),
                 ", by the method of moments."),
    uniform = list("Uniform: from the minimum to the maximum (Uncertainty under Inputs)."),
    triangular = list("Triangular: from the minimum to the maximum, with its mode at ", mu, "."),
    truncnormal = list("Truncated normal: a normal distribution with mean ", mu,
                       " and standard deviation ", sigma, " cut at the minimum and the ",
                       "maximum (Uncertainty under Inputs; a bound left out is none), drawn ",
                       "through its quantile function, so its mean is ", mu, " only if the ",
                       "bounds are symmetric about it."),
    truncgamma = list("Truncated gamma: a gamma distribution with mean ", mu, " and standard ",
                      "error ", sigma, " (shape and scale by the method of moments) cut at the ",
                      "minimum and the maximum, drawn through its quantile function."),
    shiftedgamma = list("Shifted gamma: the minimum plus a gamma distribution with mean ", mu,
                        " less the minimum and standard error ", sigma, " (item 230)."),
    shiftedlognormal = list("Shifted lognormal: the minimum plus a lognormal distribution ",
                            "with median ", mu, " less the minimum and standard deviation ",
                            sigma, " on the log scale (item 230)."),
    trunclognormal = list("Truncated lognormal: a lognormal distribution with median ", mu,
                          " and standard deviation ", sigma, " on the log scale cut at the ",
                          "minimum and the maximum, drawn through its quantile function."),
    pert = list("Beta-PERT: from the minimum ", math("a", "<i>a</i>"), " to the maximum ",
                math("b", "<i>b</i>"), ", with its mode at ", mu, ": ",
                math("a", "<i>a</i>"), " plus ", math("b - a", "<i>b</i> &minus; <i>a</i>"),
                " times a beta variable of shapes ",
                math("1 + 4(\\mu - a)/(b - a)",
                     "1 + 4(&mu; &minus; <i>a</i>)/(<i>b</i> &minus; <i>a</i>)"),
                " and ",
                math("1 + 4(b - \\mu)/(b - a)",
                     "1 + 4(<i>b</i> &minus; &mu;)/(<i>b</i> &minus; <i>a</i>)"),
                ", whose mean is ", math("(a + 4\\mu + b)/6", "(<i>a</i> + 4&mu; + <i>b</i>)/6"),
                "."),
    dirichlet = list("Dirichlet (Probabilities drawn together, under Inputs): the ",
                     "probabilities of a group were drawn together, with parameters ",
                     math("\\alpha_p = n \\mu_p / \\textstyle\\sum_q \\mu_q",
                          paste0("&alpha;<sub><i>p</i></sub> = <i>n</i> &mu;<sub><i>p</i></sub>",
                                 " / &sum;<sub><i>q</i></sub> &mu;<sub><i>q</i></sub>")),
                     " for the values ", mu, " of the group and ", math("n", "<i>n</i>"),
                     " the total of its counts: each took the quantile function of a gamma ",
                     "distribution of shape ", math("\\alpha_p", "&alpha;<sub><i>p</i></sub>"),
                     ", and the draws of a sample were divided by their sum, so that each ",
                     "sample of the group added up to 1 and each probability had mean ", mu,
                     " and a beta distribution."))
  used <- names(dists)[names(dists) %in% p$dist]
  out <- c(
    list(.pex_doc_h(3, "Probabilistic sensitivity analysis")),
    .pex_methods_psa_scenario(psa),
    list(.pex_doc_p("The probabilistic sensitivity analysis drew ", n_sim, " samples of ",
                    if (k == 1L) "the one parameter" else paste("the", k, "parameters"),
                    " with a distribution (Distribution and Uncertainty under Inputs), ",
                    if (is.null(psa$seed)) "without a seed" else
                      list("with seed ", format(psa$seed, scientific = FALSE), " (",
                           code("set.seed()"), " in R)"),
                    ", and ran the model once with each sample.",
                    if (identical(psa$sampling, "sobol")) {
                      paste0(" The uniform numbers behind the samples were Sobol points ",
                             "with the direction numbers of Joe and Kuo (2008), each ",
                             "parameter's shifted by a random 31-bit number (a random ",
                             "digital shift), so that the samples spread evenly over every ",
                             "parameter and pair of parameters and their means were ",
                             "unbiased.")
                    },
                    if (identical(psa$sampling, "latin")) {
                      paste0(" The samples formed a Latin hypercube (McKay, Beckman and ",
                             "Conover, 1979): for each parameter, the interval from 0 to 1 ",
                             "was split into ", n_sim, " equal parts, each sample took a ",
                             "uniform random number in one of them, and the parts were in a ",
                             "random order of their own for each parameter, so that each ",
                             "distribution was covered evenly.")
                    },
                    if (identical(psa$sampling, "antithetic")) {
                      paste0(" The samples came in antithetic pairs: each uniform random ",
                             "number was followed by one minus it, for every parameter at ",
                             "once, so that the errors of each pair largely cancel in the ",
                             "means.")
                    },
                    if (named) {
                      list(" Each value ", if (length(sizes) > 0L) {
                        "of a parameter with a named distribution "
                      }, "was drawn by inverse transform sampling, from a uniform random number:")
                    })),
    if (named) {
      c(list(eq(paste0("x^{(i)}_p = F_p^{-1}\\left(u^{(i)}_p\\right), \\qquad ",
                       "u^{(i)}_p \\sim \\mathrm{U}(0, 1)"),
                paste0("<i>x</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub> = <i>F</i><sub><i>p</i>",
                       "</sub><sup>&minus;1</sup>(<i>u</i><sup>(<i>i</i>)</sup><sub><i>p</i>",
                       "</sub>), &emsp; <i>u</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub> ~ ",
                       "U(0, 1)"))),
        where(list(math("x^{(i)}_p", "<i>x</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub>"),
                   " = the value of parameter ", math("p", "<i>p</i>"), " in sample ", i),
              list(math("F_p^{-1}", "<i>F</i><sub><i>p</i></sub><sup>&minus;1</sup>"),
                   " = the quantile function of its distribution")))
    },
    if (length(used) > 0L) {
      list(.pex_doc_p("With ", mu, " the value of a parameter and ", sigma, " its SE, the ",
                      "distributions were:"),
           do.call(.pex_doc_ul, dists[used]))
    },
    if (length(sizes) > 0L) {
      N <- psa$n_sim
      num <- \(x) formatC(x, format = "d", big.mark = ",")
      list(.pex_doc_p("The parameters of a set of samples (Samples for the PSA, under Inputs) ",
                      "took the values of one of its samples together, so they kept the ",
                      "correlations of the samples. The samples of each set were taken as the ",
                      code("custom()"), " distribution of the hesim package takes them:"),
           do.call(.pex_doc_ul, lapply(names(sizes), function(set) {
             n <- sizes[[set]]
             paste0(set, " (", num(n), " samples, ",
                    if (n < N) {
                      paste0("fewer than the PSA's ", num(N), "): samples drawn at random with ",
                             "replacement, so some were used more than once.")
                    } else if (n > N) {
                      paste0("more than the PSA's ", num(N), "): ", num(N), " of its samples ",
                             "drawn at random without replacement.")
                    } else {
                      paste0("as many as the PSA): each sample of the PSA took the sample of ",
                             "the set with the same number.")
                    })
           })))
    })
  cs <- psa$model$constraints
  if (!is.null(cs) && nrow(cs) > 0L) {
    out <- c(out, list(.pex_doc_p(
      "Every sample kept ", if (nrow(cs) == 1L) "the order " else "the orders ",
      paste(paste(cs$lower, "\u2264", cs$upper), collapse = ", "),
      ": a sample that broke one was drawn again, all its drawn parameters with new ",
      "independent uniform numbers, until it kept them, so that the samples came from the ",
      "parameters' joint distribution restricted to the orders (rejection sampling).")))
  }
  cr <- psa$model$correlations
  if (nrow(cr) > 0L) {
    out <- c(out,
             list(.pex_doc_p("The ", if (nrow(cr) == 1L) "correlation" else
               paste(nrow(cr), "correlations"), " between parameters (under Inputs) ",
               if (nrow(cr) == 1L) "was" else "were", " imposed with a Gaussian copula, as in ",
               "the heemod package: the uniform numbers of the correlated parameters were ",
               "turned into standard normal scores, multiplied by the Cholesky factor of their ",
               "correlation matrix and turned back into uniform numbers before the quantile ",
               "functions:"),
               eq("\\tilde u^{(i)} = \\Phi\\left(\\Phi^{-1}\\left(u^{(i)}\\right) U\\right), \\qquad U^\\top U = R",
                  paste0("<i>u&#771;</i><sup>(<i>i</i>)</sup> = &Phi;(&Phi;<sup>&minus;1</sup>(",
                         "<i>u</i><sup>(<i>i</i>)</sup>) <i>U</i>), &emsp; <i>U</i><sup>T</sup>",
                         "<i>U</i> = <i>R</i>"))),
             where(list(math("u^{(i)}", "<i>u</i><sup>(<i>i</i>)</sup>"), " = the uniform numbers ",
                        "of the correlated parameters in sample ", i, ", a row vector, and ",
                        math("\\Phi", "&Phi;"), " the standard normal distribution function"),
                   list(math("R", "<i>R</i>"), " = their correlation matrix, and ",
                        math("U", "<i>U</i>"), " its upper triangular Cholesky factor")),
             list(if (any(cr$kind == "rank")) {
               .pex_doc_p("The correlations between normal scores held exactly for normal ",
                          "parameters, between the logarithms of lognormal ones and between ",
                          "the normal scores of the others. Each rank correlation ",
                          math("\\rho", "<i>&rho;</i>"), " was first turned into the ",
                          "correlation of normal scores that gives it, ",
                          math("2 \\sin(\\pi \\rho / 6)",
                               "2 sin(&pi;<i>&rho;</i>/6)"),
                          ", so those pairs had exactly the given rank (Spearman) ",
                          "correlations, whatever their distributions.")
             } else {
               .pex_doc_p("Normal parameters then had exactly the given correlations, ",
                          "lognormal ones between their logarithms, and the others between ",
                          "their normal scores.")
             }))
  }
  if (!several) {
    return(c(out, list(.pex_doc_p("Intervals were the 2.5th and 97.5th percentiles of the ",
                                  "samples. With one strategy, there was nothing to compare."))))
  }
  targets <- .pex_evppi_targets(model, psa$n_sim)
  groups <- setdiff(names(targets$targets), "")
  # pex_evppi() regresses a group on its parameters whose samples vary: five
  # or more by a Gaussian process (D93), two to four by a tensor product of
  # splines, and one or none as a single parameter.
  sizes <- vapply(targets$targets[groups], \(g) length(.pex_evppi_varying(psa$params, g)), 0L)
  tensor <- any(sizes >= 2L & sizes <= 4L)
  gp <- any(sizes > 4L)
  left_out <- targets$left_out
  nmb <- math(nmb_i, paste0("NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;)"))
  sum_i <- "\\frac{1}{n} \\sum_{i=1}^{n}"
  sum_i_html <- "(1/<i>n</i>) &sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup>"
  c(out,
    list(.pex_doc_p("Intervals were the 2.5th and 97.5th percentiles of the samples. ",
                    "Cost-effectiveness planes showed the incremental costs and QALYs of each ",
                    "strategy against ", comparator, " in each sample."),
         .pex_doc_p("Acceptability curves gave the share of the samples in which each strategy ",
                    "had the highest net monetary benefit (ties went to the strategy listed ",
                    "first), at ", length(wtp), " thresholds ", math("\\lambda", "&lambda;"),
                    " from ", money(min(wtp)), " to ", money(max(wtp)), " per QALY:"),
         eq(paste0(nmb_i, " = \\lambda\\, Q^{(i)}_j - C^{(i)}_j"),
            paste0("NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;) = &lambda; <i>Q</i><sup>",
                   "(<i>i</i>)</sup><sub><i>j</i></sub> &minus; <i>C</i><sup>(<i>i</i>)</sup><sub>",
                   "<i>j</i></sub>")),
         eq(paste0("P_j(\\lambda) = ", sum_i, " \\mathbf{1}\\left[j = \\arg\\max_k ",
                   "\\mathrm{NMB}^{(i)}_k(\\lambda)\\right]"),
            paste0("<i>P</i><sub><i>j</i></sub>(&lambda;) = ", sum_i_html, " <b>1</b>[<i>j</i> ",
                   "= arg max<sub><i>k</i></sub> NMB<sup>(<i>i</i>)</sup><sub><i>k</i></sub>",
                   "(&lambda;)]"))),
    where(list(nmb, " = the net monetary benefit of strategy ", j, " in sample ", i, ", from ",
               "its QALYs ", math("Q^{(i)}_j", "<i>Q</i><sup>(<i>i</i>)</sup><sub><i>j</i></sub>"),
               " and costs ", math("C^{(i)}_j", "<i>C</i><sup>(<i>i</i>)</sup><sub><i>j</i></sub>")),
          list(math("\\arg\\max_k", "arg max<sub><i>k</i></sub>"), " = the strategy with the ",
               "highest net monetary benefit in the sample, the first listed if several tie, ",
               "and ", math("\\mathbf{1}[\\cdot]", "<b>1</b>[&middot;]"), " = 1 when its ",
               "condition holds and 0 otherwise"),
          list(math("n", "<i>n</i>"), " = ", n_sim, ", the number of samples")),
    list(.pex_doc_p("The expected loss of each strategy (Alarid-Escudero et al., 2019) was the ",
                    "net monetary benefit given up, on average over the samples, by choosing it ",
                    "rather than the best strategy of each sample. The strategy with the lowest ",
                    "expected loss is optimal, and its loss is the expected value of perfect ",
                    "information (EVPI):"),
         eq(paste0("\\mathrm{EL}_j(\\lambda) = ", sum_i, " \\left(\\max_k ",
                   "\\mathrm{NMB}^{(i)}_k(\\lambda) - ", nmb_i, "\\right)"),
            paste0("EL<sub><i>j</i></sub>(&lambda;) = ", sum_i_html, " (max<sub><i>k</i></sub> ",
                   "NMB<sup>(<i>i</i>)</sup><sub><i>k</i></sub>(&lambda;) &minus; NMB<sup>(<i>i",
                   "</i>)</sup><sub><i>j</i></sub>(&lambda;))")),
         eq(paste0("\\mathrm{EVPI}(\\lambda) = ", sum_i, " \\max_j ", nmb_i, " - \\max_j ",
                   sum_i, " ", nmb_i),
            paste0("EVPI(&lambda;) = ", sum_i_html, " max<sub><i>j</i></sub> NMB<sup>(<i>i</i>)",
                   "</sup><sub><i>j</i></sub>(&lambda;) &minus; max<sub><i>j</i></sub> ",
                   sum_i_html, " NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;)")),
         .pex_doc_p("The expected value of partial perfect information (EVPPI) at ",
                    money(s$wtp), " per QALY was estimated for each parameter with a ",
                    "distribution",
                    if (length(groups) > 0L) {
                      paste0(" and for the group", if (length(groups) > 1L) "s",
                             " of parameters ", .pex_and(groups))
                    },
                    ", from the samples by regression (Strong, Oakley and Brennan, 2014): the ",
                    "incremental net monetary benefit of each strategy against ", comparator,
                    " was regressed on the parameter",
                    if (length(groups) > 0L) " (or on the parameters of the group)",
                    ", and the fitted values estimate its expected value given the parameter:"),
         eq(paste0("\\mathrm{EVPPI}_\\phi = ", sum_i, " \\max_j \\hat g_j\\left(\\phi^{(i)}\\right)",
                   " - \\max_j ", sum_i, " \\hat g_j\\left(\\phi^{(i)}\\right)"),
            paste0("EVPPI<sub>&phi;</sub> = ", sum_i_html, " max<sub><i>j</i></sub> <i>g&#770;</i>",
                   "<sub><i>j</i></sub>(&phi;<sup>(<i>i</i>)</sup>) &minus; max<sub><i>j</i></sub> ",
                   sum_i_html, " <i>g&#770;</i><sub><i>j</i></sub>(&phi;<sup>(<i>i</i>)</sup>)"))),
    where(list(math("\\phi^{(i)}", "&phi;<sup>(<i>i</i>)</sup>"), " = the value of the ",
               "parameter", if (length(groups) > 0L) ", or of the parameters of the group,",
               " in sample ", i),
          list(math("\\hat g_j", "<i>g&#770;</i><sub><i>j</i></sub>"), " = the fitted ",
               "incremental net monetary benefit of strategy ", j, ", with ",
               math("\\hat g_0 = 0", "<i>g&#770;</i><sub>0</sub> = 0"), " for the comparator")),
    list(.pex_doc_p("The regression was a penalised cubic regression spline with 10 knots, or ",
                    "a straight line, whichever had the lower generalised cross-validation ",
                    "score with a factor of 1.4 on the degrees of freedom (as ",
                    code("mgcv::gam()"), " with ", code("bs = \"cr\""), " and ",
                    code("gamma = 1.4"), ")",
                    if (tensor) {
                      paste0("; a group", if (gp) " of two to four parameters",
                             " was regressed on the tensor product of its parameters' ",
                             "splines, with 5 knots each (4 with four parameters)")
                    },
                    if (gp) {
                      list(if (tensor) ", and " else "; ",
                           "a group of five or more by Gaussian process regression with a ",
                           "linear mean, squared exponential correlations and a nugget, ",
                           "each parameter rescaled to 0 to 1 (as ", code("voi::evppi()"),
                           " does with ", code("method = \"gp\""), ")",
                           if (psa$n_sim > 5000) ", from the first 5,000 samples")
                    },
                    ". A single parameter with fewer than 10 distinct values in the samples ",
                    "had one knot per value, and one with fewer than 4 was fitted by the mean ",
                    "at each value. A parameter whose knots were more than a million times ",
                    "further apart in one place than in another (spread over many orders of ",
                    "magnitude) had its spline built on the ranks of its values. The estimates ",
                    "vary with the samples."),
         if (nrow(left_out) > 0L) {
           .pex_doc_p(paste0("The group ", left_out$group, " (", left_out$parameters,
                             " parameters) was left out: it needs at least ",
                             format(left_out$samples, big.mark = ","), " samples, and the ",
                             "analysis had ", n_sim, ".", collapse = " "))
         },
         if (!is.null(evppi_curve)) {
           thresholds <- sort(unique(evppi_curve$wtp))
           .pex_doc_p("The EVPPI was also estimated at ", length(thresholds), " thresholds from ",
                      money(min(thresholds)), " to ", money(max(thresholds)), " per QALY, ",
                      "the regressions fitted again at each threshold, so that its value at a ",
                      "threshold is the one estimated there (", code("pex_evppi_curve()"), ").")
         }),
    .pex_methods_evsi(c(evsi, enbs), comparator, money),
    .pex_methods_se(psa, c(evsi, enbs), evppi_se, gp),
    list(.pex_doc_p(if (population == 1) "The values of information were per person." else
           paste0("The values of information were for a population of ",
                  .pex_fmt(population, 0), " people: the values per person times the ",
                  "population (Rothery et al., 2020)."))),
    .pex_methods_enbs(enbs, population, s$currency),
    list(.pex_doc_p("Convergence was shown by the mean incremental net monetary benefit of ",
                    "each strategy against ", comparator, " at ", money(s$wtp), " per QALY as ",
                    "samples were added, with its 95% Monte Carlo interval (the mean plus or ",
                    "minus 1.96 standard errors).")))
}

# The studies of results of pex_evsi() and pex_enbs() (D106, D107), each once
# (a study given twice, as a value and as a net benefit, has the same sizes,
# design, parameters, standard deviation, threshold and seed), and whether
# each has standard errors (in either result, D108).
.pex_methods_studies <- function(evsi) {
  same <- lapply(evsi, \(e) c(list(e$n), attributes(e)[c("design", "parameters", "sd", "wtp",
                                                          "seed")]))
  first <- vapply(same, \(x) Position(\(y) identical(x, y), same), integer(1))
  given <- vapply(evsi, \(e) !is.null(e[["se"]]), logical(1))
  keep <- which(first == seq_along(evsi))
  list(studies = evsi[keep], se = vapply(keep, \(k) any(given[first == k]), logical(1)))
}

# The value of each study estimated from the PSA by pex_evsi() (D106): the
# regression, how the statistic of each design used was simulated, the random
# numbers and a table of the studies, which says which have standard errors
# when only some have them. `evsi` may also hold results of pex_enbs()
# (D107), whose studies are described in the same way; a study given twice is
# described once. NULL without studies.
.pex_methods_evsi <- function(evsi, comparator, money) {
  if (length(evsi) == 0L) return(NULL)
  found <- .pex_methods_studies(evsi)
  evsi <- found$studies
  math <- .pex_doc_math
  code <- .pex_doc_code
  i <- math("i", "<i>i</i>")
  j <- math("j", "<i>j</i>")
  m <- math("m", "<i>m</i>")
  u <- math("u^{(i)}", "<i>u</i><sup>(<i>i</i>)</sup>")
  designs <- vapply(evsi, attr, "", "design")
  counts <- any(designs %in% c("binary", "trial_binary"))
  means <- any(designs %in% c("normal_known", "trial_normal"))
  events <- any(designs == "poisson")
  gammas <- any(designs == "gamma_known")
  times <- any(designs %in% c("survival", "trial_survival"))
  trial <- any(designs %in% c("trial_binary", "trial_normal"))
  seeds <- lapply(evsi, attr, "seed")
  sum_i <- "\\frac{1}{n} \\sum_{i=1}^{n}"
  sum_i_html <- "(1/<i>n</i>) &sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup>"
  g_t <- "\\hat g_j\\left(T^{(i)}\\right)"
  g_t_html <- "<i>g&#770;</i><sub><i>j</i></sub>(<i>T</i><sup>(<i>i</i>)</sup>)"
  studies <- data.frame(
    Study = unname(.pex_evsi_labels[designs]),
    Parameters = vapply(evsi, \(e) paste(attr(e, "parameters"), collapse = ", "), ""),
    # Without thousands separators, which would read as separators of sizes.
    People = vapply(evsi, function(e) {
      paste0(paste(format(e$n, scientific = FALSE, trim = TRUE), collapse = ", "),
             if (.pex_study_groups(e) == 2) " per group",
             if (attr(e, "design") %in% .pex_evsi_followup_designs) {
               paste0(", each followed for ", .pex_num_label(attr(e, "followup"), 6),
                      if (attr(e, "followup") == 1) " year" else " years")
             },
             if (attr(e, "design") == "trial_survival") {
               paste0(", comparator's event rate ", .pex_num_label(attr(e, "rate"), 6),
                      " per year")
             })
    }, ""),
    `Standard deviation` = vapply(evsi, function(e) {
      if (is.null(attr(e, "sd"))) "-" else .pex_num_label(attr(e, "sd"), 6)
    }, ""),
    Threshold = vapply(evsi, \(e) money(attr(e, "wtp")), ""),
    Seed = vapply(seeds, \(x) if (is.null(x)) "none" else format(x, scientific = FALSE), ""),
    check.names = FALSE)
  some_se <- length(unique(found$se)) > 1L
  if (some_se) studies[["Standard errors"]] <- ifelse(found$se, "yes", "no")
  k <- nrow(studies)
  c(list(.pex_doc_p("The expected value of sample information (EVSI) of ",
                    if (k == 1L) "the study" else paste("the", k, "studies"), " below was ",
                    "estimated from the samples by regression (Strong, Oakley, Brennan and ",
                    "Breeze, 2015): for each sample, the study's data were simulated from the ",
                    "sample's values of the parameters it informs and summed up in a statistic ",
                    "that holds all their information, and the incremental net monetary benefit ",
                    "of each strategy against ", comparator, " was regressed on the statistic as ",
                    "for the EVPPI",
                    if (trial) {
                      paste(" (on the statistics of the two groups of a trial as on a group of",
                            "two parameters)")
                    },
                    ":"),
         .pex_doc_eq(paste0("\\mathrm{EVSI} = ", sum_i, " \\max_j ", g_t, " - \\max_j ", sum_i,
                            " ", g_t),
                     paste0("EVSI = ", sum_i_html, " max<sub><i>j</i></sub> ", g_t_html,
                            " &minus; max<sub><i>j</i></sub> ", sum_i_html, " ", g_t_html))),
    .pex_doc_where(
      list(math("T^{(i)}", "<i>T</i><sup>(<i>i</i>)</sup>"), " = the study's statistic in ",
           "sample ", i, ", drawn by inverse transform sampling from a uniform random number ",
           u, " (one for each group of a trial): ",
           if (counts) {
             list("for a count, the number of people with an event among ", m, ", ",
                  math("F^{-1}_{m,\\,p^{(i)}}\\left(u^{(i)}\\right)",
                       paste0("<i>F</i><sup>&minus;1</sup><sub><i>m</i>, <i>p</i><sup>(<i>i</i>)",
                              "</sup></sub>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", the quantile function of the binomial distribution with ", m, " people and ",
                  "the probability's value ", math("p^{(i)}", "<i>p</i><sup>(<i>i</i>)</sup>"),
                  " in sample ", i)
           },
           if (counts && (means || events || gammas)) "; ",
           if (means) {
             list("for a measurement, the mean of ", m, " measurements with standard deviation ",
                  math("\\sigma", "&sigma;"), ", ",
                  math(paste("\\theta^{(i)} + \\frac{\\sigma}{\\sqrt{m}}\\,",
                             "\\Phi^{-1}\\left(u^{(i)}\\right)"),
                       paste0("&theta;<sup>(<i>i</i>)</sup> + (&sigma;/&radic;<i>m</i>) ",
                              "&Phi;<sup>&minus;1</sup>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", with ", math("\\theta^{(i)}", "&theta;<sup>(<i>i</i>)</sup>"), " the ",
                  "parameter's value in sample ", i, " and ", math("\\Phi", "&Phi;"), " the ",
                  "standard normal distribution function")
           },
           if (means && (events || gammas)) "; ",
           if (events) {
             list("for events, the number among ", m, " people followed for ",
                  math("f", "<i>f</i>"), " years each, ",
                  math("F^{-1}_{m f \\lambda^{(i)}}\\left(u^{(i)}\\right)",
                       paste0("<i>F</i><sup>&minus;1</sup><sub><i>m f</i> &lambda;<sup>(<i>i",
                              "</i>)</sup></sub>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", the quantile function of the Poisson distribution with mean ",
                  math("m f \\lambda^{(i)}", "<i>m f</i> &lambda;<sup>(<i>i</i>)</sup>"),
                  ", with ", math("\\lambda^{(i)}", "&lambda;<sup>(<i>i</i>)</sup>"),
                  " the rate's value per year in sample ", i)
           },
           if (events && gammas) "; ",
           if (gammas) {
             list("for a positive measurement such as a cost, the mean of ", m,
                  " gamma-distributed measurements with mean ",
                  math("\\theta^{(i)}", "&theta;<sup>(<i>i</i>)</sup>"),
                  " and standard deviation ", math("\\sigma", "&sigma;"),
                  ", drawn from the gamma distribution with shape ",
                  math("m \\left(\\theta^{(i)}\\right)^2 / \\sigma^2",
                       "<i>m</i> (&theta;<sup>(<i>i</i>)</sup>)<sup>2</sup> / &sigma;<sup>2</sup>"),
                  " and rate ",
                  math("m \\, \\theta^{(i)} / \\sigma^2",
                       "<i>m</i> &theta;<sup>(<i>i</i>)</sup> / &sigma;<sup>2</sup>"),
                  " by its quantile function")
           },
           if ((counts || means || events || gammas) && times) "; ",
           if (times) {
             list("for a time to an event, the estimated logarithm of the rate ",
                  math("\\lambda^{(i)}", "&lambda;<sup>(<i>i</i>)</sup>"),
                  " (or, in a trial of two groups, of the hazard ratio) among ", m,
                  " people followed for ", math("f", "<i>f</i>"), " years, ",
                  math("\\log \\lambda^{(i)} + \\Phi^{-1}\\left(u^{(i)}\\right) / \\sqrt{d}",
                       paste0("log &lambda;<sup>(<i>i</i>)</sup> + &Phi;<sup>&minus;1</sup>",
                              "(<i>u</i><sup>(<i>i</i>)</sup>) / &radic;<i>d</i>")),
                  ", with ", math("d = m \\left(1 - e^{-\\lambda^{(i)} f}\\right)",
                                  paste0("<i>d</i> = <i>m</i> (1 &minus; <i>e</i><sup>&minus;",
                                         "&lambda;<sup>(<i>i</i>)</sup> <i>f</i></sup>)")),
                  " the events expected (in a trial, the variance ",
                  math("1/d_0 + 1/d_1", "1/<i>d</i><sub>0</sub> + 1/<i>d</i><sub>1</sub>"),
                  " of the two groups' expected events in place of ",
                  math("1/d", "1/<i>d</i>"), "), the large-sample distribution of the ",
                  "exponential model's estimate")
           }),
      list(math("\\hat g_j", "<i>g&#770;</i><sub><i>j</i></sub>"), " = the fitted incremental ",
           "net monetary benefit of strategy ", j, " given the statistic, with ",
           math("\\hat g_0 = 0", "<i>g&#770;</i><sub>0</sub> = 0"), " for the comparator"),
      list(m, " = the number of people in the study (in each group of a trial)")),
    list(.pex_doc_p("The uniform numbers were the same for every number of people, so that the ",
                    "sizes were compared on the same data, and followed those of the PSA: after ",
                    code("set.seed()"), " with the study's seed (in the table), as many were ",
                    "skipped as the PSA had samples times parameters, so that the study's data ",
                    "were independent of the parameters' values.",
                    if (any(vapply(seeds, is.null, logical(1)))) {
                      " A study without a seed continued the session's random numbers instead."
                    }),
         if (any(designs == "trial_binary")) {
           .pex_doc_p("When the count of one group of a trial took fewer than five distinct ",
                      "values in the samples, the net benefit was regressed on the other count ",
                      "separately for each of its values.")
         },
         .pex_doc_table(studies, if (some_se) "llllrll" else "llllrl",
                        caption = "Studies of the expected value of sample information",
                        code = 2L)))
}

# How the standard errors of the EVPPIs (when `evppi_se` is TRUE) and of the
# EVSI of the studies in `evsi` that have them were estimated (D108), as in
# .pex_methods_evsi() for the studies. NULL when none has them.
.pex_methods_se <- function(psa, evsi, evppi_se, gp = FALSE) {
  found <- .pex_methods_studies(evsi)
  k <- sum(found$se)
  if (!evppi_se && k == 0L) return(NULL)
  studies <- if (k > 0L) {
    paste("the EVSI of", if (length(found$se) == 1L) "the study" else if (all(found$se))
      "each study" else "the studies so marked in the table")
  }
  # The seeds of the estimates with standard errors: the PSA's for the
  # EVPPIs, a study's for its EVSI.
  seeds <- c(if (evppi_se) list(psa$seed), lapply(found$studies[found$se], attr, "seed"))
  unseeded <- vapply(seeds, is.null, logical(1))
  code <- .pex_doc_code
  list(.pex_doc_p(
    "The standard error of ", paste(c(if (evppi_se) "each EVPPI", studies), collapse = " and of "),
    " was estimated as in Strong, Oakley and Brennan (2014), as ", code("voi::evppi()"), " and ",
    code("voi::evsi()"), " do with ", code("se = TRUE"), ": 1,000 sets of each regression's ",
    "coefficients were drawn from their approximate posterior distribution, normal with the ",
    "fitted coefficients as mean and their covariance given the fit's penalties and residual ",
    "variance, and the standard error was the standard deviation of the values of information ",
    "that the sets' fitted values gave.",
    if (evppi_se && gp) {
      " A group of five or more parameters, a Gaussian process, had no standard error."
    },
    if (!all(unseeded)) {
      list(" The draws of each estimate started from the same random numbers, those after ",
           "the PSA's samples", if (k > 0L) " (and after a study's data, for its EVSI)",
           " following ", code("set.seed()"), " with the PSA's seed",
           if (k > 0L) " (the study's, for its EVSI)", ", so that they could be reproduced.")
    },
    if (any(unseeded)) " Without a seed, the draws continued the session's random numbers.",
    " The standard errors show how precisely the samples determine the regressions, not the ",
    "estimates' bias."))
}

# The net benefit of each study from pex_enbs() (D107), for the `population`
# of the values of information: the equation, how the best size was chosen
# and a table of the studies' costs. NULL without one.
.pex_methods_enbs <- function(enbs, population, currency) {
  if (length(enbs) == 0L) return(NULL)
  math <- .pex_doc_math
  trial <- any(vapply(enbs, \(e) isTRUE(.pex_study_groups(e) == 2), logical(1)))
  study <- c(.pex_evsi_labels, given = "Estimated elsewhere")
  cost <- \(e, a) .pex_cost_text(attr(e, a), currency)
  costs <- data.frame(
    Study = unname(study[vapply(enbs, attr, "", "design")]),
    Parameters = vapply(enbs, \(e) paste(attr(e, "parameters"), collapse = ", "), ""),
    `Cost to set up` = vapply(enbs, cost, "", "setup_cost"),
    `Cost per person` = vapply(enbs, cost, "", "cost_per_person"),
    check.names = FALSE)
  # Studies whose ENBS was smoothed over the sizes (D213), and how.
  smoothed <- vapply(enbs, \(e) !is.null(attr(e, "smooth")), logical(1))
  smooth_text <- list(paste0("by a penalised cubic regression spline of the ENBS on the ",
                             "logarithm of the size, with at most six knots at evenly spaced ",
                             "sizes and its penalty chosen by generalised cross-validation, ",
                             "as "),
                      .pex_doc_code("voi::enbs(smooth = TRUE)"),
                      " smooths it (with a thin plate spline of the size there)")
  # The costs' 95% intervals (D109), "-" for a known cost.
  uncertain <- any(vapply(enbs, \(e) !is.null(e[["enbs_sd"]]), logical(1)))
  known_se <- any(vapply(enbs, \(e) !is.null(e[["se"]]) && is.null(e[["enbs_sd"]]), logical(1)))
  if (uncertain) {
    interval <- function(e, a) {
      range <- attr(e, paste0(a, "_range"))
      if (is.null(range)) return("-")
      paste(.pex_cost_text(range[1L], currency), "to", .pex_cost_text(range[2L], currency))
    }
    costs[["95% interval of the setup cost"]] <- vapply(enbs, interval, "", "setup_cost")
    costs[["95% interval of the cost per person"]] <- vapply(enbs, interval, "",
                                                              "cost_per_person")
  }
  c(list(.pex_doc_p("The expected net benefit of sampling (ENBS) of each number of people in ",
                    if (length(enbs) == 1L) "the study" else "each study", " was its EVSI for ",
                    "the population less its cost (Ades, Lu and Claxton, 2004):"),
         .pex_doc_eq(paste0("\\mathrm{ENBS}(m) = N \\, \\mathrm{EVSI}(m) - (C + c",
                            if (trial) " \\, k", " \\, m)"),
                     paste0("ENBS(<i>m</i>) = <i>N</i> EVSI(<i>m</i>) &minus; (<i>C</i> + ",
                            "<i>c</i>", if (trial) " <i>k</i>", " <i>m</i>)"))),
    .pex_doc_where(
      list(math("N", "<i>N</i>"), " = the population of the values of information, ",
           .pex_fmt(population, 0), " people"),
      list(math("\\mathrm{EVSI}(m)", "EVSI(<i>m</i>)"), " = the EVSI per person of a study ",
           "of ", math("m", "<i>m</i>"), " people", if (trial) " (in each group of a trial)"),
      list(math("C", "<i>C</i>"), " = the cost of setting up the study"),
      list(math("c", "<i>c</i>"), " = the cost of each person in the study"),
      if (trial) {
        list(math("k", "<i>k</i>"), " = the number of groups: 2 for a trial and 1 otherwise")
      }),
    list(.pex_doc_p(if (all(smoothed)) {
                      list(paste0("The ENBS", if (length(enbs) > 1L) " of each study",
                                  " was smoothed over the sizes, "),
                           smooth_text,
                           paste0(". The best size was the whole number of people, from the ",
                                  "smallest size estimated to the largest, with the highest ",
                                  "smoothed ENBS, and the sizes whose smoothed ENBS was within ",
                                  "5% of the highest were reported as nearly as good, as the ",
                                  "estimates vary with the samples. "))
                    } else {
                      list(paste0("The best size was the size estimated with the highest ENBS ",
                                  "(the smallest of tied sizes), and the sizes whose ENBS was ",
                                  "within 5% of the highest were reported as nearly as good, ",
                                  "as the estimates vary with the samples. "),
                           if (any(smoothed)) {
                             list("For the studies whose ENBS was smoothed over the sizes, ",
                                  smooth_text,
                                  paste0(", the best size was the whole number of people with ",
                                         "the highest smoothed ENBS, and the sizes near it ",
                                         "were read off the same curve. "))
                           })
                    },
                    "A study was worth its cost only when its ENBS was above 0.",
                    if (!uncertain) " The costs were taken as known.",
                    if (known_se && !uncertain) {
                      " The standard error of an ENBS was that of its population EVSI."
                    } else if (known_se) {
                      paste(" Where the costs were known, the standard error of an ENBS was",
                            "that of its population EVSI.")
                    })),
    if (uncertain) .pex_methods_enbs_sd(trial),
    list(.pex_doc_table(costs, paste0("llrr", if (uncertain) "rr"),
                        caption = "Costs of the studies", code = 2L)))
}

# How the standard deviations of uncertain costs and of the ENBS, and the
# probability that a study was worth its cost, were worked out (D109), with
# `trial` TRUE when a study is a trial of two groups.
.pex_methods_enbs_sd <- function(trial) {
  math <- .pex_doc_math
  c(list(.pex_doc_p("A cost given as a 95% interval was taken as normal, with a standard ",
                    "deviation of the interval's width over 3.92. The costs and, where it had ",
                    "a standard error, the population EVSI were taken as independent, and the ",
                    "probability that a study was worth its cost was that of an ENBS above 0 ",
                    "under a normal distribution, as ", .pex_doc_code("voi::enbs()"),
                    " works it out (Jackson and Heath, 2024):"),
         .pex_doc_eq(paste0("P(m) = \\Phi\\left(\\frac{\\mathrm{ENBS}(m)}{\\sigma(m)}\\right), ",
                            "\\qquad \\sigma(m) = \\sqrt{N^2 \\, \\mathrm{SE}(m)^2 + ",
                            "\\sigma_C^2 + (\\sigma_c", if (trial) " \\, k", " \\, m)^2}"),
                     paste0("<i>P</i>(<i>m</i>) = &Phi;(ENBS(<i>m</i>) / &sigma;(<i>m</i>)), ",
                            "&emsp; &sigma;(<i>m</i>) = &radic;[<i>N</i><sup>2</sup> ",
                            "SE(<i>m</i>)<sup>2</sup> + &sigma;<sub><i>C</i></sub><sup>2</sup> + ",
                            "(&sigma;<sub><i>c</i></sub>", if (trial) " <i>k</i>",
                            " <i>m</i>)<sup>2</sup>]"))),
    .pex_doc_where(
      list(math("P(m)", "<i>P</i>(<i>m</i>)"), " = the probability that a study of ",
           math("m", "<i>m</i>"), " people", if (trial) " (in each group of a trial)",
           " was worth its cost"),
      list(math("\\Phi", "&Phi;"), " = the standard normal distribution function"),
      list(math("\\mathrm{SE}(m)", "SE(<i>m</i>)"), " = the standard error of ",
           math("\\mathrm{EVSI}(m)", "EVSI(<i>m</i>)"), ", 0 where it was not estimated"),
      list(math("\\sigma_C", "&sigma;<sub><i>C</i></sub>"),
           " = the standard deviation of the setup cost, 0 when it was known"),
      list(math("\\sigma_c", "&sigma;<sub><i>c</i></sub>"),
           " = the standard deviation of the cost per person, 0 when it was known")))
}

# The scenario of a PSA (D92): its changes and, for its changes of uniform
# parameters and of parameters drawn from sets of samples (D127), that the
# samples did not use them. NULL for the base case.
.pex_methods_psa_scenario <- function(psa) {
  if (is.null(psa$scenario)) return(NULL)
  code <- .pex_doc_code
  num <- \(v) .pex_num_label(v, 6)
  sc <- psa$model$scenarios
  rows <- sc[sc$scenario == psa$scenario, , drop = FALSE]
  ch <- .pex_scenario_changes(psa$model)
  uniform <- .pex_uniform_changes(psa$model, ch[ch$scenario == psa$scenario, , drop = FALSE])
  drawn <- .pex_samples_changes(psa$model, ch[ch$scenario == psa$scenario, , drop = FALSE])
  c(list(.pex_doc_p("The probabilistic sensitivity analysis was of a scenario, ", psa$scenario,
                    ": the base case with the changes below. A parameter whose value the ",
                    "scenario changed kept its distribution and standard error, centred on ",
                    "its value in the scenario (its mean; its median for lognormal and its ",
                    "mode for triangular and PERT distributions)."),
         .pex_doc_table(data.frame(Change = rows$input, Value = rows$value),
                        caption = "Changes of the scenario", code = 2L)),
    if (nrow(uniform) > 0L) {
      list(.pex_doc_p(lapply(seq_len(nrow(uniform)), function(i) {
        list(if (i > 1L) " ", "The scenario's value of ", code(uniform$parameter[i]), " (",
             num(uniform$value[i]), ") was not used: its uniform distribution was drawn from ",
             num(uniform$min[i]), " to ", num(uniform$max[i]), " whatever its value.")
      })))
    },
    if (nrow(drawn) > 0L) {
      list(.pex_doc_p(lapply(seq_len(nrow(drawn)), function(i) {
        list(if (i > 1L) " ", "The scenario's value of ", code(drawn$parameter[i]), " (",
             num(drawn$value[i]), ") was not used: it was drawn from the samples of the set ",
             drawn$set[i], " whatever its value.")
      })))
    })
}

# The severity of the condition (D223), when the analysis settings give the
# general population's expected QALYs: the QALY shortfall, NICE's weights and
# the weighted ICER, with the base case's values.
.pex_methods_severity <- function(res) {
  model <- res$model
  g <- model$analysis_settings$general_qalys
  if (!isTRUE(is.finite(g))) return(NULL)
  math <- .pex_doc_math
  out <- list(.pex_doc_h(2, "Severity of the condition"))
  sev <- tryCatch(pex_severity(res), error = function(e) conditionMessage(e))
  if (is.character(sev)) {
    return(c(out, list(.pex_doc_p(sub("^pex_severity\\(\\): ", "", sev),
                                  " The severity of the condition was not computed."))))
  }
  q_gen <- math("Q_{\\mathrm{gen}}", "<i>Q</i><sub>gen</sub>")
  q_cur <- math("Q_{\\mathrm{cur}}", "<i>Q</i><sub>cur</sub>")
  c(out, list(
    .pex_doc_p("The severity of the condition was measured by the QALY shortfall (NICE, 2022): ",
               "how many of the expected QALYs of the general population of the same age and ",
               "sex over the rest of their lives the people lose under current care (",
               sev$comparator, "):"),
    .pex_doc_eq(paste0("\\mathrm{AS} = Q_{\\mathrm{gen}} - Q_{\\mathrm{cur}}, \\qquad ",
                       "\\mathrm{PS} = \\frac{\\mathrm{AS}}{Q_{\\mathrm{gen}}}"),
                paste0("AS = <i>Q</i><sub>gen</sub> &minus; <i>Q</i><sub>cur</sub>, &emsp; ",
                       "PS = AS / <i>Q</i><sub>gen</sub>"))),
    # Its two blocks (the word and the list) beside the others, not inside a
    # list of them (D417).
    .pex_doc_where(
      list(q_gen, " = the expected QALYs of the general population, ", .pex_fmt(g, 3),
           " (discounted as the model's QALYs)"),
      list(q_cur, " = the QALYs per person of current care in the base case, ",
           .pex_fmt(sev$comparator_qalys, 3)),
      list(math("\\mathrm{AS}, \\mathrm{PS}", "AS, PS"), " = the absolute and the ",
           "proportional QALY shortfall, here ", .pex_fmt(sev$absolute, 3), " and ",
           .pex_fmt(sev$proportional, 3))),
    list(.pex_doc_p("The QALYs gained against current care were weighted ",
               .pex_severity_rule(sev$weights), " (the higher weight when the two shortfalls ",
               "differed); the weight was ", format(sev$weight), ". The weighted ICER of a ",
               "strategy was its incremental cost over its weighted incremental QALYs:"),
    .pex_doc_eq("\\mathrm{ICER}_w = \\frac{\\Delta C}{w\\, \\Delta Q}",
                "ICER<sub><i>w</i></sub> = &Delta;<i>C</i> / (<i>w</i> &Delta;<i>Q</i>)")))
}

.pex_methods_budget <- function(model, psa = NULL, scenarios = NULL) {
  b <- .pex_budget(model)
  if (nrow(b) == 0L) return(NULL)
  des <- model$type == "des"
  out <- list(.pex_doc_h(2, "Budget impact"))
  problem <- .pex_budget_problem(model, b)
  if (!is.null(problem)) {
    return(c(out, list(.pex_doc_p(problem, ", so the budget impact was not computed."))))
  }
  prevalent <- .pex_budget_has_prevalent(model)
  math <- .pex_doc_math
  y <- math("y", "<i>y</i>")
  j <- math("j", "<i>j</i>")
  raw <- model$budget
  bi <- list(math("B_y", "<i>B</i><sub><i>y</i></sub>"), " = the cost in year ", y, " with one ",
             "mix, and ", math("\\mathrm{BI}_y", "BI<sub><i>y</i></sub>"), " = the budget ",
             "impact of year ", y)
  equation <- if (model$type == "decision_tree") {
    c(list(.pex_doc_p("The budget impact (Sullivan et al., 2014) was the cost of each year of ",
                      "the people who started each strategy in that year, with the current mix ",
                      "of treatments and with the new mix. A decision tree has no time, so the ",
                      "costs of a strategy were counted in the year people start it:"),
           .pex_doc_eq(paste0("B_y = \\sum_{j} n_{y,j}\\, \\kappa_j, \\qquad \\mathrm{BI}_y = ",
                              "B^{\\mathrm{new}}_y - B^{\\mathrm{current}}_y"),
                       paste0("<i>B</i><sub><i>y</i></sub> = &sum;<sub><i>j</i></sub> <i>n</i>",
                              "<sub><i>y</i>,<i>j</i></sub> &kappa;<sub><i>j</i></sub>, &emsp; ",
                              "BI<sub><i>y</i></sub> = <i>B</i><sup>new</sup><sub><i>y</i></sub> ",
                              "&minus; <i>B</i><sup>current</sup><sub><i>y</i></sub>"))),
      .pex_doc_where(
        list(math("n_{y,j}", "<i>n</i><sub><i>y</i>,<i>j</i></sub>"), " = the people starting ",
             "strategy ", j, " in year ", y, " with one mix (the table below)"),
        list(math("\\kappa_j", "&kappa;<sub><i>j</i></sub>"), " = the cost per person of ",
             "strategy ", j, ", its expected cost under Calculations"),
        bi))
  } else {
    a <- math("a", "<i>a</i>")
    # A simulation's costs per patient come from its years (D168).
    kappa <- if (des) {
      list(math("\\kappa_{j,a}", "&kappa;<sub><i>j</i>,<i>a</i></sub>"), " = the ",
           "undiscounted cost per patient of strategy ", j, " in year ", a, " after starting ",
           "it: the simulated patients' mean cost in that year of the simulation, 0 after its ",
           "last event")
    } else {
      list(math("\\kappa_{j,a}", "&kappa;<sub><i>j</i>,<i>a</i></sub>"), " = the ",
           "undiscounted cost per person of strategy ", j, " in year ", a, " after starting it: ",
           "the costs of its cycles in that year, with the within-cycle correction and one-off ",
           "costs, a cycle across the end of a year shared between the two years in proportion ",
           "to its time in each")
    }
    c(list(.pex_doc_p("The budget impact (Sullivan et al., 2014) was the cost of each year, ",
                      "undiscounted, of the people who started each strategy in that year and ",
                      "in the years before, with the current mix of treatments and with the new ",
                      "mix. The people who started in a year followed the ",
                      if (des) "simulation" else "model", " from its start:"),
           .pex_doc_eq(paste0("B_y = \\sum_{j} \\sum_{x=1}^{y} n_{x,j}\\, \\kappa_{j,\\,y-x+1}, ",
                              "\\qquad \\mathrm{BI}_y = B^{\\mathrm{new}}_y - ",
                              "B^{\\mathrm{current}}_y"),
                       paste0("<i>B</i><sub><i>y</i></sub> = &sum;<sub><i>j</i></sub> &sum;<sub>",
                              "<i>x</i>=1</sub><sup><i>y</i></sup> <i>n</i><sub><i>x</i>,<i>j</i>",
                              "</sub> &kappa;<sub><i>j</i>,<i>y</i>&minus;<i>x</i>+1</sub>, ",
                              "&emsp; BI<sub><i>y</i></sub> = <i>B</i><sup>new</sup><sub><i>y",
                              "</i></sub> ",
                              "&minus; <i>B</i><sup>current</sup><sub><i>y</i></sub>"))),
      .pex_doc_where(
        list(math("n_{x,j}", "<i>n</i><sub><i>x</i>,<i>j</i></sub>"), " = the people starting ",
             "strategy ", j, " in year ", math("x", "<i>x</i>"), " with one mix (the table ",
             "below)"),
        kappa, bi))
  }
  outcomes <- switch(
    model$type,
    decision_tree = paste("The life years and QALYs of each year were counted in the same way,",
                          "those of a strategy in the year people start it."),
    des = paste("The life years and QALYs of each year, undiscounted, were counted in the same",
                "way, from the simulated patients' mean life years and QALYs in each year of the",
                "simulation."),
    paste("The life years and QALYs of each year, undiscounted, were counted in the same way,",
          "from the life years and QALYs per person in each year after starting, and the people",
          "in each state at the end of each year from each strategy's trace at that time after",
          "starting, linear between cycles."))
  c(out, equation, list(.pex_doc_p(outcomes)),
    list(.pex_doc_table(data.frame(Year = .pex_report_num(raw$year), Strategy = raw$strategy,
                                   `People, current mix` = .pex_report_num(raw$current),
                                   `People, new mix` = .pex_report_num(raw$new),
                                   check.names = FALSE),
                        "rlrr", caption = "People starting each strategy each year")),
    # The people already in a state at the start (D222).
    if (prevalent) {
      list(.pex_doc_p("People already in a state at the start of the budget followed the ",
                      "model from that state, from its first cycle, as if they started the ",
                      "strategy then but without the values counted at the start: their costs, ",
                      "life years, QALYs and states in each year were added to those of the ",
                      "same year of the budget, with each mix."),
           .pex_doc_table(.pex_budget_prevalent_rows_table(model$budget_prevalent), "llrr",
                          caption = "People already in each state at the start"))
    },
    # The price changes and the scenarios of the budget table (D214).
    if (nrow(model$price_changes) > 0L) {
      list(.pex_doc_p("The costs of a cost category in a strategy changed with the year of ",
                      "the budget, whichever year people started in: from the year given ",
                      "below, they were multiplied by the multiplier, until a later year's ",
                      "change of the same category and strategy. The costs of the ",
                      "cost-effectiveness analysis did not change."),
           .pex_doc_table(.pex_price_changes_table(model$price_changes), "llrr",
                          caption = "Price changes"))
    },
    if (nrow(model$budget_scenarios) > 0L) {
      bs <- model$budget_scenarios
      bs <- bs[order(match(bs$scenario, unique(bs$scenario)), bs$year, bs$strategy), ,
               drop = FALSE]
      list(.pex_doc_p("Scenarios of the budget table changed the people starting each ",
                      "strategy, with the same costs per person: each scenario replaced the ",
                      "rows of the budget table of the same year and strategy, and kept its ",
                      "other rows."),
           .pex_doc_table(data.frame(Scenario = bs$scenario, Year = .pex_report_num(bs$year),
                                     Strategy = bs$strategy,
                                     `People, current mix` = .pex_report_num(bs$current),
                                     `People, new mix` = .pex_report_num(bs$new),
                                     check.names = FALSE),
                          "lrlrr", caption = "Scenarios of the budget table"))
    },
    # A simulation's PSA and scenario analysis keep no yearly costs (D168).
    if (des && !(is.null(psa) && is.null(scenarios))) {
      given <- c(if (!is.null(psa)) "the probabilistic sensitivity analysis",
                 if (!is.null(scenarios)) "the scenarios")
      list(.pex_doc_p("The budget impact of ", paste(given, collapse = " and of "), " was not ",
                      "computed: a simulation keeps the yearly costs of its base case only."))
    },
    if (prevalent && !(is.null(psa) && is.null(scenarios))) {
      given <- c(if (!is.null(psa)) "the probabilistic sensitivity analysis",
                 if (!is.null(scenarios)) "the scenarios")
      list(.pex_doc_p("The budget impact of ", paste(given, collapse = " and of "), " was not ",
                      "computed: the people already in a state at the start are counted in ",
                      "the base case only."))
    },
    # The PSA ran this version of the model (.pex_check_analyses()), so it
    # gives the budget impact when it kept enough years (D94).
    if (!des && !prevalent && !is.null(psa) &&
        is.null(.pex_psa_kept_problem(psa, max(b$year)))) {
      of_scenario <- if (is.null(psa$scenario)) "" else paste0(" of the scenario ", psa$scenario)
      list(.pex_doc_p("The budget impact was also computed for each sample of the ",
                      "probabilistic sensitivity analysis", of_scenario, ", with that ",
                      "sample's costs: the results give its mean over the samples, its 2.5th ",
                      "and 97.5th percentiles, and the share of samples in which it was above ",
                      "0 (the new mix cost more)."))
    },
    # The scenarios too ran this version of the model; the runs whose time
    # horizon is shorter than the budget have no budget impact (D95).
    if (!des && !is.null(scenarios)) {
      bia <- .pex_analysis_budget(scenarios, model)
      if (inherits(bia, "pex_budget_scenarios")) {
        short <- bia$totals$scenario[!is.na(bia$totals$note)]
        horizons <- if (length(short) == 1L) "horizon is" else "horizons are"
        if (length(short) == nrow(bia$totals) - 1L) {
          list(.pex_doc_p("The budget impact was not computed for the scenario",
                          if (length(short) > 1L) "s", " of the scenario analysis, ",
                          .pex_and(short), ", whose time ", horizons,
                          " shorter than the budget."))
        } else {
          list(.pex_doc_p("The budget impact was also computed for each scenario of the ",
                          "scenario analysis, with the costs of the scenario's model and the ",
                          "same people starting each strategy.",
                          if (length(short) > 0L) {
                            paste0(" It was not computed for ", .pex_and(short), ", whose time ",
                                   horizons, " shorter than the budget.")
                          }))
        }
      }
    })
}

# The CHEERS 2022 checklist at the end of the methods (D189).
.pex_methods_cheers <- function(model, analyses) {
  rows <- .pex_cheers_rows(model, analyses)
  label <- c(model = "Model", partly = "Partly", results = "Results", authors = "Authors")
  list(.pex_doc_h(2, "CHEERS 2022 checklist"),
       .pex_doc_p("What the model gives for each item of the CHEERS 2022 checklist ",
                  "(Husereau et al., 2022): \"Model\" where the model gives the item, ",
                  "\"Partly\" where the authors add to it, \"Results\" where the results ",
                  "of the analyses give it and \"Authors\" where the authors give it."),
       .pex_doc_table(data.frame(Item = rows$item, Topic = rows$topic,
                                 Source = unname(label[rows$source]), Note = rows$note,
                                 check.names = FALSE),
                      align = "rlll"))
}

.pex_methods_results <- function(res) {
  sm <- summary(res)
  c(list(.pex_doc_h(2, "Base-case results"),
         .pex_doc_p(paste(sm$interpretation, collapse = " "))),
    lapply(.pex_summary_tables(sm), function(t) .pex_doc_table(t$df, t$align, t$caption)))
}

.pex_methods_references <- function(model, analyses, population, calibration = NULL,
                                    dcea = NULL, prices = list()) {
  url <- .pex_doc_url
  b <- .pex_budget(model)
  # uk-spelling: off (published titles keep their spelling)
  refs <- list(
    ades = list(paste("Ades AE, Lu G, Claxton K. Expected value of sample information",
                      "calculations in medical decision modeling. Med Decis Making.",
                      "2004;24(2):207-227. "),
                url("https://doi.org/10.1177/0272989X04263162")),
    alarid_nonid = list(paste("Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.",
                              "Nonidentifiability in model calibration and implications for",
                              "medical decision making. Med Decis Making. 2018;38(7):810-821. "),
                        url("https://doi.org/10.1177/0272989X18792283")),
    alarid = list(paste("Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H. \"Time",
                        "traveling is just too dangerous\" but some methods are worth",
                        "revisiting: the advantages of expected loss curves over",
                        "cost-effectiveness acceptability curves and frontier. Value Health.",
                        "2019;22(5):611-618. "),
                  url("https://doi.org/10.1016/j.jval.2019.02.008")),
    briggs = list(paste("Briggs AH, Weinstein MC, Fenwick EAL, Karnon J, Sculpher MJ, Paltiel",
                        "AD. Model parameter estimation and uncertainty: a report of the",
                        "ISPOR-SMDM Modeling Good Research Practices Task Force-6. Value",
                        "Health. 2012;15(6):835-842. "),
                  url("https://doi.org/10.1016/j.jval.2012.04.014")),
    elbasha = list(paste("Elbasha EH, Chhatwal J. Theoretical foundations and practical",
                         "applications of within-cycle correction methods. Med Decis Making.",
                         "2016;36(1):115-131. "),
                   url("https://doi.org/10.1177/0272989X15585121")),
    husereau = list(paste("Husereau D, Drummond M, Augustovski F, et al. Consolidated Health",
                          "Economic Evaluation Reporting Standards 2022 (CHEERS 2022) statement:",
                          "updated reporting guidance for health economic evaluations. Value",
                          "Health. 2022;25(1):3-9. "),
                    url("https://doi.org/10.1016/j.jval.2021.11.1351")),
    jackson = list(paste("Jackson C, Heath A. voi: Expected Value of Information. R package",
                         "version 1.0.3; 2024. "),
                   url("https://CRAN.R-project.org/package=voi")),
    raftery = list(paste("Raftery AE, Bao L. Estimating and projecting trends in HIV/AIDS",
                         "generalized epidemics using incremental mixture importance sampling.",
                         "Biometrics. 2010;66(4):1162-1173. "),
                   url("https://doi.org/10.1111/j.1541-0420.2010.01399.x")),
    haario = list(paste("Haario H, Saksman E, Tamminen J. An adaptive Metropolis algorithm.",
                        "Bernoulli. 2001;7(2):223-242. "),
                  url("https://doi.org/10.2307/3318737")),
    menzies = list(paste("Menzies NA, Soeteman DI, Pandya A, Kim JJ. Bayesian methods for",
                         "calibrating health policy models: a tutorial. Pharmacoeconomics.",
                         "2017;35(6):613-624. "),
                   url("https://doi.org/10.1007/s40273-017-0494-4")),
    cosh = list(paste("Cosh E, Girling A, Lilford R, McAteer H, Young T. Investing in new",
                      "medical technologies: a decision framework. J Commer Biotechnol.",
                      "2007;13:263-271.")),
    fenwick = list(paste("Fenwick E, Claxton K, Sculpher M. The value of implementation and",
                         "the value of information: combined and uneven development. Med Decis",
                         "Making. 2008;28(1):21-32. "),
                   url("https://doi.org/10.1177/0272989X07308751")),
    love_koh = list(paste("Love-Koh J, Cookson R, Gutacker N, Patton T, Griffin S. Aggregate",
                          "distributional cost-effectiveness analysis of health technologies.",
                          "Value Health. 2019;22(5):518-526. "),
                    url("https://doi.org/10.1016/j.jval.2019.03.006")),
    nice = list(paste("National Institute for Health and Care Excellence. NICE health",
                      "technology evaluations: the manual (PMG36). London: NICE; 2022. "),
                url("https://www.nice.org.uk/process/pmg36")),
    robson = list(paste("Robson M, Asaria M, Cookson R, Tsuchiya A, Ali S. Eliciting the",
                        "level of health inequality aversion in England. Health Econ.",
                        "2017;26(10):1328-1334. "),
                  url("https://doi.org/10.1002/hec.3430")),
    rothery = list(paste("Rothery C, Strong M, Koffijberg HE, et al. Value of information",
                         "analytical methods: report 2 of the ISPOR Value of Information",
                         "Analysis Emerging Good Practices Task Force. Value Health.",
                         "2020;23(3):277-286. "),
                   url("https://doi.org/10.1016/j.jval.2020.01.004")),
    joe_kuo = list(paste("Joe S, Kuo FY. Constructing Sobol sequences with better",
                         "two-dimensional projections. SIAM J Sci Comput. 2008;30(5):2635-2654. "),
                   url("https://doi.org/10.1137/070709359")),
    strong = list(paste("Strong M, Oakley JE, Brennan A. Estimating multiparameter partial",
                        "expected value of perfect information from a probabilistic sensitivity",
                        "analysis sample: a nonparametric regression approach. Med Decis",
                        "Making. 2014;34(3):311-326. "),
                  url("https://doi.org/10.1177/0272989X13505910")),
    strong_evsi = list(paste("Strong M, Oakley JE, Brennan A, Breeze P. Estimating the",
                             "expected value of sample information using the probabilistic",
                             "sensitivity analysis sample: a fast, nonparametric",
                             "regression-based method. Med Decis Making. 2015;35(5):570-583. "),
                       url("https://doi.org/10.1177/0272989X15575286")),
    sanchez = list(paste("Sanchez Alvarez J, Lemyre G, Aponte Ribero V. WARDEN: Workflows for",
                         "Health Technology Assessments in R using Discrete EveNts. R package",
                         "version 2.0.6; 2026. "),
                   url("https://CRAN.R-project.org/package=WARDEN")),
    sullivan = list(paste("Sullivan SD, Mauskopf JA, Augustovski F, et al. Budget impact",
                          "analysis - principles of good practice: report of the ISPOR 2012",
                          "Budget Impact Analysis Good Practice II Task Force. Value Health.",
                          "2014;17(1):5-14. "),
                    url("https://doi.org/10.1016/j.jval.2013.08.2291")),
    vanni = list(paste("Vanni T, Karnon J, Madan J, et al. Calibrating models in economic",
                       "evaluation: a seven-step approach. Pharmacoeconomics. 2011;29(1):35-49. "),
                 url("https://doi.org/10.2165/11584600-000000000-00000")),
    zaric = list(paste("Zaric GS. The impact of ignoring population heterogeneity when Markov",
                       "models are used in cost-effectiveness analysis. Med Decis Making.",
                       "2003;23(5):379-396. "),
                 url("https://doi.org/10.1177/0272989X03256883")))
  # uk-spelling: on
  # The values of information need two or more strategies.
  voi <- !is.null(analyses$psa) && nrow(model$strategies) > 1L
  des <- model$type == "des"
  used <- c(ades = voi && length(analyses$enbs) > 0L, alarid = voi,
            alarid_nonid = !is.null(calibration) && nrow(calibration$searches) > 1L,
            briggs = !is.null(analyses$replicate),
            cosh = length(attr(prices$headroom, "best")) > 0L,
            elbasha = !model$type %in% c("des", "decision_tree") &&
              model$settings$correction %in% c("trapezoid", "simpson"),
            husereau = TRUE,
            fenwick = !is.null(prices$implementation),
            jackson = voi && any(vapply(analyses$enbs, \(e) !is.null(e[["enbs_sd"]]),
                                        logical(1))),
            love_koh = !is.null(dcea),
            menzies = !is.null(calibration) && isTRUE(calibration$method %in% .pex_bayes_methods),
            raftery = !is.null(calibration) && identical(calibration$method, "IMIS"),
            joe_kuo = identical(analyses$psa$sampling, "sobol"),
            haario = !is.null(calibration) && identical(calibration$method, "MCMC"),
            nice = isTRUE(is.finite(model$analysis_settings$general_qalys)),
            robson = !is.null(dcea),
            rothery = voi && population != 1, sanchez = des, strong = voi,
            strong_evsi = voi && length(c(analyses$evsi, analyses$enbs)) > 0L,
            sullivan = nrow(b) > 0L && is.null(.pex_budget_problem(model, b)),
            vanni = !is.null(calibration), zaric = !is.null(analyses$subgroups))
  list(.pex_doc_h(2, "Software and references"),
       .pex_doc_p("The model was built and run with PExEasy ", .pex_version(),
                  " (the PExEasy package) in ", R.version.string, "."),
       do.call(.pex_doc_ul, refs[names(used)[used]]))
}
