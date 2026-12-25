# Black-box checks of a model (D224): the model run again with every utility
# set to 1, every cost set to 0 and no discounting, its base case checked for
# likely mistakes, its strategies compared with the treatment effects at their
# null values, and the PSA's draws compared with the parameters' values.

#' Check a model with black-box tests
#'
#' Runs the checks that reviewers of health economic models make by hand, as
#' listed in published verification checklists such as TECH-VER. The model is
#' run again with every utility set to 1, with every cost set to 0 and
#' without discounting, and its results are compared with what they must then
#' be. Its base case is checked for QALYs above life years, people still
#' alive at the end of the time horizon, life expectancy and quality of life
#' above the general population's and strategies with the same results. The
#' treatment effects given are set to their null values, after which the
#' strategies should give the same life years and QALYs. Last, the PSA's
#' draws of each parameter are
#' compared with its value and, given a PSA, its mean results with the base
#' case.
#'
#' The first three checks hold for every model that the engine runs
#' correctly: a failure points to a problem in PExEasy rather than in the
#' model, and a pass documents the engine for reviewers. The others point to
#' likely mistakes in the model that may also be intended: a status of
#' `"check"` asks for a look, not for a change.
#'
#' A decision tree, which has no time, gets the checks of its costs, its
#' strategies, the effects and the PSA. A patient-level simulation is not run
#' again, as its results vary with the patients drawn, so it gets only the
#' check of the PSA's draws.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param effects A named vector of the parameters of the treatment effects
#'   and their null values, such as `c(hr_os = 1, rr_response = 1)`: with
#'   these values, the strategies should give the same life years and QALYs.
#'   Without it the check is not run.
#' @param country,age,male_share The country (as in [pex_life_table()]), the
#'   age at the start and the share of men, to compare each strategy's
#'   undiscounted life years with the life expectancy of the general
#'   population, and its quality of life (its undiscounted QALYs per
#'   undiscounted life year) with the general population's at that age, by
#'   the UK's EQ-5D-5L norms of [pex_utility_norms()] (D241); without a
#'   country and an age these checks are not run.
#' @param psa Optional results of [pex_run_psa()] for the base case of this
#'   model, to compare the PSA's mean costs and QALYs with the base case.
#'
#' @return A data frame of class `pex_verify` with a row per check and columns
#'   `check` (what is checked), `status` (`"pass"`; `"check"`, when what was
#'   found may be a mistake or intended; `"fail"`, when the results break a
#'   rule they must follow; or `"not run"`, when the check needs an argument
#'   that was not given or the model could not run) and `message` (what was
#'   found). Its attribute `"model"` is the model.
#' @seealso [pex_validate()] for the errors and warnings of the inputs and
#'   [pex_checklist()] for what a model needs before its results are used.
#' @export
#'
#' @examples
#' pex_verify(pex_example("hiv"), effects = c(rr_comb = 1), country = "GBR",
#'            age = 40)
pex_verify <- function(model, effects = NULL, country = NULL, age = NULL,
                       male_share = 0.5, psa = NULL) {
  model <- .pex_read_model(model, "pex_verify")
  fail <- function(...) stop("pex_verify(): ", ..., call. = FALSE)
  if (!is.null(effects)) {
    nm <- names(effects)
    if (!is.numeric(effects) || length(effects) == 0L || is.null(nm) || anyNA(nm) ||
        !all(nzchar(nm)) || anyDuplicated(nm) > 0L || !all(is.finite(effects))) {
      fail("'effects' must be a named vector of numbers, the null value of each parameter ",
           "of a treatment effect, such as c(hr = 1).")
    }
    unknown <- setdiff(nm, model$parameters$name)
    if (length(unknown) > 0L) {
      fail("'effects' names ", if (length(unknown) == 1L) "a parameter" else "parameters",
           " the model does not have: ", paste(unknown, collapse = ", "), ".")
    }
  }
  if (xor(is.null(country), is.null(age))) {
    fail("give both 'country' and 'age' to compare life expectancy with the general ",
         "population's, or neither.")
  }
  life_exp <- NULL
  if (!is.null(country)) {
    life_exp <- tryCatch(
      pex_general_qalys(country, age, utility = 1, male_share = male_share, discount = 0),
      error = function(e) fail(sub("^pex_general_qalys\\(\\): ", "", conditionMessage(e))))
  }
  if (!is.null(psa)) {
    if (!inherits(psa, "pex_psa") || .pex_psa_from_samples(psa)) {
      fail("'psa' must be the result of pex_run_psa() for this model.")
    }
    if (!.pex_same_results(psa$model, model)) {
      fail("'psa' was run on another version of the model; run it again.")
    }
    if (!is.null(psa$scenario)) {
      fail("'psa' is the PSA of scenario ", .pex_q(psa$scenario),
           "; give the PSA of the base case.")
    }
  }

  rows <- list()
  add <- function(check, status, message) {
    rows[[length(rows) + 1L]] <<- data.frame(check = check, status = status,
                                             message = message, stringsAsFactors = FALSE)
  }
  run <- function(m) tryCatch(pex_run(m), error = function(e) conditionMessage(e))
  could_not <- function(check, r) {
    add(check, "not run", paste("The model could not run for this check:", r))
  }
  same <- function(a, b) abs(a - b) <= 1e-8 * pmax(1, abs(a), abs(b))
  listed <- function(x) {
    if (length(x) <= 5L) return(paste(x, collapse = "; "))
    paste0(paste(x[1:5], collapse = "; "), "; and ", length(x) - 5L, " more")
  }
  cohort <- model$type %in% c("markov", "psm")
  tree <- identical(model$type, "decision_tree")
  res <- if (!identical(model$type, "des")) pex_run(model)
  s <- res$summary

  if (cohort) {
    check <- "QALYs equal life years when every utility is 1"
    m <- model
    alive <- model$states$name[!model$states$dead]
    grid <- expand.grid(state = alive, strategy = model$strategies$name,
                        stringsAsFactors = FALSE)
    m$state_values <- rbind(
      m$state_values[m$state_values$value != "utility", , drop = FALSE],
      data.frame(strategy = grid$strategy, state = grid$state, value = rep("utility", nrow(grid)),
                 expression = rep("1", nrow(grid)), stringsAsFactors = FALSE))
    for (sec in c("entry_values", "start_values")) {
      m[[sec]] <- m[[sec]][m[[sec]]$value != "qaly", , drop = FALSE]
    }
    # Utilities that fall with age (D226) would make QALYs lower.
    m$settings$utility_norms <- NA_character_
    r <- run(m)
    if (is.character(r)) {
      could_not(check, r)
    } else {
      bad <- which(!same(r$summary$qaly, r$summary$ly))
      if (length(bad) == 0L) {
        add(check, "pass", paste("With every utility set to 1 and no QALYs counted once,",
                                 "each strategy's QALYs equal its life years."))
      } else {
        add(check, "fail", paste0(
          "With every utility set to 1, QALYs differ from life years: ",
          listed(paste0(r$summary$strategy[bad], " (QALYs ", .pex_fmt(r$summary$qaly[bad], 4),
                        ", life years ", .pex_fmt(r$summary$ly[bad], 4), ")")), "."))
      }
    }
  }

  if (!identical(model$type, "des")) {
    check <- "Costs are 0 when every cost is 0"
    m <- model
    cats <- model$cost_categories$name
    for (sec in if (tree) "node_values" else c("state_values", "entry_values", "start_values")) {
      m[[sec]]$expression[m[[sec]]$value %in% cats] <- "0"
    }
    r <- run(m)
    if (is.character(r)) {
      could_not(check, r)
    } else {
      bad <- which(!same(r$summary$cost, 0))
      if (length(bad) == 0L) {
        add(check, "pass", "With every cost set to 0, every strategy costs 0.")
      } else {
        add(check, "fail", paste0("With every cost set to 0, strategies still cost something: ",
                                  listed(paste0(r$summary$strategy[bad], " (",
                                                .pex_fmt_cost(r$summary$cost[bad]), ")")), "."))
      }
    }
  }

  if (cohort) {
    check <- "Discounted results equal undiscounted ones without discounting"
    m <- model
    m$settings$discount_costs <- 0
    m$settings$discount_effects <- 0
    r <- run(m)
    if (is.character(r)) {
      could_not(check, r)
    } else {
      x <- r$summary
      bad <- which(!(same(x$cost, x$cost_undisc) & same(x$qaly, x$qaly_undisc) &
                       same(x$ly, x$ly_undisc)))
      if (length(bad) == 0L) {
        add(check, "pass", paste("With discount rates of 0, each strategy's discounted costs,",
                                 "QALYs and life years equal its undiscounted ones."))
      } else {
        add(check, "fail", paste0("With discount rates of 0, discounted results differ from ",
                                  "undiscounted ones in ", listed(x$strategy[bad]), "."))
      }
    }

    check <- "QALYs do not exceed life years"
    over <- which(s$qaly_undisc > s$ly_undisc + 1e-8 * pmax(1, s$ly_undisc))
    if (length(over) == 0L) {
      add(check, "pass", "No strategy's undiscounted QALYs exceed its undiscounted life years.")
    } else {
      add(check, "check", paste0(
        "Undiscounted QALYs exceed life years in ",
        listed(paste0(s$strategy[over], " (", .pex_fmt(s$qaly_undisc[over], 3), " QALYs, ",
                      .pex_fmt(s$ly_undisc[over], 3), " life years)")),
        ": a utility above 1, or QALYs gained at the start or on entering a state, does this."))
    }

    check <- "Almost no one is alive at the end of the time horizon"
    dead <- model$states$name[model$states$dead]
    left <- vapply(s$strategy, function(k) {
      tr <- res$trace[[k]]
      1 - sum(tr[nrow(tr), colnames(tr) %in% dead])
    }, numeric(1))
    st <- model$settings
    years <- st$n_cycles * st$cycle_length / .pex_unit_per_year[[st$cycle_unit]]
    horizon <- paste0(.pex_fmt(years, if (years == round(years)) 0L else 1L), " years")
    if (all(left <= 0.01)) {
      add(check, "pass", paste0("Less than 1% of each strategy's cohort is alive at the end of ",
                                "the time horizon (", horizon, ")."))
    } else {
      k <- which(left > 0.01)
      add(check, "check", paste0(
        "At the end of the time horizon (", horizon, "), part of the cohort is still alive: ",
        listed(paste0(s$strategy[k], " ", .pex_fmt(100 * left[k], 1), "%")),
        ". A lifetime horizon counts their remaining costs and QALYs; a shorter one may be ",
        "intended."))
    }

    check <- "Life expectancy is below the general population's"
    if (is.null(life_exp)) {
      add(check, "not run", paste("Give a country and the age at the start to compare each",
                                  "strategy's life years with the general population's life",
                                  "expectancy."))
    } else {
      lt <- .pex_life_tables()
      where <- paste0("at age ", age, " in ",
                      lt$countries$country[.pex_life_table_column(lt, country, "pex_verify")],
                      ", ", .pex_fmt(life_exp, 1), " years")
      over <- which(s$ly_undisc > life_exp)
      if (length(over) == 0L) {
        add(check, "pass", paste0("Each strategy's undiscounted life years are below the ",
                                  "general population's life expectancy (", where, ")."))
      } else {
        add(check, "check", paste0(
          "Undiscounted life years exceed the general population's life expectancy (", where,
          ") in ", listed(paste0(s$strategy[over], " (", .pex_fmt(s$ly_undisc[over], 1), ")")),
          ". People with a disease rarely outlive the general population: check the risks of ",
          "death and that death from other causes is in the model."))
      }
    }

    # The quality of life over a lifetime against the population's at the
    # start, which falls with age, so only a clear excess is flagged (D241).
    check <- "Quality of life is below the general population's"
    if (is.null(life_exp)) {
      add(check, "not run", paste("Give a country and the age at the start to compare each",
                                  "strategy's quality of life with the general population's of",
                                  "that age."))
    } else {
      norm <- pex_utility_norms("uk_5l", male_share = male_share,
                                start_age = min(floor(age), 100))$utility[1L]
      where <- paste0("at age ", age, ", ", .pex_fmt(norm, 3),
                      " by the UK's EQ-5D-5L norms (NICE DSU TSD 23)")
      quality <- s$qaly_undisc / s$ly_undisc
      over <- which(is.finite(quality) & quality > norm + 1e-9)
      if (all(same(s$qaly_undisc, s$ly_undisc))) {
        add(check, "not run", paste("Every strategy's QALYs equal its life years, as with a",
                                    "utility of 1 in each state: the model counts life years,",
                                    "with no quality of life to compare."))
      } else if (length(over) == 0L) {
        add(check, "pass", paste0("Each strategy's quality of life, its undiscounted QALYs per ",
                                  "undiscounted life year, is at most the general population's ",
                                  "(", where, ")."))
      } else {
        add(check, "check", paste0(
          "The quality of life, undiscounted QALYs per undiscounted life year, is above the ",
          "general population's (", where, ") in ",
          listed(paste0(s$strategy[over], " (", .pex_fmt(quality[over], 3), ")")),
          ". People with a disease rarely live better than the general population of their ",
          "age: check the utilities, or hold them at most the norms with the setting ",
          "utility_norms."))
      }
    }
  }

  if (!identical(model$type, "des") && nrow(s) > 1L) {
    check <- "Strategies differ in their results"
    pairs <- character(0)
    for (i in seq_len(nrow(s) - 1L)) {
      for (j in seq.int(i + 1L, nrow(s))) {
        if (same(s$cost[i], s$cost[j]) && same(s$qaly[i], s$qaly[j])) {
          pairs <- c(pairs, paste(s$strategy[i], "and", s$strategy[j]))
        }
      }
    }
    if (length(pairs) == 0L) {
      add(check, "pass", "No two strategies give the same costs and QALYs.")
    } else {
      add(check, "check", paste0(
        "These strategies give the same costs and QALYs: ", listed(pairs),
        ". Check that what makes them differ, such as the treatment effect or the costs ",
        "of the treatment, is entered."))
    }

    check <- "Strategies give the same health with the effects at their null values"
    if (is.null(effects)) {
      add(check, "not run", paste("Name the parameters of the treatment effects and their null",
                                  "values (such as a hazard ratio of 1) to check that the",
                                  "strategies then give the same life years and QALYs."))
    } else {
      m <- model
      k <- match(names(effects), m$parameters$name)
      m$parameters$value[k] <- unname(effects)
      m$parameters$dist[k] <- "fixed"
      for (col in c("se", "min", "max", "dsa_low", "dsa_high")) m$parameters[[col]][k] <- NA_real_
      cr <- m$correlations
      m$correlations <- cr[!(cr$parameter_1 %in% names(effects) |
                               cr$parameter_2 %in% names(effects)), , drop = FALSE]
      given <- paste(names(effects), "=", unname(effects), collapse = ", ")
      r <- run(m)
      if (is.character(r)) {
        could_not(check, r)
      } else {
        x <- r$summary
        if (all(same(x$ly, x$ly[1L])) && all(same(x$qaly, x$qaly[1L]))) {
          add(check, "pass", paste0("With ", given, ", every strategy gives the same life ",
                                    "years and QALYs."))
        } else {
          add(check, "check", paste0(
            "With ", given, ", the strategies still differ in health: life years from ",
            .pex_fmt(min(x$ly), 3), " to ", .pex_fmt(max(x$ly), 3), ", QALYs from ",
            .pex_fmt(min(x$qaly), 3), " to ", .pex_fmt(max(x$qaly), 3), ". Check that only ",
            "the effects make the strategies differ in health, or that the other differences, ",
            "such as adverse events, are intended."))
        }
      }
    }
  }

  uncertain <- model$parameters$name[model$parameters$dist != "fixed"]
  if (length(uncertain) > 0L) {
    check <- "The PSA draws each parameter around its value"
    n <- 4000L
    on.exit(.pex_keep_random()(), add = TRUE)
    draws <- tryCatch(pex_sample_parameters(model, n, seed = 1L)[, uncertain, drop = FALSE],
                      error = function(e) conditionMessage(e))
    if (is.character(draws)) {
      add(check, "not run", paste("The PSA's draws could not be made:", draws))
    } else {
      value <- model$parameters$value[match(uncertain, model$parameters$name)]
      mu <- colMeans(draws)
      mcse <- apply(draws, 2L, stats::sd) / sqrt(n)
      off <- which(abs(mu - value) > pmax(4 * mcse, 0.01 * abs(value)))
      if (length(off) == 0L) {
        add(check, "pass", paste0("The means of ", format(n, big.mark = ","), " draws of each ",
                                  "uncertain parameter match its value."))
      } else {
        add(check, "check", paste0(
          "The PSA draws these parameters around means away from their values: ",
          listed(paste0(uncertain[off], " (value ", signif(value[off], 4), ", mean of the ",
                        "draws ", signif(mu[off], 4), ")")),
          ". The PSA's results then center away from the base case. This is expected of a ",
          "lognormal distribution, whose value is its median, of a skewed triangular or ",
          "beta-PERT one, whose value is its most likely value, of a truncated normal one and ",
          "of a uniform one not centered on its value; otherwise check the distribution's ",
          "inputs."))
      }
    }
  }

  if (!is.null(psa) && !identical(model$type, "des")) {
    check <- "The PSA's mean results are close to the base case"
    rel <- function(a, b) abs(a - b) / pmax(abs(b), 1e-12)
    mc <- colMeans(psa$cost)[s$strategy]
    mq <- colMeans(psa$qaly)[s$strategy]
    off <- which(rel(mc, s$cost) > 0.05 | rel(mq, s$qaly) > 0.05)
    if (length(off) == 0L) {
      add(check, "pass", paste("Each strategy's mean costs and QALYs in the PSA are within 5%",
                               "of the base case."))
    } else {
      add(check, "check", paste0(
        "The PSA's mean costs or QALYs differ from the base case by more than 5% in ",
        listed(paste0(s$strategy[off], " (costs ", .pex_fmt_cost(mc[off]), " against ",
                      .pex_fmt_cost(s$cost[off]), ", QALYs ", .pex_fmt(mq[off], 3),
                      " against ", .pex_fmt(s$qaly[off], 3), ")")),
        ". Results that depend on the parameters in a nonlinear way, and distributions not ",
        "centered on the values, move the PSA's means; check the distributions if neither ",
        "explains it."))
    }
  }

  if (identical(model$type, "des")) {
    add("Results checked by running the model again", "not run",
        paste("A simulation is not run again here, as its results vary with the patients",
              "drawn; pex_validate() checks its inputs."))
  }
  out <- do.call(rbind, rows)
  if (is.null(out)) {
    out <- data.frame(check = character(0), status = character(0), message = character(0))
  }
  rownames(out) <- NULL
  attr(out, "model") <- model
  class(out) <- c("pex_verify", "data.frame")
  out
}

