# Survival curves and data: tools around the fits (items 160 to 166) ------------
#
# The general population's survival beside fitted curves, hazards from a
# survival table, censored data simulated from a curve, multi-state data
# reshaped, and a curve's survival with its draws written for another model.

#' The general population's expected survival
#'
#' The survival and hazard over time of a group of the general population of
#' a country, from its life table (`pex_life_table()`), starting at an age
#' with a share of men (item 160): the curve that fitted and extrapolated
#' curves are compared with (NICE DSU TSD 21), and that `plot()` of fitted
#' curves draws with `general =`.
#'
#' Each sex's yearly probability of death q at each age gives a constant
#' hazard -log(1 - q) through that year of age, the last age's (100) for ever
#' after; the group's survival is the mean of the men's and the women's,
#' weighted by their shares at the start, and its hazard theirs weighted by
#' those still alive.
#'
#' @param country A country's name or three-letter code, as in
#'   [pex_life_table()].
#' @param age The group's age at time 0, a whole number from 0 to 100.
#' @param times Times since the start, in years.
#' @param male_share The share of men at the start, from 0 to 1.
#'
#' @return A data frame with `time` (years), `survival` and `hazard` (per
#'   year), with attributes `country`, `age` and `male_share`.
#' @seealso [pex_fit_survival()] (its `plot()`), [pex_life_table()]
#' @export
#'
#' @examples
#' g <- pex_general_survival("GBR", age = 60, times = 0:5)
#' g
#' fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                          distributions = "weibull")
#' plot(fits, max_time = 30, general = pex_general_survival("GBR", 55))
pex_general_survival <- function(country, age, times = seq(0, 50, by = 0.5),
                                 male_share = 0.5) {
  fn <- "pex_general_survival"
  lt <- .pex_life_tables()
  k <- .pex_life_table_column(lt, country, fn)
  if (!is.numeric(age) || length(age) != 1L || !is.finite(age) || age != round(age) ||
      age < 0 || age > 100) {
    stop(fn, "(): 'age' must be a whole number from 0 to 100.", call. = FALSE)
  }
  if (!is.numeric(male_share) || length(male_share) != 1L || !is.finite(male_share) ||
      male_share < 0 || male_share > 1) {
    stop(fn, "(): 'male_share' must be a number from 0 to 1.", call. = FALSE)
  }
  if (!is.numeric(times) || length(times) == 0L || any(!is.finite(times) | times < 0)) {
    stop(fn, "(): 'times' must be years of at least 0.", call. = FALSE)
  }
  v <- .pex_general_values(lt, k, age, male_share, times)
  structure(data.frame(time = times, survival = v$survival, hazard = v$hazard),
            country = lt$countries$iso3[k], age = age, male_share = male_share)
}

# The general population's survival and hazard at `times` (years since the
# start at `age`): each sex's hazard is constant through each year of age.
.pex_general_values <- function(lt, k, age, male_share, times) {
  rows <- seq.int(age + 1L, length(lt$age))
  one <- function(q) {
    h <- -log1p(-pmin(q, 1))
    j <- pmin(floor(times), length(h) - 1L)
    cum <- c(0, cumsum(h))
    # Past the table's last age its hazard holds.
    H <- cum[j + 1L] + h[j + 1L] * (times - j)
    list(s = exp(-H), h = h[j + 1L])
  }
  m <- one(lt$male[rows, k] / 1e8)
  f <- one(lt$female[rows, k] / 1e8)
  alive <- male_share * m$s + (1 - male_share) * f$s
  hazard <- (male_share * m$s * m$h + (1 - male_share) * f$s * f$h) / alive
  hazard[alive == 0] <- max(m$h[length(m$h)], f$h[length(f$h)])
  list(survival = alive, hazard = hazard)
}

