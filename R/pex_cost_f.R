# Costs: drug costs from dosing (D274) ------------------------------------------

# The cheapest vials that hold `mg`: each vial size's count, by trying every
# count of the larger sizes up to what covers the dose alone (vial sizes are
# few), the smallest size filling the rest.
.pex_cheapest_vials <- function(mg, size, price) {
  o <- order(size)
  size <- size[o]
  price <- price[o]
  k <- length(size)
  best <- NULL
  best_cost <- Inf
  counts <- function(j, left, chosen) {
    if (j == 1L) {
      n1 <- max(0, ceiling(left / size[1L] - 1e-9))
      x <- c(n1, chosen)
      cost <- sum(x * price)
      if (cost < best_cost - 1e-12) {
        best <<- x
        best_cost <<- cost
      }
      return(invisible())
    }
    for (n in 0:ceiling(left / size[j] - 1e-9)) {
      counts(j - 1L, max(0, left - n * size[j]), c(n, chosen))
    }
  }
  counts(k, mg, integer(0))
  out <- numeric(k)
  out[o] <- best
  out
}

#' Drug cost from dosing
#'
#' The cost of a drug per administration and per cycle from its dosing
#' (D274): a dose per kilogram of weight, per square metre of body surface
#' area or flat, given to patients whose sizes follow a normal distribution,
#' with the drug's vial sizes and prices. Without vial sharing each patient's
#' dose is made up of the cheapest vials that hold it and the rest is wasted;
#' with sharing only the milligrams given are paid for, at the cheapest price
#' per milligram. The expected cost is averaged over the patients' sizes (the
#' distribution method, which NICE prefers to the dose of the mean patient).
#' Relative dose intensity scales the milligrams given.
#'
#' A stopping rule or a course of a few cycles is written in the model's
#' formula, such as `ifelse(time < 2, c_drug, 0)`.
#'
#' @param dose The dose per kilogram, per square metre or flat, in milligrams.
#' @param per `"kg"`, `"m2"` or `"flat"`.
#' @param size_mean,size_sd The mean and standard deviation of the patients'
#'   weight (kg) or body surface area (m2); not used for a flat dose.
#' @param vial_mg,vial_price The vial sizes in milligrams and their prices.
#' @param sharing `TRUE` when vials are shared, so that nothing is wasted.
#' @param intensity The relative dose intensity, the share of the planned dose
#'   given on average.
#' @param per_cycle Administrations per cycle, such as `cycle_weeks / 3` for
#'   every three weeks.
#' @param admin_cost The cost of each administration.
#'
#' @return A list with `cost_per_administration` (drug and administration),
#'   `cost_per_cycle`, `mg_given` and `mg_wasted` (mean per administration),
#'   `vials` (mean vials of each size per administration) and `method`.
#' @references NICE health technology evaluations manual (2022), section 4.4.
#' @seealso [pex_set_distribution()], [pex_inflate()]
#' @export
#'
#' @examples
#' # 3 mg/kg every three weeks, monthly cycles, 50 mg and 200 mg vials
#' pex_drug_cost(3, "kg", size_mean = 75, size_sd = 15, vial_mg = c(50, 200),
#'               vial_price = c(400, 1500), per_cycle = (365.25 / 12 / 7) / 3)
pex_drug_cost <- function(dose, per = c("kg", "m2", "flat"), size_mean = NA, size_sd = 0,
                          vial_mg, vial_price, sharing = FALSE, intensity = 1, per_cycle = 1,
                          admin_cost = 0) {
  fn <- "pex_drug_cost"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  per <- match.arg(per)
  one <- \(v) is.numeric(v) && length(v) == 1L && is.finite(v)
  if (!one(dose) || dose <= 0) refuse("'dose' must be a number of milligrams above 0.")
  if (per != "flat" && (!one(size_mean) || size_mean <= 0 || !one(size_sd) || size_sd < 0)) {
    refuse("give the patients' mean size above 0 and its standard deviation, 0 or more.")
  }
  if (!is.numeric(vial_mg) || !is.numeric(vial_price) || length(vial_mg) == 0L ||
      length(vial_mg) != length(vial_price) || any(!is.finite(vial_mg) | vial_mg <= 0) ||
      any(!is.finite(vial_price) | vial_price < 0)) {
    refuse("give each vial's milligrams above 0 and its price, 0 or more.")
  }
  if (length(vial_mg) > 4L) refuse("give at most four vial sizes.")
  for (a in c("intensity", "per_cycle", "admin_cost")) {
    v <- get(a)
    if (!one(v) || v < 0) refuse("'", a, "' must be a number of 0 or more.")
  }
  # The patients' sizes: 200 quantiles of the normal distribution (cut at a
  # tenth of the mean), each a 200th of the patients; one size for a flat
  # dose or no spread.
  sizes <- if (per == "flat" || size_sd == 0) {
    if (per == "flat") 1 else size_mean
  } else {
    pmax(stats::qnorm((seq_len(200L) - 0.5) / 200, size_mean, size_sd), size_mean / 10)
  }
  mg <- dose * sizes * intensity
  if (sharing) {
    per_mg <- min(vial_price / vial_mg)
    drug <- mean(mg) * per_mg
    vials <- stats::setNames(numeric(length(vial_mg)), vial_mg)
    j <- which.min(vial_price / vial_mg)
    vials[j] <- mean(mg) / vial_mg[j]
    wasted <- 0
  } else {
    # Each distinct dose's cheapest vials (doses repeat for a flat dose).
    used <- t(vapply(mg, \(m) .pex_cheapest_vials(m, vial_mg, vial_price),
                     numeric(length(vial_mg))))
    used <- matrix(used, ncol = length(vial_mg))
    vials <- stats::setNames(colMeans(used), vial_mg)
    drug <- mean(used %*% vial_price)
    wasted <- mean(used %*% vial_mg - mg)
  }
  per_admin <- drug + admin_cost
  list(cost_per_administration = per_admin, cost_per_cycle = per_admin * per_cycle,
       mg_given = mean(mg), mg_wasted = wasted, vials = vials,
       method = if (sharing) "vial sharing" else "cheapest vials, the rest wasted")
}

