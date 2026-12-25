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