#' Hazards from a survival table
#'
#' Turns a survival table, such as a Kaplan-Meier curve read off a figure or
#' a published life table, into the hazard of each interval between its
#' times (item 164): the constant hazard that takes the survival from one
#' time to the next, `-log(S(t[i + 1]) / S(t[i])) / (t[i + 1] - t[i])`, or
#' those hazards smoothed with a moving average of `smooth` intervals,
#' weighted by their lengths; an interval in which the survival reaches 0
#' keeps its infinite hazard.
#'
#' @param time Times, increasing, the first usually 0.
#' @param survival The survival at each time, from 1 down, never rising.
#' @param smooth A whole number of intervals to average the hazards over (an
#'   odd number centres the average); 1 for no smoothing.
#'
#' @return A data frame with a row per interval: `start`, `end`, `survival`
#'   at the start, `hazard` (per unit of `time`) and `probability` of the
#'   event over the interval.
#' @seealso [pex_fit_piecewise()], [tp_pwexp()]
#' @export
#'
#' @examples
#' pex_hazard_table(c(0, 1, 2, 3, 5), c(1, 0.8, 0.65, 0.55, 0.4))
pex_hazard_table <- function(time, survival, smooth = 1L) {
  fn <- "pex_hazard_table"
  if (!is.numeric(time) || length(time) < 2L || any(!is.finite(time)) || any(diff(time) <= 0)) {
    stop(fn, "(): 'time' must be two or more increasing numbers.", call. = FALSE)
  }
  if (!is.numeric(survival) || length(survival) != length(time) || any(!is.finite(survival)) ||
      any(survival < 0 | survival > 1) || any(diff(survival) > 1e-12)) {
    stop(fn, "(): 'survival' must give one value from 0 to 1 per time, never rising.",
         call. = FALSE)
  }
  if (!is.numeric(smooth) || length(smooth) != 1L || smooth < 1 || smooth != round(smooth)) {
    stop(fn, "(): 'smooth' must be a whole number of intervals, 1 or more.", call. = FALSE)
  }
  n <- length(time)
  width <- diff(time)
  ratio <- survival[-1L] / survival[-n]
  hazard <- -log(ratio) / width
  hazard[survival[-n] == 0] <- NA_real_
  if (smooth > 1L) {
    before <- (smooth - 1L) %/% 2L
    after <- smooth - 1L - before
    raw <- hazard
    hazard <- vapply(seq_along(raw), function(i) {
      j <- max(1L, i - before):min(length(raw), i + after)
      ok <- j[is.finite(raw[j])]
      if (length(ok) == 0L) NA_real_ else sum(raw[ok] * width[ok]) / sum(width[ok])
    }, numeric(1))
    # An interval in which the survival reaches 0 keeps its infinite hazard,
    # the event certain in it (D417).
    hazard[is.infinite(raw)] <- Inf
  }
  data.frame(start = time[-n], end = time[-1L], survival = survival[-n], hazard = hazard,
             probability = -expm1(-hazard * width))
}