# Resource use times unit costs (D275) -----------------------------------------

#' Set state costs from resource use and unit costs
#'
#' Writes each state's cost of a cost category as the sum of the resources it
#' uses times their unit costs (D275), such as `2 * c_gp_visit + 0.1 *
#' c_admission`, so that the model's formulas keep the breakdown and each
#' quantity and unit cost can be a parameter that the analyses vary. A row
#' without a strategy is for every strategy; a strategy's own rows for a state
#' replace them for that strategy.
#'
#' @param model A Markov or partitioned survival model.
#' @param resources A data frame with columns `state`, `item` (a label),
#'   `quantity` and `unit_cost` (each a number or a formula, such as a
#'   parameter's name), and optionally `strategy`. Quantities are per cycle
#'   or per year as the cost category's unit says.
#' @param category The cost category set; it must exist.
#'
#' @return The model with the category's state values replaced, and the
#'   attribute `breakdown`: the rows with their formula terms.
#' @seealso [pex_drug_cost()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' use <- data.frame(state = c("CD4 200-500", "CD4 200-500", "AIDS"),
#'                   item = c("GP visit", "Blood test", "Admission"),
#'                   quantity = c(4, 2, 0.5), unit_cost = c(39, 8, 2500))
#' m2 <- pex_set_resource_costs(m, use, category = "medical")
#' m2$state_values[m2$state_values$value == "medical", ]
pex_set_resource_costs <- function(model, resources, category) {
  fn <- "pex_set_resource_costs"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!model$type %in% c("markov", "psm")) {
    refuse("the model must be Markov or partitioned survival.")
  }
  if (!is.character(category) || length(category) != 1L ||
      !category %in% model$cost_categories$name) {
    refuse("'category' must be one of the model's cost categories.")
  }
  if (!is.data.frame(resources) || !all(c("state", "item", "quantity", "unit_cost") %in%
                                        names(resources))) {
    refuse("'resources' must be a data frame with columns state, item, quantity and unit_cost.")
  }
  r <- resources
  r$strategy <- if (is.null(r$strategy)) "" else {
    ifelse(is.na(r$strategy), "", as.character(r$strategy))
  }
  r$state <- as.character(r$state)
  bad <- setdiff(r$state, model$states$name)
  if (length(bad)) refuse(.pex_q(bad[1L]), " is not a state of the model.")
  bad <- setdiff(r$strategy[nzchar(r$strategy)], model$strategies$name)
  if (length(bad)) refuse(.pex_q(bad[1L]), " is not a strategy of the model.")
  text <- \(v) if (is.numeric(v)) .pex_num_text(v) else trimws(as.character(v))
  q <- text(r$quantity)
  u <- text(r$unit_cost)
  if (any(!nzchar(q) | !nzchar(u))) refuse("each row needs a quantity and a unit cost.")
  wrap <- \(e) ifelse(grepl("^[A-Za-z0-9_.]+$", e), e, paste0("(", e, ")"))
  r$term <- paste(wrap(q), "*", wrap(u))
  rows <- list()
  for (s in model$strategies$name) {
    for (st in unique(r$state)) {
      own <- r[r$state == st & r$strategy == s, , drop = FALSE]
      use <- if (nrow(own)) own else r[r$state == st & !nzchar(r$strategy), , drop = FALSE]
      if (nrow(use)) {
        rows[[length(rows) + 1L]] <- data.frame(strategy = s, state = st, value = category,
                                                expression = paste(use$term, collapse = " + "),
                                                stringsAsFactors = FALSE)
      }
    }
  }
  x <- unclass(model)
  sv <- x$state_values
  keep <- !(sv$value == category & paste(sv$strategy, sv$state) %in%
              vapply(rows, \(d) paste(d$strategy, d$state), ""))
  x$state_values <- rbind(sv[keep, , drop = FALSE], .pex_df(do.call(rbind, rows), "state_values"))
  out <- .pex_as_model(x)
  attr(out, "breakdown") <- r[c("strategy", "state", "item", "term")]
  out
}

