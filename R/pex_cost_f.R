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