#' Censored survival data simulated from a curve
#'
#' Draws a data set of times to the event from a fitted or published curve
#' (item 166), with the censoring of a trial: people enter uniformly over
#' `accrual` and are followed until `follow_up` after the last entry, or
#' until a time drawn from an exponential censoring rate; a cure curve's
#' cured people never have the event. For checking a fit, planning a study or
#' teaching.
#'
#' Each time is the time at which the curve's survival falls to a uniform
#' random number, found on a fine grid of the curve to `max_time` and
#' interpolated on the log scale; one beyond `max_time` is censored there.
#'
#' @param curve A curve from [pex_survival_curve()], [pex_survival_fit()] or
#'   [pex_fit_survival()] (with `distribution` naming one of the latter's).
#' @param n Number of people (of each group, with several groups).
#' @param follow_up Follow-up after the last person enters, in years.
#' @param accrual Length of the time over which people enter, in years.
#' @param censor_rate A yearly rate of other censoring (loss to follow-up).
#' @param groups The rows of the curve's formulas to draw from (all by
#'   default), such as each arm.
#' @param max_time Longest time of the grid, in years.
#' @param distribution For the result of [pex_fit_survival()], the curve's
#'   name, such as `"weibull"`.
#' @param seed Random seed.
#'
#' @return A data frame with `time` (years), `event` (1 or 0) and, for a
#'   curve with several rows, the columns that name them (such as the group).
#' @seealso [pex_fit_survival()]
#' @export
#'
#' @examples
#' curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6)
#' d <- pex_simulate_survival(curve, n = 300, follow_up = 3, accrual = 2)
#' summary(d)
#' fits <- pex_fit_survival(d, "time", "event", "os", distributions = "weibull")
#' fits$weibull$parameters[, c("name", "value")]
pex_simulate_survival <- function(curve, n, follow_up, accrual = 0, censor_rate = 0,
                                  groups = NULL, max_time = 100, distribution = NULL,
                                  seed = 1L) {
  fn <- "pex_simulate_survival"
  curve <- .pex_one_curve(curve, distribution, fn)
  n <- .pex_check_n(n, "n", 1e7)
  for (arg in c("follow_up", "accrual", "censor_rate", "max_time")) {
    v <- get(arg)
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) || v < 0) {
      stop(fn, "(): '", arg, "' must be a number of at least 0.", call. = FALSE)
    }
  }
  if (follow_up + accrual <= 0) stop(fn, "(): the follow-up must last some time.", call. = FALSE)
  if (max_time <= 0) stop(fn, "(): 'max_time' must be above 0.", call. = FALSE)
  .pex_check_seed(seed, fn)
  forms <- curve$formulas
  rows <- groups %||% seq_len(nrow(forms))
  if (!is.numeric(rows) || any(!rows %in% seq_len(nrow(forms)))) {
    stop(fn, "(): 'groups' must be rows of the curve's formulas, 1 to ", nrow(forms), ".",
         call. = FALSE)
  }
  labels <- setdiff(names(forms), c("survival", "probability", "cure_fraction"))
  grid <- c(0, exp(seq(log(max_time * 1e-6), log(max_time), length.out = 4000L)))
  # The session's random numbers are put back afterwards (D417).
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  out <- lapply(rows, function(r) {
    s <- pmin(pmax(.pex_fit_survival_values(curve, r, grid), 0), 1)
    s <- cummin(s)
    u <- stats::runif(n)
    # The time at which S falls to u: on the log of S between grid points.
    j <- findInterval(-u, -s)
    j <- pmax(1L, j)
    beyond <- u < s[length(s)]
    t <- rep(Inf, n)
    inside <- which(!beyond)
    if (length(inside) > 0L) {
      lo <- pmin(j[inside], length(grid) - 1L)
      ls0 <- log(s[lo])
      ls1 <- log(s[lo + 1L])
      w <- ifelse(ls1 < ls0, (ls0 - log(u[inside])) / (ls0 - ls1), 0)
      t[inside] <- grid[lo] + pmin(pmax(w, 0), 1) * (grid[lo + 1L] - grid[lo])
    }
    entry <- stats::runif(n, 0, accrual)
    admin <- accrual + follow_up - entry
    other <- if (censor_rate > 0) stats::rexp(n, censor_rate) else rep(Inf, n)
    cens <- pmin(admin, other, max_time)
    d <- data.frame(time = pmin(t, cens), event = as.integer(t <= cens))
    if (length(labels) > 0L) d <- cbind(forms[rep(r, n), labels, drop = FALSE], d)
    d
  })
  out <- do.call(rbind, out)
  row.names(out) <- NULL
  out
}

