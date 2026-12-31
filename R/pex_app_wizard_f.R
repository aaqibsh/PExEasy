# PExEasy: a model built from questions in plain words (D124, D162-D166) ----

# Build a model step by step, on the Start page, asks a researcher without
# training in health economics for what they know, in the words of their
# sources: the options to compare, the course of the disease, the age of the
# people, and numbers from studies (how many of 100 people get worse or die
# within a year, in their first year in a state where it differs, D165,
# hazard ratios, yearly and one-off costs, quality of life and its drops for
# some weeks, D163, and events that happen again and again, with their
# yearly rates and rate ratios, D164). It builds a Markov model, a
# partitioned survival model from survival curves read at two times (D195),
# or a patient-level simulation (D162), in which people can also have
# characteristics other than age that change their risks (D166), whose
# parameters, calculations and transitions or reactions an expert can read
# and edit. The numbers are per year whatever the cycle: the formulas
# convert them, so that they stay right if the cycle length is changed
# later; a simulation turns them into rates.

# The shapes of step 2, each from the best state to death.
.pex_wizard_shapes <- list(
  alive_dead = list(label = "Alive or dead", states = c("Alive", "Dead")),
  healthy_sick = list(label = "Healthy, sick or dead", states = c("Healthy", "Sick", "Dead")),
  stages = list(label = "Stages of a disease that gets worse",
                states = c("Mild", "Moderate", "Severe", "Dead")),
  cancer = list(label = "Before and after a cancer progresses",
                states = c("Progression-free", "Progressed", "Dead")))

# The cycles of step 3: their length in years and the unit they are shown in.
.pex_wizard_cycles <- list(
  year = list(label = "Each year", text = "a year", length = 1, unit = "years"),
  `6 months` = list(label = "Every 6 months", text = "6 months", length = 0.5, unit = "months"),
  `3 months` = list(label = "Every 3 months", text = "3 months", length = 0.25, unit = "months"),
  month = list(label = "Each month", text = "a month", length = 1 / 12, unit = "months"))

# The years in which the yearly risk of death from other causes doubles:
# Gompertz's law of mortality, about 8 years in people (Finch, Pike and Witten
# 1990, doi:10.1126/science.2392680).
.pex_wizard_doubling <- 8

# The years in which that risk doubles: step 3's answer (D192), or Gompertz's
# 8 where there is none.
.pex_wizard_doubling_years <- function(a) {
  if (.pex_wizard_finite(a$other_doubling)) a$other_doubling else .pex_wizard_doubling
}

# A lifetime ends at this age.
.pex_wizard_max_age <- 100

# The life table of step 3 that the model uses itself (D237): `lt` is
# list(country, sex, share). A data frame of the yearly probabilities of death
# `q` at every age from 0 to 100: from the age at the start on, those of
# pex_life_table() from that age, whose mix of men and women is the share at
# that age; below it, those from age 0, which only a lower age in a
# sensitivity analysis reads. NULL if the country, sex or age cannot be read.
.pex_wizard_life_table <- function(lt, age) {
  if (is.null(lt) || !.pex_wizard_finite(age) || age < 0 ||
      !is.character(lt$country) || length(lt$country) != 1L || !nzchar(lt$country)) {
    return(NULL)
  }
  share <- if (identical(lt$sex, "both")) lt$share else 0.5
  read <- function(from) {
    tryCatch(pex_life_table(lt$country, lt$sex, share, from), error = function(e) NULL)
  }
  from <- min(floor(age), .pex_wizard_max_age)
  older <- read(from)
  if (is.null(older) || from == 0) return(older)
  younger <- read(0)
  rbind(younger[younger$age < from, , drop = FALSE], older)
}

# A simulation's draw of the time to death from other causes by the life
# table `tb` of .pex_wizard_life_table() (D237): its ages 0 to 100 and the
# yearly rates -log(1 - q), from each person's age, times the hazard ratio
# `hr` (a name, or NULL). A probability of 1 becomes a rate that kills within
# days, as Inf is not a number a formula can write.
.pex_wizard_table_draw <- function(tb, hr = NULL) {
  x <- .pex_wizard_table_parts(tb)
  paste0("qpiecewise(runif(1), ", x$times, ", ", x$rates, ", from = age",
         if (!is.null(hr)) paste0(", hr = ", hr), ")")
}

# The ages and yearly rates of the life table `tb` as a formula writes them:
# `times` and `rates`.
.pex_wizard_table_parts <- function(tb) {
  rates <- -log1p(-pmin(tb$q, 1 - 1e-12))
  list(times = paste0(min(tb$age), ":", max(tb$age)),
       rates = paste0("c(", paste(sprintf("%.6g", rates), collapse = ", "), ")"))
}

# The number of 100 people who die within a year at the age at the start, by
# the life table of step 3 (D237), or NA.
.pex_wizard_table_risk <- function(lt, age) {
  tb <- .pex_wizard_life_table(lt, age)
  if (is.null(tb)) NA_real_ else 100 * tb$q[tb$age == min(floor(age), .pex_wizard_max_age)]
}

# Rounding errors allowed in the sums of the moves out of a state.
.pex_wizard_tol <- 1e-9

# The most people step 8 simulates to review a simulation, a few seconds, and
# on the website, where the simulation engine runs slower (D181).
.pex_wizard_review_people <- 10000L
.pex_wizard_web_review_people <- 1000L

# The most weeks that a drop in quality of life lasts: it counts in full when
# it starts, and a longer change is better as a state of its own (D163).
.pex_wizard_max_weeks <- 52

# The most times a year that a simulation draws an event that happens again
# and again, rate ratios included: once a week, so that it runs in reasonable
# time (D164).
.pex_wizard_max_rate <- 52

# With events that happen again and again, step 8 simulates at most about
# this many of their draws, by a bound, but at least this many people (D164).
.pex_wizard_review_events <- 1e5
.pex_wizard_review_min <- 100L

# Names and numbers ------------------------------------------------------------

# The id of a number box: the prefix and each name's UTF-8 bytes in
# hexadecimal, so that any name gives a valid id and a value follows its
# states and strategies when others are added, removed or moved.
.pex_wizard_id <- function(prefix, ...) {
  hex <- vapply(c(...), \(x) paste(as.character(charToRaw(enc2utf8(x))), collapse = ""),
                character(1), USE.NAMES = FALSE)
  paste(c(prefix, hex), collapse = "_")
}

# Names made unique in order, a repeat taking "_2", "_3" and so on, and cut to
# at most `max_chars` characters. A name in `taken`, or one that ends in a
# name that WARDEN keeps for itself, such as "_undisc", takes a number as a
# repeat does (D164).
.pex_wizard_unique <- function(x, max_chars, taken = character(0)) {
  for (i in seq_along(x)) {
    base <- sub("_+$", "", substr(x[i], 1L, max_chars))
    name <- base
    k <- 1L
    while (name %in% x[seq_len(i - 1L)] || name %in% taken ||
           any(endsWith(name, .pex_warden_suffixes))) {
      k <- k + 1L
      suffix <- paste0("_", k)
      name <- paste0(sub("_+$", "", substr(base, 1L, max_chars - nchar(suffix))), suffix)
    }
    x[i] <- name
  }
  x
}

# The ASCII letters of the letters of Latin-1 (U+00C0 to U+00FF), so that a
# name keeps its accented letters; NA for the two signs among them.
.pex_wizard_latin1 <- c(
  "A", "A", "A", "A", "A", "A", "AE", "C", "E", "E", "E", "E", "I", "I", "I", "I",
  "D", "N", "O", "O", "O", "O", "O", NA, "O", "U", "U", "U", "U", "Y", "TH", "ss",
  "a", "a", "a", "a", "a", "a", "ae", "c", "e", "e", "e", "e", "i", "i", "i", "i",
  "d", "n", "o", "o", "o", "o", "o", NA, "o", "u", "u", "u", "u", "y", "th", "y")

# Names with the letters of Latin-1 as ASCII letters, in any locale.
.pex_wizard_ascii <- function(x) {
  vapply(x, function(s) {
    code <- utf8ToInt(enc2utf8(s))
    if (anyNA(code)) return(s)
    out <- intToUtf8(code, multiple = TRUE)
    latin <- code >= 192L & code <= 255L
    out[latin] <- .pex_wizard_latin1[code[latin] - 191L]
    paste(out[!is.na(out)], collapse = "")
  }, character(1), USE.NAMES = FALSE)
}

