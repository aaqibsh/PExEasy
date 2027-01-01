# Simulations' discount rates that change after some years (D413): as the
# cohort models' (.pex_discount_factors(), D249, D261), each rate holds for
# the time of its period (forward rates). `steps` holds the times of the
# changes on the engine's clock (`breaks`) and the rate of each period
# (`rates`, the first until the first change, per unit of the clock). The
# engine's own functions discount at one rate; these take the steps, and
# without steps they are the engine's own. A first rate of 0 still takes the
# later ones (D417); the undiscounted values call the engine's own.

# The logarithm of the discount factor at time t: the first rate before the
# first change (and before 0), then each rate for the time spent in its
# period.
.pex_disc_log <- function(t, steps) {
  rho <- log1p(steps$rates)
  b <- steps$breaks
  out <- rho[1L] * pmin(t, b[1L])
  ends <- c(b[-1L], Inf)
  for (k in seq_along(b)) out <- out + rho[k + 1L] * pmax(pmin(t, ends[k]) - b[k], 0)
  out
}

# The discounted time from 0 to t, the integral of the discount factor
# (negative for t below 0).
.pex_disc_area <- function(t, steps) {
  rho <- log1p(steps$rates)
  b <- steps$breaks
  piece <- function(r, len) if (r == 0) len else -expm1(-r * len) / r
  out <- piece(rho[1L], pmin(t, b[1L]))
  ends <- c(b[-1L], Inf)
  for (k in seq_along(b)) {
    len <- pmax(pmin(t, ends[k]) - b[k], 0)
    out <- out + exp(-.pex_disc_log(b[k], steps)) * piece(rho[k + 1L], len)
  }
  out
}

# The sum of the discount factors at times prv + j clen for j from j0 to
# j1 - 1, period by period, each a geometric series.
.pex_disc_cycle_sum <- function(prv, clen, j0, j1, steps) {
  rho <- log1p(steps$rates)
  b <- steps$breaks
  lo <- c(-Inf, b)
  hi <- c(b, Inf)
  out <- numeric(length(prv))
  for (k in seq_along(rho)) {
    first <- if (k == 1L) j0 else pmax(j0, ceiling((lo[k] - prv) / clen))
    last <- if (k == length(rho)) j1 - 1 else pmin(j1 - 1, ceiling((hi[k] - prv) / clen) - 1)
    m <- last - first + 1
    ok <- which(m > 0)
    if (length(ok) == 0L) next
    geo <- if (rho[k] == 0) m[ok] else expm1(-rho[k] * clen[ok] * m[ok]) / expm1(-rho[k] * clen[ok])
    out[ok] <- out[ok] + exp(-.pex_disc_log(prv[ok] + first[ok] * clen[ok], steps)) * geo
  }
  out
}

# A value counted at an event (the engine's disc_instant_v()).
.pex_disc_instant <- function(lcldr, lclcurtime, lclval, steps = NULL) {
  if (is.null(steps)) return(disc_instant_v(lcldr, lclcurtime, lclval))
  lclval * exp(-.pex_disc_log(lclcurtime, steps))
}

# A value counted over time, from lclprvtime to lclcurtime (the engine's
# disc_ongoing_v()).
.pex_disc_ongoing <- function(lcldr, lclprvtime, lclcurtime, lclval, steps = NULL) {
  if (is.null(steps)) {
    return(disc_ongoing_v(lcldr, lclprvtime, lclcurtime, lclval))
  }
  lclval * (.pex_disc_area(lclcurtime, steps) - .pex_disc_area(lclprvtime, steps))
}

# A value counted once per cycle (the engine's disc_cycle_v()): the engine's
# own count of the cycles, its undiscounted sum, and the cycles discounted as
# it discounts them, the j-th at lclprvtime plus j - 1 cycles.
.pex_disc_cycle <- function(lcldr, lclprvtime, cyclelength, lclcurtime, lclval, starttime,
                            max_cycles = NULL, steps = NULL) {
  if (is.null(steps)) {
    return(disc_cycle_v(lcldr, lclprvtime, cyclelength, lclcurtime, lclval, starttime,
                        max_cycles))
  }
  n <- length(lclcurtime)
  count <- disc_cycle_v(0, lclprvtime, cyclelength, lclcurtime, rep(1, n), starttime, max_cycles)
  rep_len(lclval, n) * .pex_disc_cycle_sum(rep_len(lclprvtime, n), rep_len(cyclelength, n),
                                           numeric(n), count, steps)
}

# A yearly discount rate per unit of the engine's clock (item 221): (1 + r)^(1
# / k) - 1, or r itself on a clock in years, where the power would move it by
# a rounding error (3% would become 0.030000000000000027) and WARDEN's results
# would no longer be reproduced exactly.
.pex_clock_rate <- function(r, per_year) if (per_year == 1) r else (1 + r)^(1 / per_year) - 1

# The steps of a simulation's settings, or NULL for one rate: the changes in
# years and on the engine's clock, and each period's rates of costs and of
# effects per year and per unit of the clock; a missing later rate keeps the
# one before.
.pex_des_disc_steps <- function(s) {
  after <- s$discount_after %||% NA_real_
  if (all(is.na(after))) return(NULL)
  per_year <- .pex_unit_per_year[[s$time_unit %||% "years"]]
  fill <- function(r, later) {
    rates <- c(r, rep_len(later %||% NA_real_, length(after)))
    for (k in seq_along(rates)[-1L]) if (is.na(rates[k])) rates[k] <- rates[k - 1L]
    rates
  }
  rc <- fill(s$discount_costs, s$discount_costs_after)
  re <- fill(s$discount_effects, s$discount_effects_after)
  clock <- function(r) .pex_clock_rate(r, per_year)
  list(years = list(costs = list(breaks = after, rates = rc),
                    effects = list(breaks = after, rates = re)),
       clock = list(costs = list(breaks = after * per_year, rates = clock(rc)),
                    effects = list(breaks = after * per_year, rates = clock(re))))
}