# One curve from a fit of pex_fit_survival() (its best AIC, or
# `distribution`) or a curve itself.
.pex_one_curve <- function(curve, distribution, fn) {
  if (inherits(curve, "pex_survival_fits")) {
    curves <- Filter(\(f) inherits(f, "pex_survival_fit"), curve)
    if (is.null(distribution)) {
      aic <- vapply(curves, \(f) f$statistics$aic %||% NA_real_, numeric(1))
      distribution <- names(curves)[which.min(aic)]
    }
    if (!(is.character(distribution) && length(distribution) == 1L &&
          distribution %in% names(curves))) {
      stop(fn, "(): 'distribution' must be one of the fitted curves: ",
           paste(.pex_q(names(curves)), collapse = ", "), ".", call. = FALSE)
    }
    curve <- curves[[distribution]]
  }
  if (!inherits(curve, "pex_survival_fit")) {
    stop(fn, "(): 'curve' must be a curve from pex_survival_curve(), pex_survival_fit() or ",
         "pex_fit_survival().", call. = FALSE)
  }
  curve
}

#' Progression and death times as multi-state data, and back
#'
#' `pex_multistate_data()` turns each person's progression-free and overall
#' survival into the long form of multi-state data (item 162), a row per
#' person and move they could make from the state they are in, as mstate's
#' `msprep()` builds it for an illness-death model: from progression-free to
#' progressed and to dead, from time 0 to the end of progression-free
#' survival, and from progressed to dead, from progression to the end of
#' overall survival, with times on the clock since the start.
#' [pex_fit_multistate()] fits it. `pex_pfs_os_data()` turns such data back
#' into each person's two times.
#'
#' A death without progression ends both times at once (progression-free
#' survival counts death as its event), so a progression-free event at the
#' time of a death is taken as death without progression; progression at the
#' last time of follow-up adds no row from the progressed state, as it adds no
#' time in it.
#'
#' @param data A data frame with a row per person.
#' @param pfs_time,pfs_event,os_time,os_event Names of the columns of
#'   progression-free survival (its time and whether it ended with
#'   progression or death) and of overall survival.
#' @param id Name of a column of people's identifiers; by default their rows.
#' @param states The names of the three states.
#' @param from,to,start,stop,status For `pex_pfs_os_data()`: the columns of
#'   multi-state data, as [pex_fit_multistate()] names them.
#'
#' @return `pex_multistate_data()`: a data frame with `id`, `from`, `to`,
#'   `start`, `stop` and `status`, and the other columns of `data` for each
#'   row. `pex_pfs_os_data()`: a data frame with `id`, `pfs_time`,
#'   `pfs_event`, `os_time` and `os_event`.
#' @seealso [pex_fit_multistate()], [pex_psm_to_stm()]
#' @export
#'
#' @examples
#' d <- data.frame(pfs = c(1, 2, 3), pfs_e = c(1, 1, 0), os = c(2, 2, 3),
#'                 os_e = c(1, 1, 0))
#' ms <- pex_multistate_data(d, "pfs", "pfs_e", "os", "os_e")
#' ms
#' pex_pfs_os_data(ms, "from", "to", "start", "stop", "status")
pex_multistate_data <- function(data, pfs_time, pfs_event, os_time, os_event, id = NULL,
                                states = c("Progression-free", "Progressed", "Dead")) {
  fn <- "pex_multistate_data"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  col <- function(nm) {
    if (!is.character(nm) || length(nm) != 1L || !nm %in% names(data)) {
      stop(fn, "(): 'data' has no column ", .pex_q(nm), ".", call. = FALSE)
    }
    x <- data[[nm]]
    if (anyNA(x)) stop(fn, "(): ", .pex_q(nm), " has missing values.", call. = FALSE)
    x
  }
  tp <- col(pfs_time)
  ep <- as.numeric(col(pfs_event))
  to <- col(os_time)
  eo <- as.numeric(col(os_event))
  if (!is.numeric(tp) || !is.numeric(to) || any(tp < 0) || any(to < 0)) {
    stop(fn, "(): the times must be numbers of at least 0.", call. = FALSE)
  }
  if (any(!ep %in% 0:1) || any(!eo %in% 0:1)) {
    stop(fn, "(): the events must be 1 or 0 (or TRUE and FALSE).", call. = FALSE)
  }
  bad <- which(tp > to + 1e-12)
  if (length(bad) > 0L) {
    stop(fn, "(): row ", bad[1L], " has progression-free survival longer than overall ",
         "survival.", call. = FALSE)
  }
  if (!is.character(states) || length(states) != 3L || anyDuplicated(states)) {
    stop(fn, "(): 'states' must be three different names.", call. = FALSE)
  }
  ids <- if (is.null(id)) seq_len(nrow(data)) else col(id)
  # A progression-free event at the time of death with the death an event is
  # a death without progression, unless the death came later.
  died_first <- ep == 1 & eo == 1 & abs(tp - to) < 1e-12
  progressed <- ep == 1 & !died_first
  rest <- data[setdiff(names(data), c(pfs_time, pfs_event, os_time, os_event, id))]
  make <- function(rows, from, to_state, start, stop, status) {
    if (length(rows) == 0L) return(NULL)
    cbind(data.frame(id = ids[rows], from = from, to = to_state, start = start, stop = stop,
                     status = status), rest[rows, , drop = FALSE])
  }
  all_rows <- seq_len(nrow(data))
  out <- rbind(
    make(all_rows, states[1L], states[2L], 0, tp, as.integer(progressed)),
    make(all_rows, states[1L], states[3L], 0, tp, as.integer(died_first)),
    make(which(progressed & to > tp), states[2L], states[3L], tp[progressed & to > tp],
         to[progressed & to > tp], as.integer(eo[progressed & to > tp] == 1)))
  out <- out[order(match(out$id, ids), out$from != states[1L]), , drop = FALSE]
  row.names(out) <- NULL
  out
}