# Price agreements and generic prices (D276) -----------------------------------

#' Set a drug's price terms: discounts, agreements and generic prices
#'
#' Writes the terms of a price agreement and a later generic price into the
#' formulas that use a cost parameter (D276): a confidential discount, free
#' doses in the first years or after some years (a dose cap), a refund for the
#' patients who do not respond, and a price drop when the patent ends. Each
#' term becomes a parameter, such as `c_drug_discount`, so that the one-way,
#' threshold and probabilistic analyses can vary it, and each use of the cost
#' in the state values (and in values at the start or on arriving) becomes
#' `(c_drug * (1 - c_drug_discount) * ...)`. Calculations that use it are
#' rewritten too.
#'
#' Time is the model's time from the start, in years, at the start of each
#' cycle. For a drug given from the start this is the time on treatment and,
#' for the generic price, the calendar time; a drug started later, such as a
#' second line, needs the time in its state instead (`time_in_state`).
#'
#' @param model A Markov or partitioned survival model.
#' @param parameter The cost parameter, such as `"c_drug"`.
#' @param discount The share taken off the price, such as 0.25.
#' @param free_first Years from the start in which the drug is free.
#' @param free_after Years after which the drug is free (a dose cap).
#' @param refund,refund_years The share of the cost refunded in the first
#'   `refund_years`, such as the share of patients who do not respond when
#'   their response is assessed.
#' @param generic_year,generic_drop The year from which the generic price
#'   applies and the share by which the price falls then.
#' @param strategy The strategies whose values are rewritten; by default all.
#'   Calculations are rewritten only when every strategy is.
#'
#' @return The model with the new parameters and rewritten formulas.
#' @seealso [pex_drug_cost()], [pex_threshold()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m2 <- pex_set_price_terms(m, "c_lami", discount = 0.2, free_after = 2)
#' m2$state_values[m2$state_values$value == "drug", ][1:2, ]
pex_set_price_terms <- function(model, parameter, discount = 0, free_first = 0, free_after = Inf,
                                refund = 0, refund_years = 0, generic_year = Inf,
                                generic_drop = 0, strategy = NULL) {
  fn <- "pex_set_price_terms"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!model$type %in% c("markov", "psm")) {
    refuse("the model must be Markov or partitioned survival.")
  }
  if (!is.character(parameter) || length(parameter) != 1L ||
      !parameter %in% model$parameters$name) {
    refuse("'parameter' must be one of the model's parameters.")
  }
  one <- \(v, lo, hi) is.numeric(v) && length(v) == 1L && !is.na(v) && v >= lo && v <= hi
  for (a in c("discount", "refund", "generic_drop")) {
    if (!one(get(a), 0, 1)) refuse("'", a, "' must be a share from 0 to 1.")
  }
  for (a in c("free_first", "free_after", "refund_years", "generic_year")) {
    if (!one(get(a), 0, Inf)) refuse("'", a, "' must be a number of years, 0 or more.")
  }
  if (!is.null(strategy) && (!is.character(strategy) ||
                             !all(strategy %in% model$strategies$name))) {
    refuse("'strategy' must name strategies of the model.")
  }
  p <- parameter
  # Each term used: its parameter, value, description and factor.
  terms <- list(
    discount = list(discount > 0, discount, "Discount on the price of %s (share)",
                    "(1 - %s)"),
    free_first = list(free_first > 0, free_first, "Years from the start in which %s is free",
                      "ifelse(time < %s, 0, 1)"),
    free_after = list(is.finite(free_after), free_after, "Years after which %s is free",
                      "ifelse(time < %s, 1, 0)"),
    refund = list(refund > 0 && refund_years > 0, refund,
                  "Share of %s refunded in the first years", NULL),
    refund_years = list(refund > 0 && refund_years > 0, refund_years,
                        "Years in which %s is refunded", NULL),
    generic_drop = list(is.finite(generic_year) && generic_drop > 0, generic_drop,
                        "Share by which the price of %s falls when generic", NULL),
    generic_year = list(is.finite(generic_year) && generic_drop > 0, generic_year,
                        "Year from which %s is generic", NULL))
  used <- names(terms)[vapply(terms, `[[`, TRUE, 1L)]
  if (length(used) == 0L) refuse("give at least one term.")
  nm <- stats::setNames(paste0(p, "_", used), used)
  clash <- intersect(nm, c(model$parameters$name, model$calculations$name))
  if (length(clash)) {
    refuse("price terms of ", .pex_q(p), " are already set (", .pex_q(clash[1L]),
           "): edit their parameters.")
  }
  factors <- character()
  for (u in intersect(used, c("discount", "free_first", "free_after"))) {
    factors <- c(factors, sprintf(terms[[u]][[4L]], nm[[u]]))
  }
  if ("refund" %in% used) {
    factors <- c(factors, sprintf("ifelse(time < %s, 1 - %s, 1)", nm[["refund_years"]],
                                  nm[["refund"]]))
  }
  if ("generic_drop" %in% used) {
    factors <- c(factors, sprintf("ifelse(time < %s, 1, 1 - %s)", nm[["generic_year"]],
                                  nm[["generic_drop"]]))
  }
  new_text <- paste0("(", paste(c(p, factors), collapse = " * "), ")")
  map <- stats::setNames(new_text, p)
  x <- unclass(model)
  found <- FALSE
  for (sec in c("state_values", "entry_values", "start_values")) {
    d <- x[[sec]]
    if (is.null(d) || nrow(d) == 0L) next
    rows <- if (is.null(strategy)) seq_len(nrow(d)) else which(d$strategy %in% strategy)
    old <- d$expression[rows]
    d$expression[rows] <- .pex_rename_symbols(old, map)
    found <- found || any(d$expression[rows] != old)
    x[[sec]] <- d
  }
  if (is.null(strategy) && nrow(x$calculations)) {
    old <- x$calculations$expression
    x$calculations$expression <- .pex_rename_symbols(old, map)
    found <- found || any(x$calculations$expression != old)
  }
  if (!found) refuse("no formula of the chosen strategies uses ", .pex_q(p), ".")
  rows <- data.frame(name = unname(nm), value = vapply(terms[used], `[[`, 0, 2L),
                     description = sprintf(vapply(terms[used], `[[`, "", 3L), p),
                     stringsAsFactors = FALSE)
  x$parameters <- rbind(x$parameters, .pex_df(rows, "parameters"))
  .pex_as_model(x)
}

