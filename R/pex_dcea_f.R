# Distributional cost-effectiveness analysis (D229): who gains and who loses
# from each strategy. Its net health benefit is shared among groups of the
# population, from the worst off to the best off, and added to their lifetime
# health, whose inequality and social welfare are then measured (Asaria et
# al. 2016; Love-Koh et al. 2019).

#' England's population by deprivation fifth, for a distributional analysis
#'
#' The five groups of England's population by the Index of Multiple
#' Deprivation (IMD) of the neighbourhoods they live in, from the most to the
#' least deprived fifth, as [pex_dcea()] takes them: about 11.2 million people
#' each (a fifth of England's 56.0 million in mid-2018); their
#' quality-adjusted life expectancy at birth in 2017-18 (Love-Koh et al.
#' 2023, Table 2: 62.19 to 73.27 QALYs); equal shares of the patients, to be
#' replaced by those of the disease (such as its hospital episodes by
#' deprivation fifth); and their shares of the health lost when the NHS
#' spends more, which falls more on the deprived (Love-Koh et al. 2020,
#' Table 5: 26.36% to 13.88%).
#'
#' @return A data frame with `group`, `population`, `health`, `patients` and
#'   `opportunity_cost`.
#' @references
#' Love-Koh J, Schneider P, McNamara S, Doran T, Gutacker N (2023).
#' Decomposition of quality-adjusted life expectancy inequalities by
#' mortality and health-related quality of life dimensions.
#' PharmacoEconomics 41(7), 831-841. \doi{10.1007/s40273-023-01264-9}
#'
#' Love-Koh J, Cookson R, Claxton K, Griffin S (2020). Estimating social
#' variation in the health effects of changes in health care expenditure.
#' Medical Decision Making 40(2), 170-182. \doi{10.1177/0272989X20904360}
#' @seealso [pex_dcea()]
#' @export
#' @examples
#' pex_dcea_england()
pex_dcea_england <- function() {
  data.frame(group = c("IMD 1 (most deprived)", "IMD 2", "IMD 3", "IMD 4",
                       "IMD 5 (least deprived)"),
             population = rep(11200000, 5L),
             health = c(62.19, 65.54, 69.54, 71.12, 73.27),
             patients = rep(0.2, 5L),
             opportunity_cost = c(0.2636, 0.2193, 0.2180, 0.1603, 0.1388))
}