#' @rdname pex_multistate_data
#' @export
pex_pfs_os_data <- function(data, from, to, start, stop, status, id = "id",
                            states = c("Progression-free", "Progressed", "Dead")) {
  fn <- "pex_pfs_os_data"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  for (nm in c(from, to, start, stop, status, id)) {
    if (!nm %in% names(data)) stop(fn, "(): 'data' has no column ", .pex_q(nm), ".", call. = FALSE)
  }
  people <- unique(data[[id]])
  one <- function(p) {
    d <- data[data[[id]] == p, , drop = FALSE]
    first <- d[d[[from]] == states[1L], , drop = FALSE]
    if (nrow(first) == 0L) {
      stop(fn, "(): person ", .pex_q(as.character(p)), " has no row from ", .pex_q(states[1L]),
           ".", call. = FALSE)
    }
    pfs <- max(first[[stop]])
    went <- first[first[[status]] == 1, , drop = FALSE]
    if (nrow(went) == 0L) return(c(pfs, 0, pfs, 0))
    if (went[[to]][1L] == states[3L]) return(c(pfs, 1, pfs, 1))
    later <- d[d[[from]] == states[2L], , drop = FALSE]
    if (nrow(later) == 0L) return(c(pfs, 1, pfs, 0))
    c(pfs, 1, max(later[[stop]]), as.numeric(any(later[[status]] == 1 &
                                                   later[[to]] == states[3L])))
  }
  v <- t(vapply(people, one, numeric(4)))
  data.frame(id = people, pfs_time = v[, 1L], pfs_event = v[, 2L], os_time = v[, 3L],
             os_event = v[, 4L], row.names = NULL)
}