# Payer and societal perspectives (D278) ----------------------------------------

#' Costs from the payer's and society's perspectives
#'
#' Each strategy's costs from the payer's perspective (without the cost
#' categories whose `perspective` is `"societal"`, such as lost productivity,
#' informal care and travel) and from society's (all categories), with the
#' QALYs and each perspective's ICER against the comparator (D278), from one
#' base-case run. The model's setting `perspective` chooses which of the two
#' the other results and analyses count. In a patient-level simulation, the
#' cost outcomes (`outcomes` of kind `"cost"`) have the `perspective`.
#'
#' @param results The results of [pex_run()].
#' @param comparator The strategy compared with; by default the model's
#'   comparator, else the first strategy.
#'
#' @return A data frame with `strategy`, `cost_payer`, `cost_societal`,
#'   `qaly`, `icer_payer` and `icer_societal` (`NA` for the comparator).
#' @seealso [pex_productivity_cost()], [pex_settings()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$cost_categories <- rbind(m$cost_categories, data.frame(
#'   name = "productivity", description = "Work lost", unit = "cycle",
#'   perspective = "societal"))
#' m$state_values <- rbind(m$state_values, data.frame(
#'   strategy = rep(m$strategies$name, each = 3),
#'   state = rep(m$states$name[1:3], 2), value = "productivity",
#'   expression = rep(c("1000", "3000", "8000"), 2)))
#' pex_perspectives(pex_run(m))
pex_perspectives <- function(results, comparator = NULL) {
  fn <- "pex_perspectives"
  if (!inherits(results, "pex_results")) {
    stop(fn, "(): 'results' must be the results of pex_run().", call. = FALSE)
  }
  model <- results$model
  strategies <- results$summary$strategy
  k <- match(comparator %||% .pex_comparator(model), strategies)
  if (is.na(k)) stop(fn, "(): 'comparator' must be a strategy of the model.", call. = FALSE)
  cc <- results$costs_by_category
  soc <- .pex_societal_costs(model)
  total <- \(keep) vapply(strategies, \(s) sum(cc$cost[cc$strategy == s & keep]), 0)
  payer <- total(!cc$category %in% soc)
  society <- total(rep(TRUE, nrow(cc)))
  qaly <- results$summary$qaly
  icer <- function(cost) {
    out <- (cost - cost[k]) / (qaly - qaly[k])
    out[k] <- NA_real_
    out
  }
  data.frame(strategy = strategies, cost_payer = unname(payer), cost_societal = unname(society),
             qaly = qaly, icer_payer = unname(icer(payer)), icer_societal = unname(icer(society)),
             stringsAsFactors = FALSE)
}