#' Distributional cost-effectiveness analysis
#'
#' Shares each strategy's net health benefit over the comparator among groups
#' of the population, from the worst off to the best off, and gives its
#' effect on health inequality and on social welfare: an aggregate
#' distributional cost-effectiveness analysis (Asaria et al. 2016; Love-Koh
#' et al. 2019).
#'
#' The patients treated gain the strategy's incremental QALYs, shared among
#' the groups by `patients`. Its incremental costs displace other care, which
#' would have given `cost / threshold` QALYs, shared among the groups by
#' `opportunity_cost`. A group's net health benefit is its QALYs gained less
#' its QALYs lost, and its lifetime health after the decision is its `health`
#' plus its net health benefit per person. With `use_subgroups = TRUE`, the
#' patients of each group have the costs and QALYs of the model's subgroup of
#' the same name; otherwise those of the base case.
#'
#' Inequality in lifetime health is measured before and after the decision by
#' the gap between the last and the first group, the slope index of
#' inequality (the difference in health from the bottom to the top of the
#' population ranked by the groups, in the order of their rows), the Atkinson
#' index (relative, with inequality aversion `aversion`) and the Kolm index
#' (absolute, with aversion `kolm`). Each index gives the equally distributed
#' equivalent health: the health that, if everyone had it, would be as good
#' as the unequal distribution. Its change times the population is the net
#' health benefit weighted for equity. The defaults, 10.95 and 0.15, are
#' those of the general public in England (Robson et al. 2017); with
#' England's inequality, the Atkinson index then weighs a QALY to the most
#' deprived fifth about six times one to the least deprived.
#'
#' @param model A `pex_model` with two or more strategies.
#' @param groups A data frame of the groups, one row each from the worst off
#'   to the best off: `group` (their names), `population` (numbers of
#'   people), `health` (lifetime health, such as quality-adjusted life
#'   expectancy at birth), `patients` (their shares of the patients treated)
#'   and `opportunity_cost` (their shares of the health lost elsewhere);
#'   shares in any units, scaled to add up to 1. [pex_dcea_england()] by
#'   default.
#' @param intervention,comparator The strategies compared: by default the
#'   model's comparator and every other strategy.
#' @param patients The number of patients treated: by default the analysis
#'   settings' number of people a year (`population_people`).
#' @param threshold The cost of a QALY lost elsewhere in the health system: by
#'   default the model's willingness to pay.
#' @param aversion,kolm The inequality aversion of the Atkinson and of the
#'   Kolm index, numbers from 0 up (0 for no concern for inequality).
#' @param use_subgroups Whether each group's patients have the results of the
#'   model's subgroup of the same name.
#' @return An object of class `pex_dcea`: a list with `groups` (for each
#'   strategy and group: its `share_patients` and `share_cost`, the
#'   incremental `inc_cost` and `inc_qaly` per patient, `qalys_gained`,
#'   `qalys_lost`, `net_health`, `per_100k` (net health benefit per 100,000
#'   people) and `health_after`), `inequality` (for each strategy and
#'   measure: `before`, `after` and `change`), `summary` (for each strategy:
#'   the total incremental `cost`, `qalys_gained`, `qalys_lost`, `net_health`,
#'   `welfare_atkinson` and `welfare_kolm` (net health benefits weighted for
#'   equity), `sii_reduction` (the fall in the slope index of inequality),
#'   `quadrant` on the equity-efficiency impact plane and `aversion_switch`,
#'   the Atkinson aversion from 0 to 50 at which the welfare change turns
#'   sign, NA if it does not) and `settings`.
#' @references
#' Asaria M, Griffin S, Cookson R (2016). Distributional cost-effectiveness
#' analysis: a tutorial. Medical Decision Making 36(1), 8-19.
#' \doi{10.1177/0272989X15583266}
#'
#' Love-Koh J, Cookson R, Gutacker N, Patton T, Griffin S (2019). Aggregate
#' distributional cost-effectiveness analysis of health technologies. Value
#' in Health 22(5), 518-526. \doi{10.1016/j.jval.2019.03.006}
#'
#' Robson M, Asaria M, Cookson R, Tsuchiya A, Ali S (2017). Eliciting the
#' level of health inequality aversion in England. Health Economics 26(10),
#' 1328-1334. \doi{10.1002/hec.3430}
#' @seealso [pex_dcea_england()], [pex_plot_dcea()]
#' @export
#' @examples
#' d <- pex_dcea(pex_example("hiv"), patients = 1000)
#' d
#' pex_plot_dcea(d)
pex_dcea <- function(model, groups = pex_dcea_england(), intervention = NULL,
                     comparator = NULL, patients = NULL, threshold = NULL,
                     aversion = 10.95, kolm = 0.15, use_subgroups = FALSE) {
  fn <- "pex_dcea"
  model <- .pex_read_model(model, fn)
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  groups <- .pex_dcea_groups(groups, fn)
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  intervention <- intervention %||% setdiff(strategies, comparator)
  if (length(intervention) == 0L) fail("the model needs two or more strategies to compare.")
  for (iv in intervention) .pex_assert_strategy(iv, strategies, fn, "intervention")
  if (comparator %in% intervention) {
    fail("the intervention must differ from the comparator (", .pex_q(comparator), ").")
  }
  number <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  patients <- patients %||% model$analysis$population_people
  if (!number(patients) || patients <= 0) {
    fail("'patients' must be the number of patients treated, above 0.")
  }
  threshold <- threshold %||% model$settings$wtp
  if (!number(threshold) || threshold <= 0) fail("'threshold' must be a cost per QALY above 0.")
  if (!number(aversion) || aversion < 0) fail("'aversion' must be a number from 0 up.")
  if (!number(kolm) || kolm < 0) fail("'kolm' must be a number from 0 up.")
  if (!isTRUE(use_subgroups) && !isFALSE(use_subgroups)) {
    fail("'use_subgroups' must be TRUE or FALSE.")
  }
  # Each strategy's cost and QALYs per patient in each group.
  if (use_subgroups) {
    unknown <- setdiff(groups$group, model$subgroups$name)
    if (length(unknown) > 0L) {
      fail("the model has no subgroup ", .pex_q(unknown[1L]), ": each group needs a ",
           "subgroup of the same name to take its results.")
    }
    runs <- pex_run_subgroups(model)$runs
    per <- function(s, what) {
      runs[[what]][runs$strategy == s][match(groups$group, runs$subgroup[runs$strategy == s])]
    }
  } else {
    sm <- pex_run(model)$summary
    per <- function(s, what) rep(sm[[what]][match(s, sm$strategy)], nrow(groups))
  }
  w <- groups$population / sum(groups$population)
  share_p <- groups$patients / sum(groups$patients)
  share_c <- groups$opportunity_cost / sum(groups$opportunity_cost)
  before <- .pex_dcea_measures(groups$health, w, aversion, kolm)
  out <- lapply(intervention, function(iv) {
    inc_cost <- per(iv, "cost") - per(comparator, "cost")
    inc_qaly <- per(iv, "qaly") - per(comparator, "qaly")
    gained <- patients * share_p * inc_qaly
    cost <- sum(patients * share_p * inc_cost)
    lost <- share_c * cost / threshold
    net <- gained - lost
    after_health <- groups$health + net / groups$population
    if (any(!is.finite(after_health) | after_health <= 0)) {
      fail("the net health benefit of ", .pex_q(iv), " leaves a group with no lifetime health.")
    }
    after <- .pex_dcea_measures(after_health, w, aversion, kolm)
    total <- sum(groups$population)
    list(
      groups = data.frame(strategy = iv, group = groups$group, population = groups$population,
                          health = groups$health, share_patients = share_p, share_cost = share_c,
                          inc_cost = inc_cost, inc_qaly = inc_qaly, qalys_gained = gained,
                          qalys_lost = lost, net_health = net,
                          per_100k = 1e5 * net / groups$population,
                          health_after = after_health),
      inequality = data.frame(strategy = iv, measure = .pex_dcea_labels(aversion, kolm),
                              before = unname(before), after = unname(after),
                              change = unname(after - before)),
      summary = data.frame(
        strategy = iv, comparator = comparator, cost = cost, qalys_gained = sum(gained),
        qalys_lost = sum(lost), net_health = sum(net),
        welfare_atkinson = total * (after[["ede_atkinson"]] - before[["ede_atkinson"]]),
        welfare_kolm = total * (after[["ede_kolm"]] - before[["ede_kolm"]]),
        sii_reduction = before[["sii"]] - after[["sii"]],
        quadrant = .pex_dcea_quadrant(sum(net), before[["sii"]] - after[["sii"]]),
        aversion_switch = .pex_dcea_switch(groups$health, after_health, w)))
  })
  bind <- \(part) {
    x <- do.call(rbind, lapply(out, `[[`, part))
    rownames(x) <- NULL
    x
  }
  structure(list(groups = bind("groups"), inequality = bind("inequality"),
                 summary = bind("summary"),
                 settings = list(patients = patients, threshold = threshold, aversion = aversion,
                                 kolm = kolm, use_subgroups = use_subgroups,
                                 strategies = strategies,
                                 currency = model$settings$currency)),
            class = "pex_dcea")
}