# The part of the parameters' names that stands for each state, strategy or
# event: its lower-case ASCII letters and digits (accented ones as plain
# letters), any other characters becoming "_", at most 20 characters, unique;
# a name with none of those characters, or whose names would end in a name
# that WARDEN keeps for itself, such as "_undisc" (D164), becomes the kind
# and its position ("state4").
.pex_wizard_key <- function(x, kind) {
  key <- gsub("[^a-z0-9]+", "_", tolower(.pex_wizard_ascii(x)), useBytes = TRUE)
  key <- gsub("^_+|_+$", "", key)
  kept <- vapply(paste0("_", key, recycle0 = TRUE), \(k) any(endsWith(k, .pex_warden_suffixes)),
                 logical(1), USE.NAMES = FALSE)
  empty <- !nzchar(key) | kept
  key[empty] <- paste0(kind, which(empty))
  .pex_wizard_unique(key, 20L)
}

# A finite number.
.pex_wizard_finite <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)

# An answer left out: NULL or NA, but not NaN, which stands for a box whose
# text is not a number.
.pex_wizard_none <- function(x) {
  is.null(x) || (length(x) == 1L && is.na(x) && !(is.numeric(x) && is.nan(x)))
}

# A number as it was typed, with a thousands separator.
.pex_wizard_num <- function(x) {
  format(x, digits = 15, big.mark = ",", scientific = FALSE, trim = TRUE)
}

# "A", "A and B", "A, B and C".
.pex_wizard_and <- function(x, word = "and") {
  if (length(x) < 2L) return(x)
  paste(paste(x[-length(x)], collapse = ", "), word, x[length(x)])
}

# The states in which people are alive: all but the last.
.pex_wizard_living <- function(a) a$states[-length(a$states)]

# The id of a parameter: its kind and the names it belongs to.
.pex_wizard_pid <- function(...) paste(..., sep = "\r", recycle0 = TRUE)

# The states that people arrive in: those that the moves of step 4 reach and,
# with death from other causes, death; in a partitioned survival model, whose
# curves do not say who enters the other states, death alone (D195).
.pex_wizard_reached <- function(a) {
  dead <- a$states[length(a$states)]
  if (identical(a$type, "psm")) return(dead)
  to <- .pex_wizard_up(a)$to
  if (!.pex_wizard_none(a$other_death)) to <- c(to, dead)
  a$states[a$states %in% to]
}

# The survival curves of a partitioned survival model (D195), one for each
# living state: the share of people alive in it or in a better state, the
# last one being overall survival. `still` says whom a curve counts, `leave`
# what lowers it, and `first` and `second` hold how many of 100 people are
# still in it at the two times of step 4 (NA where blank).
.pex_wizard_curves <- function(a) {
  living <- .pex_wizard_living(a)
  n <- length(living)
  last <- seq_len(n) == n
  or <- vapply(seq_len(n), \(k) .pex_wizard_and(living[seq_len(k)], "or"), character(1))
  k <- match(living, a$curves$state)
  data.frame(state = living, still = ifelse(last, "alive", paste("alive in", or)),
             leave = ifelse(last, "dying", paste("leaving", or)),
             first = a$curves$first[k], second = a$curves$second[k])
}

# The problem with the survival curves of step 4 (D195), or NULL: the first
# time at which they are read is above 0 and the second, if any, later; each
# curve has a number of 100 people still in it at the first time, above 0 and
# below 100, and at the second time, if any, a smaller one; and no curve is
# above the curve of the next state, which counts its people too.
.pex_wizard_curve_problem <- function(a) {
  finite <- .pex_wizard_finite
  none <- .pex_wizard_none
  num <- .pex_wizard_num
  t1 <- a$curve_years[1L]
  t2 <- a$curve_years[2L]
  if (!(finite(t1) && t1 > 0)) {
    return("The first time at which the curves are read must be a number of years above 0.")
  }
  if (!none(t2) && !(finite(t2) && t2 > t1)) {
    return(paste("The second time at which the curves are read must be a number of years above",
                 "the first, or blank."))
  }
  cv <- .pex_wizard_curves(a)
  after <- \(t) paste0("after ", num(t), " year", if (t != 1) "s")
  for (k in seq_len(nrow(cv))) {
    s1 <- cv$first[k]
    s2 <- cv$second[k]
    still <- cv$still[k]
    if (none(s1)) {
      return(paste0("Enter how many of 100 people are still ", still, " ", after(t1), "."))
    }
    if (!(finite(s1) && s1 > 0 && s1 < 100)) {
      return(paste0("The number of 100 people still ", still, " ", after(t1), " must be a number ",
                    "above 0 and below 100."))
    }
    if (none(s2)) next
    if (none(t2)) {
      return(paste("Give the second time at which the curves are read, or leave the numbers of",
                   "that time blank."))
    }
    if (!(finite(s2) && s2 > 0 && s2 < s1)) {
      return(paste0("The number of 100 people still ", still, " ", after(t2), " must be a number ",
                    "above 0 and below the number ", after(t1), " (", num(s1), ")."))
    }
  }
  for (k in seq_len(nrow(cv) - 1L)) {
    for (j in 1:2) {
      x <- if (j == 1L) cv$first[k + 0:1] else cv$second[k + 0:1]
      if (!anyNA(x) && x[1L] > x[2L]) {
        return(paste0("A", substring(after(a$curve_years[j]), 2L), ", ", num(x[1L]),
                      " of 100 people are still ",
                      cv$still[k], " but only ", num(x[2L]), " are still ", cv$still[k + 1L],
                      ", which counts them too: the first number cannot be the larger."))
      }
    }
  }
  NULL
}

# The fitted curves a simulation's move can be (L42; L48), by the names of
# qcurve(): each one's label, its parameters in qcurve()'s order (as flexsurv
# and the Fit page name them; a spline's gammas and knots on log time), and
# its location parameter, which covariates change: times exp() of their
# coefficients times their values, or plus them where `additive` (a meanlog,
# a mu, a spline's gamma0); none for the poly-Weibull, which takes no
# covariates on the Fit page either.
.pex_wizard_curve_families <- list(
  exponential = list(label = "exponential", pars = "rate", location = 1L, additive = FALSE),
  weibull = list(label = "Weibull", pars = c("shape", "scale"), location = 2L, additive = FALSE),
  weibull_ph = list(label = "Weibull (proportional hazards)", pars = c("shape", "scale"),
                    location = 2L, additive = FALSE),
  gompertz = list(label = "Gompertz", pars = c("shape", "rate"), location = 2L,
                  additive = FALSE),
  loglogistic = list(label = "log-logistic", pars = c("shape", "scale"), location = 2L,
                     additive = FALSE),
  lognormal = list(label = "lognormal", pars = c("meanlog", "sdlog"), location = 1L,
                   additive = TRUE),
  gamma = list(label = "gamma", pars = c("shape", "rate"), location = 2L, additive = FALSE),
  gengamma = list(label = "generalised gamma", pars = c("mu", "sigma", "Q"), location = 1L,
                  additive = TRUE),
  genf = list(label = "generalised F", pars = c("mu", "sigma", "Q", "P"), location = 1L,
              additive = TRUE),
  polyweibull = list(label = "poly-Weibull", pars = c("shape1", "scale1", "shape2", "scale2"),
                     location = NA_integer_, additive = FALSE),
  spline = list(label = "spline, hazard scale", pars = c("gammas", "knots"), location = 1L,
                additive = TRUE),
  spline_odds = list(label = "spline, odds scale", pars = c("gammas", "knots"), location = 1L,
                     additive = TRUE),
  spline_normal = list(label = "spline, normal scale", pars = c("gammas", "knots"),
                       location = 1L, additive = TRUE))

# Numbers written one after another, separated by commas or spaces, such as a
# spline's gammas: NaN in place of what is not a number.
.pex_wizard_numbers <- function(x) {
  if (is.null(x) || length(x) != 1L || is.na(x)) return(numeric(0))
  parts <- strsplit(trimws(as.character(x)), "[,;[:space:]]+")[[1L]]
  parts <- parts[nzchar(parts)]
  vapply(parts, \(v) {
    n <- suppressWarnings(as.numeric(v))
    if (length(n) == 1L && !is.na(n)) n else NaN
  }, 0, USE.NAMES = FALSE)
}