# The cost categories, or a simulation's cost outcomes (L38), of society's
# perspective only.
.pex_societal_costs <- function(model) {
  if (model$type == "des") {
    oc <- model$outcomes
    oc$variable[oc$kind %in% "cost" & oc$perspective %in% "societal"]
  } else {
    model$cost_categories$name[model$cost_categories$perspective %in% "societal"]
  }
}

# The report's table of both perspectives, when a category is society's.
.pex_report_perspectives <- function(res) {
  m <- res$model
  soc <- .pex_societal_costs(m)
  if (length(soc) == 0L) return(NULL)
  tab <- pex_perspectives(res)
  cur <- m$settings$currency
  c("<h3>Costs from the payer's and society's perspectives</h3>",
    paste0("<p>The payer's costs leave out the categories of society's perspective (",
           .pex_xml(paste(.pex_q(soc), collapse = ", ")), "). The results above count the ",
           if (identical(m$settings$perspective, "societal")) "societal" else "payer's",
           " perspective.</p>"),
    .pex_html_table(data.frame(
      Strategy = tab$strategy, `Payer's costs` = .pex_fmt_cost(tab$cost_payer),
      `Society's costs` = .pex_fmt_cost(tab$cost_societal), QALYs = .pex_report_num(tab$qaly),
      `ICER (payer)` = ifelse(is.na(tab$icer_payer), "", .pex_money(tab$icer_payer, cur)),
      `ICER (society)` = ifelse(is.na(tab$icer_societal), "",
                                .pex_money(tab$icer_societal, cur)),
      check.names = FALSE), "lrrrrr", caption = "Both perspectives"))
}