# The groups checked: names, people, lifetime health and the two shares.
.pex_dcea_groups <- function(groups, fn) {
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  cols <- c("group", "population", "health", "patients", "opportunity_cost")
  if (!is.data.frame(groups) || !all(cols %in% names(groups))) {
    fail("'groups' must be a data frame with the columns ", paste(cols, collapse = ", "),
         ", as pex_dcea_england() gives.")
  }
  if (nrow(groups) < 2L) fail("'groups' needs two or more groups.")
  name <- as.character(groups$group)
  if (anyNA(name) || any(!nzchar(trimws(name))) || anyDuplicated(name)) {
    fail("each group needs a name of its own.")
  }
  numbers <- function(col, low, strict) {
    x <- groups[[col]]
    if (!is.numeric(x) || any(!is.finite(x)) || any(if (strict) x <= low else x < low)) {
      fail("the column '", col, "' must hold numbers ", if (strict) "above " else "from ", low,
           if (!strict) " up", ".")
    }
    if (!strict && sum(x) <= 0) fail("the shares in '", col, "' must not all be 0.")
    as.numeric(x)
  }
  data.frame(group = name, population = numbers("population", 0, TRUE),
             health = numbers("health", 0, TRUE), patients = numbers("patients", 0, FALSE),
             opportunity_cost = numbers("opportunity_cost", 0, FALSE))
}

.pex_dcea_labels <- function(aversion, kolm) {
  c("Mean lifetime health", "Gap between the last and the first group",
    "Slope index of inequality", paste0("Atkinson index (aversion ", format(aversion), ")"),
    paste0("Kolm index (aversion ", format(kolm), ")"),
    "Equally distributed health (Atkinson)", "Equally distributed health (Kolm)")
}

# Inequality in lifetime health `h` of groups with population shares `w`, in
# the order of .pex_dcea_labels().
.pex_dcea_measures <- function(h, w, aversion, kolm) {
  mean_h <- sum(w * h)
  ede_a <- .pex_dcea_ede_atkinson(h, w, aversion)
  ede_k <- .pex_dcea_ede_kolm(h, w, kolm)
  c(mean = mean_h, gap = h[length(h)] - h[1L], sii = .pex_dcea_sii(h, w),
    atkinson = 1 - ede_a / mean_h, kolm = mean_h - ede_k, ede_atkinson = ede_a, ede_kolm = ede_k)
}

# The equally distributed equivalent health of the Atkinson index, by logs
# to stay finite at any aversion.
.pex_dcea_ede_atkinson <- function(h, w, e) {
  if (e == 0) return(sum(w * h))
  if (abs(e - 1) < 1e-6) return(exp(sum(w * log(h))))
  l <- (1 - e) * log(h)
  top <- max(l)
  exp((top + log(sum(w * exp(l - top)))) / (1 - e))
}