#' A curve's survival and its draws written for another model
#'
#' The survival of a fitted or published curve at chosen times, with draws of
#' its parameters as the PSA draws them (item 161), as a table to use in a
#' model built elsewhere: a row per time and profile (such as each group),
#' the estimate, and a column per draw; written to a CSV file or a workbook
#' when `file` is given.
#'
#' @param fit A curve from [pex_survival_curve()], [pex_survival_fit()] or
#'   [pex_fit_survival()].
#' @param times Times, in years since the start.
#' @param n_sim Number of draws (0 for the estimates alone), up to 10,000.
#' @param file Optional path of a `.csv` file or an `.xlsx` workbook.
#' @param distribution For the result of [pex_fit_survival()], the curve's
#'   name; by default the one with the lowest AIC.
#' @param seed Random seed of the draws.
#'
#' @return A data frame with the profile's columns, `time`, `estimate` and
#'   `draw_1`, `draw_2`, ...; invisibly when `file` is given.
#' @seealso [pex_survival_predict()]
#' @export
#'
#' @examples
#' curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6,
#'                             cov = matrix(c(0.01, 0, 0, 0.02), 2))
#' head(pex_export_curves(curve, times = 0:10, n_sim = 5))
pex_export_curves <- function(fit, times, n_sim = 1000L, file = NULL, distribution = NULL,
                              seed = 12345L) {
  fn <- "pex_export_curves"
  curve <- .pex_one_curve(fit, distribution, fn)
  if (!(is.numeric(n_sim) && length(n_sim) == 1L && is.finite(n_sim) && n_sim >= 0 &&
        n_sim == round(n_sim) && n_sim <= 1e4)) {
    stop(fn, "(): 'n_sim' must be 0 or a whole number of draws up to 10,000.", call. = FALSE)
  }
  if (!is.numeric(times) || length(times) == 0L || any(!is.finite(times) | times < 0)) {
    stop(fn, "(): 'times' must be years of at least 0.", call. = FALSE)
  }
  draws <- .pex_survival_draws(curve, times, as.integer(n_sim), seed, fn)
  forms <- curve$formulas
  labels <- setdiff(names(forms), c("survival", "probability", "cure_fraction"))
  out <- do.call(rbind, lapply(seq_len(nrow(forms)), function(k) {
    m <- draws[[k]]
    d <- data.frame(forms[rep(k, length(times)), labels, drop = FALSE], time = times,
                    estimate = m[1L, ], row.names = NULL, check.names = FALSE)
    if (n_sim > 0L) {
      extra <- t(m[-1L, , drop = FALSE])
      colnames(extra) <- paste0("draw_", seq_len(n_sim))
      d <- cbind(d, extra)
    }
    d
  }))
  if (is.null(file)) return(out)
  if (!is.character(file) || length(file) != 1L) {
    stop(fn, "(): 'file' must be one path.", call. = FALSE)
  }
  if (grepl("\\.xlsx$", file, ignore.case = TRUE)) {
    writeBin(.pex_xlsx(list(Survival = out)), file)
  } else {
    utils::write.csv(out, file, row.names = FALSE, fileEncoding = "UTF-8")
  }
  invisible(out)
}

# Each profile's survival at `times` (years): a matrix with a row per draw,
# the estimate first, and a column per time.
.pex_survival_draws <- function(curve, times, n_sim, seed, fn) {
  pars <- curve$parameters
  values <- matrix(pars$value, 1L, nrow(pars), dimnames = list(NULL, pars$name))
  if (n_sim > 0L) {
    bare <- .pex_as_model(list(parameters = pars, correlations = curve$correlations))
    values <- rbind(values, pex_sample_parameters(bare, n_sim, seed)[, pars$name, drop = FALSE])
  }
  R <- nrow(values)
  sandbox <- .pex_sandbox()
  lapply(seq_len(nrow(curve$formulas)), function(k) {
    where <- paste0(fn, "(): the survival formula")
    expr <- .pex_parse(curve$formulas$survival[k], where)
    env <- new.env(parent = sandbox)
    for (j in seq_len(ncol(values))) assign(colnames(values)[j], values[, j], envir = env)
    tb <- curve$tables
    for (nm in unique(tb$name)) {
      assign(nm, .pex_table(tb$x[tb$name == nm], tb$y[tb$name == nm], nm,
                            by = tb$by[tb$name == nm]), envir = env)
    }
    matrix(vapply(times, function(t) {
      env$time <- env$time_in_state <- t
      .pex_eval(expr, env, R, where)
    }, numeric(R)), R, length(times))
  })
}