# The moves that happen: those with a number above 0 in the table of moves of
# step 4 or in that of the first year in a state (D165), and in a simulation
# those given by fitted curves (L42), in the order of the states, with
# `number` (0 where its box in the table of moves is blank) and `first`, its
# first-year number (NA where blank).
.pex_wizard_up <- function(a) {
  id <- .pex_wizard_pid
  mv <- a$moves
  fy <- a$first_year
  cv <- a$move_curves
  if (is.null(cv)) cv <- data.frame(from = character(0), to = character(0))
  out <- unique(rbind(mv[c("from", "to")], fy[c("from", "to")], cv[c("from", "to")]))
  pair <- id(out$from, out$to)
  k <- match(pair, id(mv$from, mv$to))
  out$number <- ifelse(is.na(k), 0, mv$number[k])
  out$first <- fy$number[match(pair, id(fy$from, fy$to))]
  out <- out[which(out$number > 0 | out$first > 0 | pair %in% id(cv$from, cv$to)), ,
             drop = FALSE]
  out <- out[order(match(out$from, a$states), match(out$to, a$states)), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# The states followed in time in a Markov model, whose moves differ in the
# first year there (D165): those with a move out of them that has a
# first-year number.
.pex_wizard_followed <- function(a, up = .pex_wizard_up(a)) {
  a$states[a$states %in% up$from[!is.na(up$first)]]
}

# "arriving in Y" for each state, or "dying (Dead)" for death.
.pex_wizard_arriving <- function(x, dead) {
  if (!length(x)) return(character(0))
  ifelse(x == dead, paste0("dying (", x, ")"), paste("arriving in", x))
}

# The events of step 2 that happen in some state (step 4), in their order.
.pex_wizard_happening <- function(a) {
  a$events[a$events %in% a$event_rates$event[which(a$event_rates$rate > 0)]]
}

# Each strategy's yearly rate of each event in each living state where it
# happens: the number of step 4 times the strategy's rate ratio of step 5,
# for the people with none of the characteristics of step 3 (D166), for
# those with every characteristic that raises it ("highest"), or for the
# average person ("average": the characteristics are independent, so the
# average of the product of their ratios is the product of their averages).
.pex_wizard_event_rates <- function(a, people = c("reference", "highest", "average")) {
  people <- match.arg(people)
  ev <- a$event_rates[which(a$event_rates$rate > 0), , drop = FALSE]
  n <- length(a$strategies)
  out <- data.frame(event = rep(ev$event, each = n), state = rep(ev$state, each = n),
                    strategy = rep(a$strategies, times = nrow(ev)), rate = rep(ev$rate, each = n))
  ee <- a$event_effects
  rr <- ee$rr[match(.pex_wizard_pid(out$strategy, out$event),
                    .pex_wizard_pid(ee$strategy, ee$event))]
  out$rate <- out$rate * ifelse(is.na(rr), 1, rr)
  te <- a$trait_event_effects
  if (people != "reference" && nrow(te)) {
    share <- a$trait_shares[te$trait] / 100
    ratio <- if (people == "highest") pmax(1, te$rr) else 1 - share + share * te$rr
    out$rate <- out$rate * vapply(out$event, \(e) prod(ratio[te$event == e]), numeric(1),
                                  USE.NAMES = FALSE)
  }
  out
}

# The characteristics of step 3 that raise event e (a rate ratio above 1), in
# their order (D166).
.pex_wizard_raising <- function(a, e) {
  te <- a$trait_event_effects
  a$traits[a$traits %in% te$trait[te$event == e & te$rr > 1]]
}

# "people with the characteristic X", or "people with the characteristics X
# and Y" (D166).
.pex_wizard_people_with <- function(x) {
  paste0("people with the characteristic", if (length(x) > 1L) "s", " ", .pex_wizard_and(x))
}

# The answers with every table a data frame (with no rows when left out) and
# the costs and qualities of life named numbers.
.pex_wizard_tidy <- function(answers) {
  a <- answers
  table <- function(x, cols, numbers = cols[length(cols)]) {
    out <- lapply(cols, function(col) {
      v <- if (is.null(x)) NULL else x[[col]]
      if (col %in% numbers) suppressWarnings(as.numeric(v)) else as.character(v)
    })
    as.data.frame(stats::setNames(out, cols), stringsAsFactors = FALSE)
  }
  named <- function(x) {
    nm <- names(x)
    if (is.null(nm)) nm <- rep("", length(x))
    stats::setNames(suppressWarnings(as.numeric(x)), nm)
  }
  named_text <- function(x) {
    nm <- names(x)
    if (is.null(nm)) nm <- rep("", length(x))
    stats::setNames(as.character(x), nm)
  }
  a$strategies <- as.character(a$strategies)
  a$states <- as.character(a$states)
  a$moves <- table(a$moves, c("from", "to", "number"))
  a$first_year <- table(a$first_year, c("from", "to", "number"))
  a$effects <- table(a$effects, c("strategy", "from", "to", "hr"))
  a$strategy_costs <- table(a$strategy_costs, c("strategy", "state", "cost"))
  a$state_costs <- named(a$state_costs)
  a$start_costs <- named(a$start_costs)
  a$arrival_costs <- named(a$arrival_costs)
  a$utilities <- named(a$utilities)
  a$start_drops <- table(a$start_drops, c("strategy", "drop", "weeks"), c("drop", "weeks"))
  a$arrival_drops <- table(a$arrival_drops, c("state", "drop", "weeks"), c("drop", "weeks"))
  a$events <- as.character(a$events)
  a$event_rates <- table(a$event_rates, c("event", "state", "rate"))
  a$event_effects <- table(a$event_effects, c("strategy", "event", "rr"))
  a$event_costs <- named(a$event_costs)
  a$event_drops <- table(a$event_drops, c("event", "drop", "weeks"), c("drop", "weeks"))
  a$traits <- as.character(a$traits)
  a$trait_shares <- named(a$trait_shares)
  a$trait_gains <- named(a$trait_gains)
  a$trait_gain_events <- named_text(a$trait_gain_events)
  a$trait_effects <- table(a$trait_effects, c("trait", "from", "to", "hr"))
  a$trait_other <- named(a$trait_other)
  a$trait_event_effects <- table(a$trait_event_effects, c("trait", "event", "rr"))
  # Moves given by fitted curves (L42): each move's distribution and two
  # parameters, and the coefficients of its covariates ("age" or a
  # characteristic).
  # A curve's third and fourth parameters, its cure fraction (0: none) and
  # kind, and a spline's gammas and knots, written as numbers (L48).
  cv <- a$move_curves
  n_cv <- if (is.null(cv)) 0L else nrow(as.data.frame(cv))
  col <- function(name, default) {
    v <- if (is.null(cv)) NULL else cv[[name]]
    if (is.null(v)) rep(default, n_cv) else v
  }
  num <- \(v) suppressWarnings(as.numeric(v))
  cure <- num(col("cure", 0))
  cure[is.na(cure)] <- 0
  mixture <- as.logical(col("mixture", TRUE))
  mixture[is.na(mixture)] <- TRUE
  a$move_curves <- data.frame(
    from = as.character(col("from", NA)), to = as.character(col("to", NA)),
    dist = as.character(col("dist", NA)), a = num(col("a", NA)), b = num(col("b", NA)),
    c = num(col("c", NA)), d = num(col("d", NA)), cure = cure, mixture = mixture,
    gamma = as.character(col("gamma", "")), knots = as.character(col("knots", "")),
    stringsAsFactors = FALSE)
  a$curve_coefs <- table(a$curve_coefs, c("from", "to", "covariate", "coefficient"))
  # A place people wait for (L47, D398): its state ("" for none), name and
  # number of places.
  q <- a$queue
  a$queue <- list(state = as.character(q$state %||% "")[1L],
                  name = trimws(as.character(q$name %||% "")[1L]),
                  units = suppressWarnings(as.numeric(q$units %||% NA))[1L])
  if (is.na(a$queue$state)) a$queue$state <- ""
  if (is.na(a$queue$name)) a$queue$name <- ""
  a$effect_years <- named(a$effect_years)
  a$effect_fade <- named(a$effect_fade)
  a$cost_years <- named(a$cost_years)
  a$curve_years <- c(suppressWarnings(as.numeric(a$curve_years)), NA, NA)[1:2]
  if (!is.null(a$life_table)) {
    lt <- a$life_table
    a$life_table <- list(country = as.character(lt$country %||% "")[1L],
                         sex = as.character(lt$sex %||% "both")[1L],
                         share = suppressWarnings(as.numeric(lt$share %||% NA))[1L])
  }
  a$curves <- table(a$curves, c("state", "first", "second"), c("first", "second"))
  a$curve_effects <- table(a$curve_effects, c("strategy", "state", "hr"))
  a$nodes <- .pex_wizard_tree_nodes(a$branches)
  a$chances <- table(a$chances, c("strategy", "node", "number"))
  a$branch_costs <- named(a$branch_costs)
  a$leaf_qalys <- named(a$leaf_qalys)
  if (.pex_wizard_none(a$type)) a$type <- "markov"
  # Fitted curves are a simulation's alone.
  if (!identical(a$type, "des")) {
    a$move_curves <- a$move_curves[0L, , drop = FALSE]
    a$curve_coefs <- a$curve_coefs[0L, , drop = FALSE]
  }
  a$ranges <- if (is.null(a$ranges)) 0 else suppressWarnings(as.numeric(a$ranges))[1L]
  a
}

# The number of cycles of the time horizon, rounded as D64's dialogue rounds.
.pex_wizard_n_cycles <- function(a) {
  years <- if (identical(a$horizon, "lifetime")) .pex_wizard_max_age - a$age else a$horizon
  round(years / .pex_wizard_cycles[[a$cycle]]$length)
}

# The share of a strategy's effect in each of n cycles of h years, on average
# (D167, 11.31): 1 for the `years` in full, then falling evenly to 0 over the
# years `fade` (NULL, or 0 or below: none, the effect stops at once), and 0
# after. The Markov model's calculation of the share is the same formula.
.pex_wizard_effect_shares <- function(years, fade, h, n) {
  start <- (seq_len(n) - 1) * h
  share <- pmin(pmax((years - start) / h, 0), 1)
  if (length(fade) && fade > 0) {
    left <- \(t) pmin(pmax(years + fade - t, 0), fade)
    share <- share + ifelse(start + h > years,
                            (left(start)^2 - left(start + h)^2) / (2 * fade * h), 0)
  }
  share
}

# Checks -----------------------------------------------------------------------

# A problem with the names of the states, strategies or events, or NULL.
.pex_wizard_names <- function(x, what) {
  repeated <- x[duplicated(x)]
  if (length(repeated)) {
    return(paste0("Each ", what, " needs its own name: '", repeated[1L],
                  "' is used more than once."))
  }
  long <- x[nchar(x) > .pex_max_name_chars]
  if (length(long)) {
    return(paste0(if (startsWith(what, "e")) "An " else "A ", what, " name can have up to ",
                  .pex_max_name_chars, " characters: '", long[1L], "' has ", nchar(long[1L]),
                  "."))
  }
  NULL
}

# The first pair of `a` and `b` that is repeated, as "a to b", or NULL.
.pex_wizard_repeat <- function(...) {
  k <- anyDuplicated(paste(..., sep = "\r"))
  if (k == 0L) return(NULL)
  vapply(list(...), \(x) x[k], character(1))
}

# A problem with a drop in quality of life and the weeks it lasts, `when` saying
# when it happens ("on arriving in Sick"), or NULL.
.pex_wizard_drop_problem <- function(drop, weeks, when) {
  if (!(is.finite(drop) && drop >= 0 && drop <= 1)) {
    return(paste0("The drop in quality of life ", when, " must be a number from 0 to 1, such ",
                  "as 0.1 for a drop from 0.8 to 0.7."))
  }
  if (!(is.finite(weeks) && weeks >= 0 && weeks <= .pex_wizard_max_weeks)) {
    return(paste0("The drop in quality of life ", when, " can last from 0 to ",
                  .pex_wizard_max_weeks, " weeks: a change that lasts longer is better as a ",
                  "state of its own (step 2)."))
  }
  if (drop > 0 && weeks == 0) {
    return(paste0("Enter for how many weeks the drop in quality of life ", when, " lasts."))
  }
  if (weeks > 0 && drop == 0) {
    return(paste0("Enter the drop in quality of life ", when, ", or leave its weeks blank."))
  }
  NULL
}

# The checks of each step: a message that says what to change, or NULL. They
# take tidy answers and assume that the earlier steps passed theirs.
.pex_wizard_checks <- list(
  function(a) {
    if (!length(a$strategies)) return("Enter at least one strategy, one per line.")
    .pex_wizard_names(a$strategies, "strategy")
  },
  function(a) {
    if (length(a$states) < 2L) {
      return("Enter at least two health states, one per line; the last one is death.")
    }
    problem <- .pex_wizard_names(a$states, "health state")
    if (!is.null(problem)) return(problem)
    if (length(a$start) != 1L || !isTRUE(a$start %in% .pex_wizard_living(a))) {
      return("Choose where everyone starts: a living state, not the last one (death).")
    }
    .pex_wizard_names(a$events, "event")
  },
  function(a) {
    finite <- .pex_wizard_finite
    none <- .pex_wizard_none
    if (!(length(a$type) == 1L && isTRUE(a$type %in% c("markov", "psm", "des")))) {
      return(paste("Choose how the model follows the people: as one group, by survival curves,",
                   "or one person at a time."))
    }
    sim <- a$type == "des"
    # A partitioned survival model's curves all start at 1 (D195).
    first <- .pex_wizard_living(a)[1L]
    if (a$type == "psm" && !identical(a$start, first)) {
      return(paste0("In a partitioned survival model everyone starts in the first state, ", first,
                    ", as its survival curves start with everyone in it: choose it in step 2 ",
                    "or put the states in another order."))
    }
    if (!sim && length(a$traits)) {
      return(paste("Characteristics other than age need a simulation, which follows one person",
                   "at a time: a Markov model follows one group."))
    }
    if (!none(a$age) && !(finite(a$age) && a$age >= 0 && a$age < .pex_wizard_max_age)) {
      return("The age at the start must be a number from 0 to below 100, or blank.")
    }
    if (sim && !none(a$age_sd)) {
      if (none(a$age)) return("The spread of the ages at the start needs the age at the start.")
      if (!(finite(a$age_sd) && a$age_sd >= 0)) {
        return(paste("The standard deviation of the ages at the start must be a number of 0 or",
                     "more, or blank."))
      }
    }
    # The life table the model uses itself, for death from other causes or as
    # a partitioned survival model's lowest risk of death (D237).
    lt <- a$life_table
    if (!is.null(lt)) {
      if (none(a$age)) {
        return(paste("The life table is read from the age at the start: give the age at the",
                     "start."))
      }
      if (identical(lt$sex, "both") && !(finite(lt$share) && lt$share >= 0 && lt$share <= 1)) {
        return("The share of men of the life table must be a number from 0 to 1.")
      }
      if (is.null(.pex_wizard_life_table(lt, a$age))) {
        return("Choose the country of the life table.")
      }
    }
    if (!none(a$other_death)) {
      if (none(a$age)) {
        return("Death from other causes grows with age, so it needs the age at the start.")
      }
      # A simulation turns the number into a rate, which 100 of 100 would
      # make infinite.
      if (sim && !(finite(a$other_death) && a$other_death >= 0 && a$other_death < 100)) {
        return(paste("The number of 100 people who die of other causes within a year must be a",
                     "number from 0 to below 100: in a simulation, the risk stays the same",
                     "through the year, so some people always live to its end."))
      }
      if (!(finite(a$other_death) && a$other_death >= 0 && a$other_death <= 100)) {
        return(paste("The number of 100 people who die of other causes within a year must be a",
                     "number from 0 to 100."))
      }
      if (!none(a$other_doubling) && !(finite(a$other_doubling) && a$other_doubling > 0)) {
        return(paste("The years of age in which the risk of death from other causes doubles",
                     "must be a number above 0, or blank for", .pex_wizard_doubling, "years."))
      }
    }
    if (identical(a$horizon, "lifetime")) {
      if (none(a$age)) return("A lifetime, to age 100, needs the age at the start.")
    } else if (!(finite(a$horizon) && a$horizon > 0)) {
      return("The time horizon must be a number of years above 0.")
    } else if (sim && a$horizon > .pex_wizard_max_age) {
      return("The time horizon of a simulation can be at most 100 years.")
    }
    if (sim) {
      n <- a$patients
      if (!(finite(n) && n >= 1 && n <= .pex_des_max_patients && n == round(n))) {
        return(paste0("The number of people to simulate must be a whole number from 1 to ",
                      format(.pex_des_max_patients, big.mark = ",", scientific = FALSE), "."))
      }
      return(.pex_wizard_names(a$traits, "characteristic"))
    }
    if (!(length(a$cycle) == 1L && isTRUE(a$cycle %in% names(.pex_wizard_cycles)))) {
      return("Choose how often people can change state.")
    }
    n <- .pex_wizard_n_cycles(a)
    if (n < 1) return("The time horizon must be at least one cycle long.")
    if (n > .pex_max_cycles) {
      return(paste0("With these answers the model would have ", format(n, big.mark = ","),
                    " cycles; the most is ", format(.pex_max_cycles, big.mark = ","),
                    ". Choose longer cycles or a shorter time horizon."))
    }
    NULL
  },
  function(a) {
    if (a$type == "psm") {
      problem <- .pex_wizard_curve_problem(a)
      if (!is.null(problem)) return(problem)
    }
    mv <- a$moves
    living <- .pex_wizard_living(a)
    for (k in seq_len(nrow(mv))) {
      from <- mv$from[k]
      to <- mv$to[k]
      if (!(from %in% living && to %in% a$states && from != to)) {
        return(paste0("There is no move from ", from, " to ", to, ": moves go from a living ",
                      "state to another state."))
      }
      if (!(is.finite(mv$number[k]) && mv$number[k] >= 0 && mv$number[k] <= 100)) {
        return(paste0("The number of 100 people in ", from, " who are in ", to,
                      " a year later must be a number from 0 to 100."))
      }
    }
    twice <- .pex_wizard_repeat(mv$from, mv$to)
    if (!is.null(twice)) {
      return(paste0("The move from ", twice[1L], " to ", twice[2L], " is given more than once."))
    }
    total <- tapply(mv$number, factor(mv$from, levels = living), sum)
    over <- which(total > 100 * (1 + .pex_wizard_tol))
    if (length(over)) {
      return(paste0("Of 100 people in ", living[over[1L]], ", the moves add up to ",
                    .pex_wizard_num(total[[over[1L]]]), ", more than 100."))
    }
    # A simulation turns the moves out of a state into rates, which a total
    # of 100 of 100 would make infinite.
    full <- which(total >= 100 * (1 - .pex_wizard_tol))
    if (a$type == "des" && length(full)) {
      return(paste0("Of 100 people in ", living[full[1L]], ", the moves add up to ",
                    .pex_wizard_num(total[[full[1L]]]), ": a simulation needs fewer than 100, ",
                    "as people move at random times and some always stay a whole year."))
    }
    fy <- a$first_year
    for (k in seq_len(nrow(fy))) {
      from <- fy$from[k]
      to <- fy$to[k]
      if (!(from %in% living && to %in% a$states && from != to)) {
        return(paste0("There is no move from ", from, " to ", to, ": moves go from a living ",
                      "state to another state."))
      }
      if (!(is.finite(fy$number[k]) && fy$number[k] >= 0 && fy$number[k] <= 100)) {
        return(paste0("The number of 100 people who have just arrived in ", from, " who are in ",
                      to, " a year later must be a number from 0 to 100."))
      }
    }
    twice <- .pex_wizard_repeat(fy$from, fy$to)
    if (!is.null(twice)) {
      return(paste0("The first-year move from ", twice[1L], " to ", twice[2L], " is given more ",
                    "than once."))
    }
    # The first year in a state counts its first-year numbers, and the numbers
    # of the table of moves where blank (D165).
    up <- .pex_wizard_up(a)
    followed <- up$from %in% .pex_wizard_followed(a, up)
    first <- ifelse(is.na(up$first), up$number, up$first)[followed]
    total <- tapply(first, factor(up$from[followed], levels = living), sum)
    over <- which(total > 100 * (1 + .pex_wizard_tol))
    if (length(over)) {
      return(paste0("Of 100 people who have just arrived in ", living[over[1L]], ", the moves ",
                    "of their first year add up to ", .pex_wizard_num(total[[over[1L]]]),
                    ", more than 100."))
    }
    full <- which(total >= 100 * (1 - .pex_wizard_tol))
    if (a$type == "des" && length(full)) {
      return(paste0("Of 100 people who have just arrived in ", living[full[1L]], ", the moves ",
                    "of their first year add up to ", .pex_wizard_num(total[[full[1L]]]), ": a ",
                    "simulation needs fewer than 100, as people move at random times and some ",
                    "always stay a whole year."))
    }
    ev <- a$event_rates
    for (k in seq_len(nrow(ev))) {
      e <- ev$event[k]
      x <- ev$state[k]
      if (!(e %in% a$events)) return(paste0("There is no event '", e, "' in step 2."))
      if (!(x %in% living)) {
        return(paste0("Events happen to living people: there is no living state '", x, "' for ",
                      e, "."))
      }
      if (!(is.finite(ev$rate[k]) && ev$rate[k] >= 0)) {
        return(paste0("The number of times a year that ", e, " happens to a person in ", x,
                      " must be a number of 0 or more."))
      }
      if (a$type == "des" && ev$rate[k] > .pex_wizard_max_rate) {
        return(paste0("In a simulation, an event can happen at most ", .pex_wizard_max_rate,
                      " times a year (once a week), so that it runs in reasonable time: ", e,
                      " in ", x, " happens ", .pex_wizard_num(ev$rate[k]), " times."))
      }
    }
    twice <- .pex_wizard_repeat(ev$event, ev$state)
    if (!is.null(twice)) {
      return(paste0("The number of times a year that ", twice[1L], " happens in ", twice[2L],
                    " is given more than once."))
    }
    # Moves given by fitted curves (L42), in a simulation.
    fc <- a$move_curves
    fam <- .pex_wizard_curve_families
    positive <- \(x) is.finite(x) && x > 0
    for (k in seq_len(nrow(fc))) {
      from <- fc$from[k]
      to <- fc$to[k]
      move <- paste("the move from", from, "to", to)
      if (!(from %in% living && to %in% a$states && from != to)) {
        return(paste0("There is no move from ", from, " to ", to, ": moves go from a living ",
                      "state to another state."))
      }
      dist <- fc$dist[k]
      if (!(dist %in% names(fam))) {
        return(paste0("Choose the fitted curve of ", move, " from the list."))
      }
      f <- fam[[dist]]
      what <- paste0(" of the ", f$label, " curve of ", move)
      if (dist %in% .pex_curve_splines) {
        g <- .pex_wizard_numbers(fc$gamma[k])
        kn <- .pex_wizard_numbers(fc$knots[k])
        if (length(g) < 2L || length(g) != length(kn) || anyNA(g) || anyNA(kn)) {
          return(paste0("The gammas and the knots", what, " must be numbers, as many of ",
                        "each, two or more (the knots on log time, as the fit gives them)."))
        }
        if (any(diff(kn) <= 0)) return(paste0("The knots", what, " must increase."))
        if (g[2L] <= 0) {
          return(paste0("The second gamma (gamma1)", what, " must be above 0, for the curve to ",
                        "start at 1."))
        }
      } else {
        vals <- c(fc$a[k], fc$b[k], fc$c[k], fc$d[k])
        # mu, meanlog, Q and a Gompertz shape take any sign; the others are
        # above 0, an exponential rate 0 or more.
        signed <- f$pars %in% c("mu", "meanlog", "Q") | (dist == "gompertz" & f$pars == "shape")
        for (j in seq_along(f$pars)) {
          ok <- if (signed[j]) is.finite(vals[j]) else if (dist == "exponential") {
            is.finite(vals[j]) && vals[j] >= 0
          } else {
            positive(vals[j])
          }
          if (!ok) {
            return(paste0("The ", f$pars[j], what, " must be a number",
                          if (!signed[j]) if (dist == "exponential") " of 0 or more" else " above 0",
                          "."))
          }
        }
      }
      if (!(is.finite(fc$cure[k]) && fc$cure[k] >= 0 && fc$cure[k] < 1)) {
        return(paste0("The share of people cured", " for ", move, " must be a number from 0 to ",
                      "below 1 (0 or blank: none)."))
      }
      pair <- paste(from, to, sep = "\r")
      if (pair %in% paste(mv$from[mv$number > 0], mv$to[mv$number > 0], sep = "\r")) {
        return(paste0("The move from ", from, " to ", to, " has a yearly number and a fitted ",
                      "curve: give one of them."))
      }
      if (pair %in% paste(fy$from, fy$to, sep = "\r")) {
        return(paste0("The move from ", from, " to ", to, " follows a fitted curve, which holds ",
                      "from the time people arrive in ", from, ": give it no first-year number."))
      }
    }
    twice <- .pex_wizard_repeat(fc$from, fc$to)
    if (!is.null(twice)) {
      return(paste0("The fitted curve of the move from ", twice[1L], " to ", twice[2L], " is ",
                    "given more than once."))
    }
    cc <- a$curve_coefs
    for (k in seq_len(nrow(cc))) {
      from <- cc$from[k]
      to <- cc$to[k]
      cov <- cc$covariate[k]
      if (!(paste(from, to, sep = "\r") %in% paste(fc$from, fc$to, sep = "\r"))) {
        return(paste0("The move from ", from, " to ", to, " has no fitted curve, so it takes no ",
                      "coefficient of ", cov, "."))
      }
      if (cov == "age" && .pex_wizard_none(a$age)) {
        return(paste0("The coefficient of age of the curve of the move from ", from, " to ", to,
                      " needs the age at the start (step 3)."))
      }
      if (cov != "age" && !(cov %in% a$traits)) {
        return(paste0("There is no characteristic '", cov, "' in step 3."))
      }
      if (identical(fc$dist[fc$from == from & fc$to == to][1L], "polyweibull")) {
        return(paste0("The poly-Weibull curve of the move from ", from, " to ", to, " takes no ",
                      "covariates, as on the Fit page: give it no coefficient of ", cov, "."))
      }
      if (!is.finite(cc$coefficient[k])) {
        return(paste0("The coefficient of ", cov, " of the curve of the move from ", from,
                      " to ", to, " must be a number."))
      }
    }
    twice <- .pex_wizard_repeat(cc$from, cc$to, cc$covariate)
    if (!is.null(twice)) {
      return(paste0("The coefficient of ", twice[3L], " of the curve of the move from ",
                    twice[1L], " to ", twice[2L], " is given more than once."))
    }
    # A place people wait for (L47, D398), in a simulation.
    q <- a$queue
    if (a$type == "des" && nzchar(q$state %||% "")) {
      if (!(q$state %in% living) || identical(q$state, a$start) || !(q$state %in% up$to)) {
        return(paste0("People wait for a place in ", q$state, ": it must be a living state that ",
                      "a move of the table reaches, not where everyone starts."))
      }
      if (!nzchar(q$name)) return("Name the places people wait for, such as Beds.")
      if (!(is.finite(q$units) && q$units >= 1 && q$units == round(q$units))) {
        return(paste0("The number of ", q$name, " must be a whole number of 1 or more."))
      }
    }
    NULL
  },
  function(a) {
    ef <- a$effects
    first <- a$strategies[1L]
    living <- .pex_wizard_living(a)
    mv <- .pex_wizard_up(a)
    pair <- paste(mv$from, mv$to, sep = "\r")
    for (k in seq_len(nrow(ef))) {
      s <- ef$strategy[k]
      from <- ef$from[k]
      to <- ef$to[k]
      if (identical(s, first)) {
        return(paste0("Hazard ratios compare a strategy with ", first, ", the first strategy, ",
                      "so ", first, " cannot have one."))
      }
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(paste(from, to, sep = "\r") %in% pair)) {
        return(paste0("There is no move from ", from, " to ", to, " in step 4, so it cannot ",
                      "have a hazard ratio."))
      }
      if (!(is.finite(ef$hr[k]) && ef$hr[k] >= 0)) {
        return(paste0("The hazard ratio of ", s, " for moving from ", from, " to ", to,
                      " must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(ef$strategy, ef$from, ef$to)
    if (!is.null(twice)) {
      return(paste0("The hazard ratio of ", twice[1L], " for moving from ", twice[2L], " to ",
                    twice[3L], " is given more than once."))
    }
    # The hazard ratios of the survival curves of a partitioned survival model
    # (D195), whose effects stop at once.
    ch <- a$curve_effects
    cv <- .pex_wizard_curves(a)
    for (k in seq_len(nrow(ch))) {
      s <- ch$strategy[k]
      if (identical(s, first)) {
        return(paste0("Hazard ratios compare a strategy with ", first, ", the first strategy, ",
                      "so ", first, " cannot have one."))
      }
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      j <- match(ch$state[k], cv$state)
      if (a$type != "psm" || is.na(j)) {
        return(paste0("There is no survival curve of ", ch$state[k], " in step 4, so it cannot ",
                      "have a hazard ratio."))
      }
      if (!(is.finite(ch$hr[k]) && ch$hr[k] >= 0)) {
        return(paste0("The hazard ratio of ", s, " for ", cv$leave[j], " must be a number of 0 ",
                      "or more."))
      }
    }
    twice <- .pex_wizard_repeat(ch$strategy, ch$state)
    if (!is.null(twice)) {
      return(paste0("The hazard ratio of ", twice[1L], " for ", cv$leave[cv$state == twice[2L]],
                    " is given more than once."))
    }
    if (a$type == "psm" && length(a$effect_fade)) {
      return(paste("In a partitioned survival model a strategy's effect stops at once after its",
                   "years: leave the years of fading away blank."))
    }
    # The years from the start that each strategy's effect lasts in full
    # (D167), and those over which it then fades away (11.31), after which
    # the years in full may be 0.
    ye <- a$effect_years
    yf <- a$effect_fade
    for (k in seq_along(yf)) {
      s <- names(yf)[k]
      if (identical(s, first)) {
        return(paste0("A strategy's effect is its hazard ratios and rate ratios against ", first,
                      ", so ", first, " has no effect to fade away."))
      }
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(is.finite(yf[[k]]) && yf[[k]] > 0)) {
        return(paste0("The years over which the effect of ", s, " fades away must be a number ",
                      "above 0: leave the box blank for an effect that stops at once."))
      }
    }
    twice <- .pex_wizard_repeat(names(yf))
    if (!is.null(twice)) {
      return(paste0("The years over which the effect of ", twice, " fades away are given more ",
                    "than once."))
    }
    for (k in seq_along(ye)) {
      s <- names(ye)[k]
      if (identical(s, first)) {
        return(paste0("A strategy's effect is its hazard ratios and rate ratios against ", first,
                      ", so ", first, " has no years of effect."))
      }
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (s %in% names(yf)) {
        if (!(is.finite(ye[[k]]) && ye[[k]] >= 0)) {
          return(paste0("The years that the effect of ", s, " lasts in full must be a number of ",
                        "0 or more (0 for an effect that fades from the start)."))
        }
      } else if (!(is.finite(ye[[k]]) && ye[[k]] > 0)) {
        return(paste0("The years that the effect of ", s, " lasts must be a number above 0: ",
                      "leave the box blank for the whole time."))
      }
    }
    twice <- .pex_wizard_repeat(names(ye))
    if (!is.null(twice)) {
      return(paste0("The years that the effect of ", twice, " lasts are given more than once."))
    }
    alone <- setdiff(names(yf), names(ye))
    if (length(alone)) {
      return(paste0("The effect of ", alone[1L], " fades away after the years that it lasts in ",
                    "full: give those years too (0 for an effect that fades from the start), ",
                    "or leave both boxes blank for an effect that lasts the whole time."))
    }
    # A simulation multiplies rates, which no hazard ratio makes too large. A
    # Markov model checks the moves after the first year in a state, and then
    # those of the first year (D165), which only the followed states change:
    # with the hazard ratios in full, and then as they are in each cycle in
    # which an effect ends or fades away (D167, 11.31), weighted by the share
    # of the effect in the cycle, as the moves are converted one by one and
    # their sum can peak there.
    in_first_year <- ifelse(is.na(mv$first), mv$number, mv$first)
    for (s in if (nrow(ef) && a$type != "des") a$strategies[-1L]) {
      mine <- ef$strategy == s
      hr <- rep(1, nrow(mv))
      hr[match(paste(ef$from[mine], ef$to[mine], sep = "\r"), pair)] <- ef$hr[mine]
      shares <- 1
      fades <- s %in% names(yf)
      if (s %in% names(ye)) {
        share <- .pex_wizard_effect_shares(ye[[s]], if (fades) yf[[s]],
                                           .pex_wizard_cycles[[a$cycle]]$length,
                                           .pex_wizard_n_cycles(a))
        shares <- c(1, unique(share[share > 0 & share < 1]))
      }
      for (f in shares) {
        for (first_year in c(FALSE, TRUE)) {
          n <- if (first_year) in_first_year else mv$number
          total <- tapply(apply_hr(n / 100, if (f == 1) hr else 1 + (hr - 1) * f),
                          factor(mv$from, levels = living), sum)
          over <- which(total > 1 + .pex_wizard_tol)
          if (length(over)) {
            return(paste0("With ", s, ", the moves out of ", living[over[1L]],
                          if (first_year) " in the first year there", " add up to ",
                          .pex_wizard_num(signif(100 * total[[over[1L]]], 4)), " of 100",
                          if (f < 1) {
                            if (fades) " in a cycle in which its effect fades away" else
                              " in the cycle in which its effect ends"
                          }, ", more than ",
                          "100: lower its hazard ratios or the numbers of step 4."))
          }
        }
      }
    }
    ee <- a$event_effects
    happening <- .pex_wizard_happening(a)
    for (k in seq_len(nrow(ee))) {
      s <- ee$strategy[k]
      e <- ee$event[k]
      if (identical(s, first)) {
        return(paste0("Rate ratios compare a strategy with ", first, ", the first strategy, ",
                      "so ", first, " cannot have one."))
      }
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(e %in% happening)) {
        return(paste0(e, " happens in no state in step 4, so it cannot have a rate ratio."))
      }
      if (!(is.finite(ee$rr[k]) && ee$rr[k] >= 0)) {
        return(paste0("The rate ratio of ", s, " for ", e, " must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(ee$strategy, ee$event)
    if (!is.null(twice)) {
      return(paste0("The rate ratio of ", twice[1L], " for ", twice[2L], " is given more than ",
                    "once."))
    }
    # The characteristics of step 3 (D166): how many of 100 people have each,
    # and its hazard ratios and rate ratios.
    traits <- a$traits
    unknown <- \(t) paste0("There is no characteristic '", t, "'.")
    ts <- a$trait_shares
    for (k in seq_along(ts)) {
      t <- names(ts)[k]
      if (!(t %in% traits)) return(unknown(t))
      if (!(is.finite(ts[[k]]) && ts[[k]] >= 0 && ts[[k]] <= 100)) {
        return(paste0("The number of 100 people who have the characteristic ", t, " at the ",
                      "start must be a number from 0 to 100."))
      }
    }
    twice <- .pex_wizard_repeat(names(ts))
    if (!is.null(twice)) {
      return(paste0("The number of 100 people who have the characteristic ", twice, " is given ",
                    "more than once."))
    }
    missing <- setdiff(traits, names(ts))
    if (length(missing)) {
      return(paste0("Enter how many of 100 people have the characteristic ", missing[1L],
                    " at the start."))
    }
    # The characteristics that people gain during a simulation (L47, D390):
    # of 100 people without one, how many gain it in a year, and the event of
    # step 2 at which they gain it.
    tg <- a$trait_gains
    for (k in seq_along(tg)) {
      t <- names(tg)[k]
      if (!(t %in% traits)) return(unknown(t))
      if (!(is.finite(tg[[k]]) && tg[[k]] >= 0 && tg[[k]] < 100)) {
        return(paste0("The number of 100 people without the characteristic ", t, " who gain ",
                      "it in a year must be a number from 0 to below 100."))
      }
    }
    twice <- .pex_wizard_repeat(names(tg))
    if (!is.null(twice)) {
      return(paste0("The number of 100 people who gain the characteristic ", twice, " in a ",
                    "year is given more than once."))
    }
    tge <- a$trait_gain_events
    for (k in seq_along(tge)) {
      t <- names(tge)[k]
      if (!(t %in% traits)) return(unknown(t))
      if (nzchar(tge[[k]]) && !(tge[[k]] %in% happening)) {
        return(paste0(tge[[k]], " happens in no state in step 4, so people cannot gain the ",
                      "characteristic ", t, " at it."))
      }
    }
    twice <- .pex_wizard_repeat(names(tge))
    if (!is.null(twice)) {
      return(paste0("The event at which people gain the characteristic ", twice, " is given ",
                    "more than once."))
    }
    te <- a$trait_effects
    for (k in seq_len(nrow(te))) {
      t <- te$trait[k]
      from <- te$from[k]
      to <- te$to[k]
      if (!(t %in% traits)) return(unknown(t))
      if (!(paste(from, to, sep = "\r") %in% pair)) {
        return(paste0("There is no move from ", from, " to ", to, " in step 4, so the ",
                      "characteristic ", t, " cannot change it."))
      }
      if (!(is.finite(te$hr[k]) && te$hr[k] >= 0)) {
        return(paste0("The hazard ratio of the characteristic ", t, " for moving from ", from,
                      " to ", to, " must be a number of 0 or more."))
      }
      # A fitted curve's coefficients give the characteristics' effects (L42).
      if (paste(from, to, sep = "\r") %in% paste(a$move_curves$from, a$move_curves$to,
                                                 sep = "\r")) {
        return(paste0("The move from ", from, " to ", to, " follows a fitted curve, whose ",
                      "coefficients give the effects of the characteristics (step 4): give no ",
                      "hazard ratio of ", t, " for it."))
      }
    }
    twice <- .pex_wizard_repeat(te$trait, te$from, te$to)
    if (!is.null(twice)) {
      return(paste0("The hazard ratio of the characteristic ", twice[1L], " for moving from ",
                    twice[2L], " to ", twice[3L], " is given more than once."))
    }
    to <- a$trait_other
    for (k in seq_along(to)) {
      t <- names(to)[k]
      if (!(t %in% traits)) return(unknown(t))
      if (.pex_wizard_none(a$other_death)) {
        return(paste0("There is no death from other causes (step 3), so the characteristic ", t,
                      " cannot change it."))
      }
      if (!(is.finite(to[[k]]) && to[[k]] >= 0)) {
        return(paste0("The hazard ratio of the characteristic ", t, " for death from other ",
                      "causes must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(to))
    if (!is.null(twice)) {
      return(paste0("The hazard ratio of the characteristic ", twice, " for death from other ",
                    "causes is given more than once."))
    }
    tee <- a$trait_event_effects
    for (k in seq_len(nrow(tee))) {
      t <- tee$trait[k]
      e <- tee$event[k]
      if (!(t %in% traits)) return(unknown(t))
      if (!(e %in% happening)) {
        return(paste0(e, " happens in no state in step 4, so the characteristic ", t, " cannot ",
                      "change it."))
      }
      if (!(is.finite(tee$rr[k]) && tee$rr[k] >= 0)) {
        return(paste0("The rate ratio of the characteristic ", t, " for ", e, " must be a ",
                      "number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(tee$trait, tee$event)
    if (!is.null(twice)) {
      return(paste0("The rate ratio of the characteristic ", twice[1L], " for ", twice[2L],
                    " is given more than once."))
    }
    # The rates of the people with every characteristic that raises them.
    if (a$type == "des") {
      r <- .pex_wizard_event_rates(a, "highest")
      k <- which(r$rate > .pex_wizard_max_rate)[1L]
      if (!is.na(k)) {
        raising <- .pex_wizard_raising(a, r$event[k])
        return(paste0("With ", r$strategy[k], ", ", r$event[k], " would happen ",
                      .pex_wizard_num(signif(r$rate[k], 4)), " times a year in ", r$state[k],
                      if (length(raising)) paste(" for", .pex_wizard_people_with(raising)),
                      ": a simulation takes at most ", .pex_wizard_max_rate, " times a year ",
                      "(once a week), so that it runs in reasonable time. Lower the rate ratio",
                      if (length(raising)) "s", " or the number of step 4."))
      }
    }
    NULL
  },
  function(a) {
    living <- .pex_wizard_living(a)
    sc <- a$state_costs
    for (k in seq_along(sc)) {
      state <- names(sc)[k]
      if (!(state %in% living)) {
        return(paste0("There is no living state '", state, "' for a cost of care."))
      }
      if (!(is.finite(sc[[k]]) && sc[[k]] >= 0)) {
        return(paste0("The yearly cost of care in ", state, " must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(sc))
    if (!is.null(twice)) return(paste0("The cost of care in ", twice, " is given more than once."))
    gc <- a$strategy_costs
    for (k in seq_len(nrow(gc))) {
      s <- gc$strategy[k]
      state <- gc$state[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(state %in% living)) {
        return(paste0(s, " has a cost in ", state, ", but costs are for living states."))
      }
      if (!(is.finite(gc$cost[k]) && gc$cost[k] >= 0)) {
        return(paste0("The yearly cost of ", s, " in ", state, " must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(gc$strategy, gc$state)
    if (!is.null(twice)) {
      return(paste0("The cost of ", twice[1L], " in ", twice[2L], " is given more than once."))
    }
    # The years from the start that each strategy's yearly costs last (D167).
    yc <- a$cost_years
    for (k in seq_along(yc)) {
      s <- names(yc)[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(is.finite(yc[[k]]) && yc[[k]] > 0)) {
        return(paste0("The years that the yearly costs of ", s, " last must be a number above ",
                      "0: leave the box blank for the whole time."))
      }
    }
    twice <- .pex_wizard_repeat(names(yc))
    if (!is.null(twice)) {
      return(paste0("The years that the yearly costs of ", twice, " last are given more than ",
                    "once."))
    }
    c0 <- a$start_costs
    for (k in seq_along(c0)) {
      s <- names(c0)[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      if (!(is.finite(c0[[k]]) && c0[[k]] >= 0)) {
        return(paste0("The one-off cost of ", s, " at the start must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(c0))
    if (!is.null(twice)) {
      return(paste0("The one-off cost of ", twice, " at the start is given more than once."))
    }
    dead <- a$states[length(a$states)]
    reached <- .pex_wizard_reached(a)
    ca <- a$arrival_costs
    for (k in seq_along(ca)) {
      y <- names(ca)[k]
      if (!(y %in% reached)) {
        return(paste0("Nobody arrives in ", y, ": no move of step 4 goes there, so it cannot ",
                      "have a one-off cost."))
      }
      if (!(is.finite(ca[[k]]) && ca[[k]] >= 0)) {
        return(paste0("The one-off cost of ", .pex_wizard_arriving(y, dead), " must be a number ",
                      "of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(ca))
    if (!is.null(twice)) {
      return(paste0("The one-off cost of ", .pex_wizard_arriving(twice, dead), " is given more ",
                    "than once."))
    }
    happening <- .pex_wizard_happening(a)
    ce <- a$event_costs
    for (k in seq_along(ce)) {
      e <- names(ce)[k]
      if (!(e %in% happening)) {
        return(paste0(e, " happens in no state in step 4, so it cannot have a cost."))
      }
      if (!(is.finite(ce[[k]]) && ce[[k]] >= 0)) {
        return(paste0("The cost of each ", e, " must be a number of 0 or more."))
      }
    }
    twice <- .pex_wizard_repeat(names(ce))
    if (!is.null(twice)) return(paste0("The cost of each ", twice, " is given more than once."))
    if (!(is.character(a$currency) && length(a$currency) == 1L && !is.na(a$currency) &&
          nzchar(trimws(a$currency)))) {
      return("Enter the currency, for example GBP, EUR or USD.")
    }
    if (!(.pex_wizard_finite(a$discount) && a$discount >= 0 && a$discount < 100)) {
      return("The discount rate must be a number from 0 to below 100 (% a year).")
    }
    NULL
  },
  function(a) {
    living <- .pex_wizard_living(a)
    u <- a$utilities
    for (k in seq_along(u)) {
      state <- names(u)[k]
      if (!(state %in% living)) {
        return(paste0("There is no living state '", state, "' for a quality of life."))
      }
      if (!(is.finite(u[[k]]) && u[[k]] <= 1)) {
        return(paste0("The quality of life in ", state, " must be a number of 1 (full ",
                      "health) or less."))
      }
    }
    twice <- .pex_wizard_repeat(names(u))
    if (!is.null(twice)) {
      return(paste0("The quality of life in ", twice, " is given more than once."))
    }
    missing <- setdiff(living, names(u))
    if (length(missing)) {
      return(paste0("Enter the quality of life in ", missing[1L], ", from 0 (as bad as dead) ",
                    "to 1 (full health)."))
    }
    d0 <- a$start_drops
    for (k in seq_len(nrow(d0))) {
      s <- d0$strategy[k]
      if (!(s %in% a$strategies)) return(paste0("There is no strategy '", s, "'."))
      problem <- .pex_wizard_drop_problem(d0$drop[k], d0$weeks[k],
                                          paste("with", s, "at the start"))
      if (!is.null(problem)) return(problem)
    }
    twice <- .pex_wizard_repeat(d0$strategy)
    if (!is.null(twice)) {
      return(paste0("The drop in quality of life with ", twice, " at the start is given more ",
                    "than once."))
    }
    reached <- .pex_wizard_reached(a)
    da <- a$arrival_drops
    for (k in seq_len(nrow(da))) {
      y <- da$state[k]
      if (!(y %in% living)) {
        return(paste0("There is no living state '", y, "' for a drop in quality of life."))
      }
      if (!(y %in% reached)) {
        return(paste0("Nobody arrives in ", y, ": no move of step 4 goes there, so it cannot ",
                      "have a drop in quality of life."))
      }
      problem <- .pex_wizard_drop_problem(da$drop[k], da$weeks[k], paste("on arriving in", y))
      if (!is.null(problem)) return(problem)
    }
    twice <- .pex_wizard_repeat(da$state)
    if (!is.null(twice)) {
      return(paste0("The drop in quality of life on arriving in ", twice, " is given more ",
                    "than once."))
    }
    happening <- .pex_wizard_happening(a)
    de <- a$event_drops
    for (k in seq_len(nrow(de))) {
      e <- de$event[k]
      if (!(e %in% happening)) {
        return(paste0(e, " happens in no state in step 4, so it cannot have a drop in quality ",
                      "of life."))
      }
      problem <- .pex_wizard_drop_problem(de$drop[k], de$weeks[k], paste("at each", e))
      if (!is.null(problem)) return(problem)
    }
    twice <- .pex_wizard_repeat(de$event)
    if (!is.null(twice)) {
      return(paste0("The drop in quality of life at each ", twice, " is given more than once."))
    }
    # A drop counts in full when it starts, so the drops of one event, at its
    # highest rate in any state and strategy, and for the people with every
    # characteristic that raises it (D166), must fit in a year.
    r <- .pex_wizard_event_rates(a, "highest")
    for (k in seq_len(nrow(de))) {
      mine <- which(r$event == de$event[k])
      top <- mine[which.max(r$rate[mine])]
      if (r$rate[top] * de$weeks[k] * 7 / 365.25 > 1 + .pex_wizard_tol) {
        raising <- .pex_wizard_raising(a, de$event[k])
        return(paste0("With ", de$event[k], " up to ", .pex_wizard_num(signif(r$rate[top], 4)),
                      " times a year (in ", r$state[top],
                      if (length(raising)) paste0(", for ", .pex_wizard_people_with(raising)),
                      "), drops of ",
                      .pex_wizard_num(de$weeks[k]), " weeks would overlap: together they would ",
                      "last more than a year in each year. Shorten the drop, or check the ",
                      "numbers of steps 4 and 5."))
      }
    }
    if (!(.pex_wizard_finite(a$wtp) && a$wtp >= 0)) {
      return("The threshold must be a number of 0 or more.")
    }
    if (!(.pex_wizard_finite(a$ranges) && a$ranges >= 0 && a$ranges < 1)) {
      return("How much higher or lower each number could be must be from 0% to below 100%.")
    }
    NULL
  })

# The problem with the answers of one step, as "Step k. ...", or NULL.
.pex_wizard_check <- function(answers, step) {
  a <- .pex_wizard_tidy(answers)
  checks <- if (identical(a$type, "decision_tree")) .pex_wizard_tree_checks else .pex_wizard_checks
  problem <- checks[[step]](a)
  if (is.null(problem)) NULL else paste0("Step ", step, ". ", problem)
}