# The equally distributed equivalent health of the Kolm index, measured from
# the lowest health to stay finite at any aversion.
.pex_dcea_ede_kolm <- function(h, w, a) {
  if (a == 0) return(sum(w * h))
  low <- min(h)
  low - log(sum(w * exp(-a * (h - low)))) / a
}

# The slope index of inequality: the slope of health on the middle of each
# group's place in the population ranked by the groups' order (0 to 1),
# weighted by their shares.
.pex_dcea_sii <- function(h, w) {
  rank <- cumsum(w) - w / 2
  r_mean <- sum(w * rank)
  sum(w * (rank - r_mean) * (h - sum(w * h))) / sum(w * (rank - r_mean)^2)
}

.pex_dcea_quadrant <- function(net, reduction) {
  paste0(if (net > 0) "More health" else if (net < 0) "Less health" else "No change in health",
         ", ", if (reduction > 0) "less inequality" else if (reduction < 0) "more inequality"
         else "no change in inequality")
}

# The Atkinson aversion from 0 to 50 at which the change in equally
# distributed health turns sign, NA if it has the same sign at both ends.
.pex_dcea_switch <- function(before, after, w) {
  f <- \(e) .pex_dcea_ede_atkinson(after, w, e) - .pex_dcea_ede_atkinson(before, w, e)
  lo <- f(0)
  hi <- f(50)
  if (!is.finite(lo) || !is.finite(hi) || lo == 0 || hi == 0 || sign(lo) == sign(hi)) {
    return(NA_real_)
  }
  stats::uniroot(f, c(0, 50), tol = 1e-8)$root
}

#' @export
print.pex_dcea <- function(x, ...) {
  s <- x$settings
  cat("Distributional cost-effectiveness analysis: ", .pex_num_label(s$patients, 6),
      " patients treated; a QALY lost elsewhere for every ",
      .pex_money(s$threshold, s$currency), " spent; inequality aversion ", format(s$aversion),
      " (Atkinson) and ", format(s$kolm), " (Kolm).\n", sep = "")
  for (k in seq_len(nrow(x$summary))) {
    sm <- x$summary[k, ]
    cat("\n", sm$strategy, " versus ", sm$comparator, ": ", tolower(sm$quadrant), ".\n",
        "  Net health benefit ", .pex_num_label(sm$net_health, 4), " QALYs (",
        .pex_num_label(sm$qalys_gained, 4), " gained by the patients, ",
        .pex_num_label(sm$qalys_lost, 4), " lost elsewhere); weighted for equity ",
        .pex_num_label(sm$welfare_atkinson, 4), " (Atkinson) and ",
        .pex_num_label(sm$welfare_kolm, 4), " (Kolm).\n", sep = "")
    if (is.finite(sm$aversion_switch)) {
      cat("  The welfare change turns sign at an Atkinson aversion of ",
          format(signif(sm$aversion_switch, 3)), ".\n", sep = "")
    }
    g <- x$groups[x$groups$strategy == sm$strategy, , drop = FALSE]
    print(data.frame(Group = g$group, `QALYs gained` = signif(g$qalys_gained, 4),
                     `QALYs lost` = signif(g$qalys_lost, 4), `Net` = signif(g$net_health, 4),
                     `Per 100,000` = signif(g$per_100k, 4), check.names = FALSE),
          row.names = FALSE)
  }
  invisible(x)
}