.pex_verify_status <- c(pass = "Pass", check = "Check", fail = "Fail", "not run" = "Not run")

#' @export
print.pex_verify <- function(x, ...) {
  n <- vapply(names(.pex_verify_status), \(s) sum(x$status == s), 1L)
  cat("Verification checks: ", n[["pass"]], " pass, ", n[["check"]], " to check, ",
      n[["fail"]], " fail, ", n[["not run"]], " not run\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    cat(strwrap(paste0("[", .pex_verify_status[[x$status[i]]], "] ", x$check[i], ": ",
                       x$message[i]),
                width = getOption("width") - 2L, exdent = 4L), sep = "\n")
  }
  invisible(x)
}

# The checks as a table for the report.
.pex_verify_table <- function(x) {
  data.frame(Status = unname(.pex_verify_status[x$status]), Check = x$check,
             Found = x$message, check.names = FALSE)
}

# The report's section of the checks, which must be of this model (`fn` is
# named in the message otherwise).
.pex_report_verify <- function(x, model, fn) {
  if (!inherits(x, "pex_verify")) {
    stop(fn, "(): 'verify' must be the result of pex_verify().", call. = FALSE)
  }
  if (!.pex_same_results(attr(x, "model"), model)) {
    stop(fn, "(): 'verify' was run on another version of the model; run it again.",
         call. = FALSE)
  }
  c("<h2>Verification checks</h2>",
    paste("<p>Black-box checks that reviewers make by hand: the model run again with every",
          "utility set to 1, every cost set to 0 and no discounting, and its base case",
          "checked for likely mistakes. A check may be intended; a failure points to a",
          "problem in PExEasy.</p>"),
    .pex_html_table(.pex_verify_table(x)))
}

# Effects typed in the app, such as "hr = 1, rr = 1": a named vector, or NULL
# when the text is blank.
.pex_parse_effects <- function(text) {
  text <- trimws(paste(text, collapse = "\n"))
  if (!nzchar(text)) return(NULL)
  parts <- trimws(strsplit(text, "[,;\r\n]+")[[1L]])
  parts <- parts[nzchar(parts)]
  m <- regmatches(parts, regexec("^([A-Za-z][A-Za-z0-9._]*)\\s*=\\s*(\\S+)$", parts))
  values <- if (all(lengths(m) == 3L)) .pex_as_number(vapply(m, `[`, "", 3L)) else NA
  if (anyNA(values)) {
    stop("Write each effect as a parameter's name, an equals sign and its null value, ",
         "separated by commas, such as hr = 1, rr = 1.", call. = FALSE)
  }
  stats::setNames(values, vapply(m, `[`, "", 2L))
}