#' Productivity costs by the human capital or friction cost method
#'
#' The cost of work lost to illness (D278): by the human capital method, every
#' day lost times the cost of a day's work; by the friction cost method, only
#' the days until the worker is replaced (the friction period), times the
#' elasticity of the work lost (the share not made up by others). The friction
#' period, elasticity and wages are set by each country's costing guidance,
#' such as the Dutch costing manual: give the current values. The result can
#' be the cost of a state per cycle in a category whose perspective is
#' `"societal"`.
#'
#' @param days_lost Days of work lost.
#' @param cost_per_day The cost of a day's work, such as the mean wage with the
#'   employer's costs.
#' @param method `"human_capital"` or `"friction"`.
#' @param friction_days The friction period in days, for the friction method.
#' @param elasticity The share of the work lost that is not made up, for the
#'   friction method.
#'
#' @return The productivity costs, one for each value of `days_lost`.
#' @seealso [pex_perspectives()]
#' @export
#'
#' @examples
#' pex_productivity_cost(c(30, 200), 250)
#' pex_productivity_cost(c(30, 200), 250, "friction", friction_days = 85,
#'                       elasticity = 0.8)
pex_productivity_cost <- function(days_lost, cost_per_day, method = c("human_capital", "friction"),
                                  friction_days = NULL, elasticity = 1) {
  fn <- "pex_productivity_cost"
  method <- match.arg(method)
  ok <- \(v) is.numeric(v) && length(v) >= 1L && all(is.finite(v)) && all(v >= 0)
  if (!ok(days_lost)) stop(fn, "(): 'days_lost' must be numbers of 0 or more.", call. = FALSE)
  if (!ok(cost_per_day) || length(cost_per_day) != 1L) {
    stop(fn, "(): 'cost_per_day' must be a number of 0 or more.", call. = FALSE)
  }
  if (method == "human_capital") return(days_lost * cost_per_day)
  if (is.null(friction_days) || !ok(friction_days) || length(friction_days) != 1L) {
    stop(fn, "(): the friction method needs 'friction_days', a number of days.", call. = FALSE)
  }
  if (!ok(elasticity) || length(elasticity) != 1L || elasticity > 1) {
    stop(fn, "(): 'elasticity' must be a share from 0 to 1.", call. = FALSE)
  }
  pmin(days_lost, friction_days) * elasticity * cost_per_day
}