#' Plot the equity-efficiency impact plane
#'
#' Draws each strategy of a distributional cost-effectiveness analysis on the
#' equity-efficiency impact plane: its net health benefit (up for more
#' health) against the fall in the slope index of inequality (right for less
#' inequality), per 100,000 people. A strategy at the top right gives more
#' health and less inequality; at the top left and bottom right, health and
#' equity trade off.
#'
#' @param x A `pex_dcea` object from [pex_dcea()].
#' @return `x`, invisibly.
#' @seealso [pex_dcea()]
#' @export
#' @examples
#' pex_plot_dcea(pex_dcea(pex_example("hiv"), patients = 1000))
pex_plot_dcea <- function(x) {
  if (!inherits(x, "pex_dcea")) {
    stop("'x' must be a pex_dcea object from pex_dcea().", call. = FALSE)
  }
  s <- x$summary
  px <- 1e5 * s$sii_reduction
  py <- s$net_health
  xr <- 1.5 * max(abs(px), 1e-12)
  yr <- 1.5 * max(abs(py), 1e-12)
  op <- .pex_par(c(4.3, 4.8, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(c(-xr, xr), c(-yr, yr), "",
             "Fall in the slope index of inequality (QALYs per 100,000 people)",
             "Net health benefit (QALYs)")
  graphics::title(main = "Equity-efficiency impact plane", adj = 0, line = 1)
  graphics::abline(h = 0, v = 0, col = .pex_ink[["axis"]])
  corner <- function(x, y, label, adj) {
    graphics::text(x, y, label, adj = adj, cex = 0.75, col = .pex_ink[["secondary"]])
  }
  corner(xr, yr, "More health, less inequality", c(1, 1))
  corner(-xr, yr, "More health, more inequality", c(0, 1))
  corner(xr, -yr, "Less health, less inequality", c(1, 0))
  corner(-xr, -yr, "Less health, more inequality", c(0, 0))
  col <- .pex_series_col(match(s$strategy, x$settings$strategies))
  graphics::points(px, py, pch = 21, bg = col, col = "white", cex = 1.8, lwd = 2)
  graphics::text(px, py, s$strategy, pos = 3, cex = 0.8, col = .pex_ink[["primary"]])
  .pex_readout_items(function(i) {
    paste0(s$strategy[i], " versus ", s$comparator[i], ": net health benefit ",
           .pex_num_label(py[i], 4), " QALYs; slope index of inequality ",
           if (px[i] >= 0) "down " else "up ", .pex_num_label(abs(px[i]), 4),
           " QALYs per 100,000 people")
  }, x = px, y = py, radius = 0.4)
  invisible(x)
}

# Groups pasted in the app: one line each with its name, people, lifetime
# health and the two shares, separated by tabs (as copied from a
# spreadsheet), semicolons or commas; a first line whose second cell is not
# a number is a header.
.pex_dcea_read <- function(text) {
  lines <- strsplit(if (length(text) == 1L && !is.na(text)) text else "", "\r\n|\n|\r")[[1L]]
  lines <- lines[nzchar(trimws(lines))]
  sep <- if (any(grepl("\t", lines, fixed = TRUE))) "\t" else
    if (any(grepl(";", lines, fixed = TRUE))) ";" else ","
  cells <- lapply(lines, .pex_table_cells, sep = sep)
  if (length(cells) > 0L && length(cells[[1L]]) >= 2L && is.na(.pex_as_number(cells[[1L]][2L]))) {
    cells <- cells[-1L]
  }
  if (length(cells) < 2L || any(lengths(cells) != 5L)) {
    stop("Give two or more groups, one line each with five cells: its name, the number of ",
         "people, their lifetime health, their share of the patients and their share of the ",
         "QALYs lost elsewhere.", call. = FALSE)
  }
  m <- do.call(rbind, cells)
  nums <- matrix(.pex_as_number(m[, 2:5]), ncol = 4L)
  if (anyNA(nums)) {
    stop("The people, lifetime health and shares of each group must be numbers.", call. = FALSE)
  }
  data.frame(group = m[, 1L], population = nums[, 1L], health = nums[, 2L],
             patients = nums[, 3L], opportunity_cost = nums[, 4L])
}

# Groups as the app's box shows them, with a header line.
.pex_dcea_text <- function(groups) {
  rows <- paste(groups$group, format(groups$population, scientific = FALSE, trim = TRUE),
                groups$health, groups$patients, groups$opportunity_cost, sep = "\t")
  paste(c("Group\tPeople\tLifetime health\tShare of patients\tShare of QALYs lost", rows),
        collapse = "\n")
}

# The app's tables: the groups of one strategy, and the inequality measures.
.pex_dcea_groups_table <- function(x, strategy) {
  g <- x$groups[x$groups$strategy == strategy, , drop = FALSE]
  data.frame(Group = g$group, `Share of patients` = .pex_share(g$share_patients),
             `Share of QALYs lost` = .pex_share(g$share_cost),
             `QALYs gained` = .pex_fmt(g$qalys_gained, 1), `QALYs lost` = .pex_fmt(g$qalys_lost, 1),
             `Net health benefit` = .pex_fmt(g$net_health, 1),
             `Per 100,000 people` = .pex_fmt_small(g$per_100k),
             `Lifetime health` = .pex_fmt(g$health, 2), check.names = FALSE)
}

.pex_dcea_inequality_table <- function(x, strategy) {
  q <- x$inequality[x$inequality$strategy == strategy, , drop = FALSE]
  digits <- \(v) vapply(v, \(z) format(signif(z, 8), scientific = FALSE, big.mark = ","), "")
  data.frame(Measure = q$measure, Before = digits(q$before), After = digits(q$after),
             Change = format(signif(q$change, 3), scientific = TRUE), check.names = FALSE)
}

# The sentence over the app's tables.
.pex_dcea_sentence <- function(x, strategy) {
  sm <- x$summary[x$summary$strategy == strategy, , drop = FALSE]
  paste0(sm$strategy, " versus ", sm$comparator, ": ", tolower(sm$quadrant), ". Its net health ",
         "benefit is ", .pex_num_label(sm$net_health, 4), " QALYs (",
         .pex_num_label(sm$qalys_gained, 4), " gained by the patients, ",
         .pex_num_label(sm$qalys_lost, 4), " lost elsewhere), or ",
         .pex_num_label(sm$welfare_atkinson, 4), " weighted for equity by the Atkinson index",
         if (is.finite(sm$aversion_switch)) {
           paste0("; the weighted benefit turns sign at an aversion of ",
                  format(signif(sm$aversion_switch, 3)))
         }, ".")
}

#' Groups of a distributional analysis from a country's life table
#'
#' Builds the groups of [pex_dcea()] for any country (D283): each group's
#' health is its quality-adjusted life expectancy from `age`, from the
#' country's life table ([pex_life_table()]) with every age's hazard of death
#' multiplied by the group's mortality ratio, and the general population's
#' utilities by age multiplied by the group's utility ratio (at most 1).
#' Mortality and utility ratios by income, deprivation or education are
#' published for many countries where full tables of health by group are not.
#' Life years are counted at mid-year, without discounting, to age 100.
#'
#' @param country A country's name or code, as for [pex_life_table()].
#' @param groups The groups' names, from the worst off to the best off.
#' @param mortality_ratio Each group's hazard ratio of death against the
#'   whole population.
#' @param utility_ratio Each group's utility relative to the population's.
#' @param population Each group's number of people (or one number for each).
#' @param patients,opportunity_cost Each group's share of the patients and of
#'   the health lost to the costs; by default the groups' shares of the
#'   population.
#' @param age The age from which health is counted.
#' @param utility The population's utilities by age: a source of
#'   [pex_utility_norms()] or one number for every age.
#' @param male_share The share of men in the life table.
#'
#' @return A data frame with `group`, `population`, `health`, `patients` and
#'   `opportunity_cost`, as [pex_dcea_england()].
#' @seealso [pex_dcea()]
#' @export
#'
#' @examples
#' pex_dcea_groups("Spain", paste("Income", 1:5), c(1.4, 1.15, 1, 0.9, 0.75),
#'                 c(0.95, 0.98, 1, 1.01, 1.02), utility = "spain_3l")
pex_dcea_groups <- function(country, groups, mortality_ratio, utility_ratio = 1,
                            population = 1, patients = NULL, opportunity_cost = NULL,
                            age = 0, utility = 1, male_share = 0.5) {
  fn <- "pex_dcea_groups"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  k <- length(groups)
  if (!is.character(groups) || k < 2L || anyDuplicated(groups)) {
    refuse("'groups' must be two or more different names.")
  }
  each <- function(v, what, lo = 0) {
    if (!is.numeric(v) || !length(v) %in% c(1L, k) || any(!is.finite(v) | v < lo)) {
      refuse("'", what, "' must be one number, or one for each group, of ", lo, " or more.")
    }
    rep_len(v, k)
  }
  hr <- each(mortality_ratio, "mortality_ratio")
  ur <- each(utility_ratio, "utility_ratio")
  pop <- each(population, "population")
  share <- \(v, what) if (is.null(v)) pop / sum(pop) else each(v, what) / sum(each(v, what))
  lt <- pex_life_table(country, "both", male_share = male_share, start_age = age)
  u <- if (is.character(utility)) {
    pex_utility_norms(utility, "both", male_share = male_share, start_age = age)$utility
  } else if (is.numeric(utility) && length(utility) == 1L && utility >= 0 && utility <= 1) {
    rep(utility, nrow(lt))
  } else {
    refuse("'utility' must be a source of pex_utility_norms() or a number from 0 to 1.")
  }
  mu <- -log(1 - pmin(lt$q, 1 - 1e-12))
  health <- vapply(seq_len(k), function(g) {
    s <- cumprod(c(1, exp(-hr[g] * mu)))
    sum((utils::head(s, -1L) + s[-1L]) / 2 * pmin(u * ur[g], 1))
  }, 0)
  data.frame(group = groups, population = pop, health = health,
             patients = share(patients, "patients"),
             opportunity_cost = share(opportunity_cost, "opportunity_cost"),
             stringsAsFactors = FALSE)
}

#' Extended cost-effectiveness analysis by income group
#'
#' The health gained, the out-of-pocket spending averted and the cases of
#' catastrophic health spending averted in each income group when patients
#' move from the comparator to a strategy (D284), as in an extended
#' cost-effectiveness analysis (Verguet et al. 2016). A patient's yearly
#' spending is the undiscounted cost of the chosen cost categories in the
#' model's first year (a tree's whole cost) times the share paid out of pocket
#' under each strategy; spending is catastrophic when it is more than
#' `threshold` of the household's yearly income. With `income_sd`, incomes in a
#' group follow a log-normal distribution with the group's mean, so a share of
#' its patients spends catastrophically; without it, all or none do.
#'
#' @param results The results of [pex_run()] for a cohort model or a tree.
#' @param groups A data frame with `group`, `patients` (the number treated),
#'   `income` (mean yearly household income), `oop_comparator` and
#'   `oop_strategy` (the shares of the cost paid out of pocket, 0 to 1).
#' @param strategy,comparator The strategies; by default the model's
#'   comparator and the first other strategy.
#' @param threshold The share of income beyond which spending is
#'   catastrophic, such as 0.1 or 0.25.
#' @param income_sd The standard deviation of income within each group, as a
#'   share of its mean (one number or one per group); `NULL` for none.
#' @param categories The cost categories paid by patients; by default all.
#'
#' @return A data frame with a row for each group and a total: `group`,
#'   `patients`, `qalys_gained`, `oop_comparator`, `oop_strategy`,
#'   `oop_averted`, `catastrophic_comparator`, `catastrophic_strategy` and
#'   `catastrophic_averted` (numbers of patients).
#' @references Verguet S, Kim JJ, Jamison DT (2016). Extended
#'   cost-effectiveness analysis for health policy assessment: a tutorial.
#'   PharmacoEconomics 34(9), 913-923.
#' @seealso [pex_dcea()]
#' @export
#'
#' @examples
#' r <- pex_run(pex_example("hiv"))
#' g <- data.frame(group = c("Poorest", "Middle", "Richest"),
#'                 patients = c(500, 300, 200), income = c(4000, 12000, 40000),
#'                 oop_comparator = 0.6, oop_strategy = 0.1)
#' pex_ecea(r, g, threshold = 0.25, income_sd = 0.5)
pex_ecea <- function(results, groups, strategy = NULL, comparator = NULL, threshold = 0.1,
                     income_sd = NULL, categories = NULL) {
  fn <- "pex_ecea"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(results, "pex_results")) refuse("'results' must be the results of pex_run().")
  model <- results$model
  if (model$type == "des") refuse("a simulation's costs are its outcomes: use a cohort model.")
  need <- c("group", "patients", "income", "oop_comparator", "oop_strategy")
  if (!is.data.frame(groups) || nrow(groups) == 0L || !all(need %in% names(groups))) {
    refuse("'groups' must be a data frame with columns ", paste(need, collapse = ", "), ".")
  }
  ok <- \(v, hi = Inf) is.numeric(v) && all(is.finite(v) & v >= 0 & v <= hi)
  if (!ok(groups$patients) || !ok(groups$income) || any(groups$income <= 0) ||
      !ok(groups$oop_comparator, 1) || !ok(groups$oop_strategy, 1)) {
    refuse("patients and incomes must be numbers above 0 and out-of-pocket shares from 0 to 1.")
  }
  if (!is.numeric(threshold) || length(threshold) != 1L || !(threshold > 0 && threshold <= 1)) {
    refuse("'threshold' must be a share of income above 0, at most 1.")
  }
  k <- nrow(groups)
  if (!is.null(income_sd) && (!ok(income_sd) || !length(income_sd) %in% c(1L, k))) {
    refuse("'income_sd' must be one number, or one per group, of 0 or more.")
  }
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  strategy <- strategy %||% setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  cats <- categories %||% model$cost_categories$name
  if (!all(cats %in% model$cost_categories$name)) {
    refuse("'categories' must name cost categories of the model.")
  }
  # A patient's cost in the first year (a tree's whole cost), undiscounted.
  yearly <- function(s) {
    cy <- results$cycles_by_category
    if (is.null(cy)) {
      cc <- results$costs_by_category
      return(sum(cc$cost_undisc[cc$strategy == s & cc$category %in% cats]))
    }
    sum(cy$cost[cy$strategy == s & cy$category %in% cats & cy$time < 1])
  }
  c0 <- yearly(comparator)
  c1 <- yearly(strategy)
  dq <- results$summary$qaly[results$summary$strategy == strategy] -
    results$summary$qaly[results$summary$strategy == comparator]
  share <- function(spend) {
    cut <- spend / threshold
    if (is.null(income_sd)) return(as.numeric(groups$income < cut))
    cv <- rep_len(income_sd, k)
    sigma <- sqrt(log1p(cv^2))
    ifelse(cv > 0, stats::plnorm(cut, log(groups$income) - sigma^2 / 2, sigma),
           as.numeric(groups$income < cut))
  }
  o0 <- c0 * groups$oop_comparator
  o1 <- c1 * groups$oop_strategy
  n <- groups$patients
  out <- data.frame(group = as.character(groups$group), patients = n, qalys_gained = n * dq,
                    oop_comparator = n * o0, oop_strategy = n * o1, oop_averted = n * (o0 - o1),
                    catastrophic_comparator = n * share(o0), catastrophic_strategy = n * share(o1),
                    stringsAsFactors = FALSE)
  out$catastrophic_averted <- out$catastrophic_comparator - out$catastrophic_strategy
  total <- out[1L, ]
  total$group <- "Total"
  total[-1L] <- colSums(out[-1L])
  out <- rbind(out, total)
  rownames(out) <- NULL
  attr(out, "strategies") <- c(strategy = strategy, comparator = comparator)
  out
}

#' The distributional analysis over the probabilistic samples
#'
#' Repeats [pex_dcea()] for each sample of a probabilistic analysis (D285):
#' each sample's incremental cost and QALYs per patient are shared among the
#' groups as in the base case, giving the uncertainty of the net health
#' benefit, of the change in equally distributed health (social welfare) and
#' of the reduction in inequality, and the probability of each quadrant of the
#' equity-efficiency plane.
#'
#' @param psa The result of [pex_run_psa()].
#' @param groups,patients,threshold,aversion,kolm As for [pex_dcea()].
#' @param intervention,comparator The strategies compared; by default the
#'   model's comparator and the first other strategy.
#'
#' @return A list of class `pex_dcea_psa` with `samples` (each sample's
#'   `net_health`, `welfare_atkinson`, `welfare_kolm`, `sii_reduction` and
#'   `quadrant`), `summary` (the mean and 2.5% and 97.5% quantiles of each
#'   measure) and `quadrants` (the share of samples in each quadrant).
#' @seealso [pex_dcea()], [pex_run_psa()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' psa <- pex_run_psa(m, n_sim = 200)
#' pex_dcea_psa(psa, patients = 1000)$quadrants
pex_dcea_psa <- function(psa, groups = pex_dcea_england(), intervention = NULL,
                         comparator = NULL, patients = NULL, threshold = NULL,
                         aversion = 10.95, kolm = 0.15) {
  fn <- "pex_dcea_psa"
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(psa, "pex_psa")) fail("'psa' must be the result of pex_run_psa().")
  model <- psa$model
  groups <- .pex_dcea_groups(groups, fn)
  strategies <- psa$strategies
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  intervention <- intervention %||% setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(intervention, strategies, fn, "intervention")
  number <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  patients <- patients %||% model$analysis$population_people
  if (!number(patients) || patients <= 0) {
    fail("'patients' must be the number of patients treated, above 0.")
  }
  threshold <- threshold %||% model$settings$wtp
  if (!number(threshold) || threshold <= 0) fail("'threshold' must be a cost per QALY above 0.")
  if (!number(aversion) || aversion < 0 || !number(kolm) || kolm < 0) {
    fail("'aversion' and 'kolm' must be numbers from 0 up.")
  }
  k_i <- match(intervention, strategies)
  k_c <- match(comparator, strategies)
  inc_cost <- psa$cost[, k_i] - psa$cost[, k_c]
  inc_qaly <- psa$qaly[, k_i] - psa$qaly[, k_c]
  w <- groups$population / sum(groups$population)
  share_p <- groups$patients / sum(groups$patients)
  share_c <- groups$opportunity_cost / sum(groups$opportunity_cost)
  before <- .pex_dcea_measures(groups$health, w, aversion, kolm)
  total <- sum(groups$population)
  rows <- vapply(seq_along(inc_cost), function(i) {
    net <- patients * (share_p * inc_qaly[i] - share_c * inc_cost[i] / threshold)
    after <- .pex_dcea_measures(groups$health + net / groups$population, w, aversion, kolm)
    c(sum(net), total * (after[["ede_atkinson"]] - before[["ede_atkinson"]]),
      total * (after[["ede_kolm"]] - before[["ede_kolm"]]), before[["sii"]] - after[["sii"]])
  }, numeric(4L))
  samples <- data.frame(sample = seq_along(inc_cost), net_health = rows[1L, ],
                        welfare_atkinson = rows[2L, ], welfare_kolm = rows[3L, ],
                        sii_reduction = rows[4L, ])
  samples$quadrant <- mapply(.pex_dcea_quadrant, samples$net_health, samples$sii_reduction)
  measures <- c("net_health", "welfare_atkinson", "welfare_kolm", "sii_reduction")
  summary <- data.frame(
    measure = measures, mean = vapply(measures, \(m) mean(samples[[m]]), 0),
    lower = vapply(measures, \(m) stats::quantile(samples[[m]], 0.025, names = FALSE), 0),
    upper = vapply(measures, \(m) stats::quantile(samples[[m]], 0.975, names = FALSE), 0),
    row.names = NULL)
  quadrants <- as.data.frame(table(quadrant = samples$quadrant) / nrow(samples),
                             responseName = "share", stringsAsFactors = FALSE)
  structure(list(samples = samples, summary = summary, quadrants = quadrants,
                 strategies = c(intervention = intervention, comparator = comparator)),
            class = "pex_dcea_psa")
}

#' @export
print.pex_dcea_psa <- function(x, ...) {
  cat("Distributional analysis over", nrow(x$samples), "samples:",
      x$strategies[["intervention"]], "against", x$strategies[["comparator"]], "\n")
  print(x$summary, row.names = FALSE)
  print(x$quadrants, row.names = FALSE)
  invisible(x)
}
