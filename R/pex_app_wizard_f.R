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
  rates <- -log1p(-pmin(tb$q, 1 - 1e-12))
  paste0("qpiecewise(runif(1), ", min(tb$age), ":", max(tb$age), ", c(",
         paste(sprintf("%.6g", rates), collapse = ", "), "), from = age",
         if (!is.null(hr)) paste0(", hr = ", hr), ")")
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

# The moves that happen: those with a number above 0 in the table of moves of
# step 4 or in that of the first year in a state (D165), in the order of the
# states, with `number` (0 where its box in the table of moves is blank) and
# `first`, its first-year number (NA where blank).
.pex_wizard_up <- function(a) {
  id <- .pex_wizard_pid
  mv <- a$moves
  fy <- a$first_year
  out <- unique(rbind(mv[c("from", "to")], fy[c("from", "to")]))
  pair <- id(out$from, out$to)
  k <- match(pair, id(mv$from, mv$to))
  out$number <- ifelse(is.na(k), 0, mv$number[k])
  out$first <- fy$number[match(pair, id(fy$from, fy$to))]
  out <- out[which(out$number > 0 | out$first > 0), , drop = FALSE]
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
  a$trait_effects <- table(a$trait_effects, c("trait", "from", "to", "hr"))
  a$trait_other <- named(a$trait_other)
  a$trait_event_effects <- table(a$trait_event_effects, c("trait", "event", "rr"))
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
  a$ranges <- if (is.null(a$ranges)) 0 else suppressWarnings(as.numeric(a$ranges))[1L]
  a
}

# The number of cycles of the time horizon, rounded as D64's dialog rounds.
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

# The model ----------------------------------------------------------------------

# The model of a list of answers (see dev/archive/progress-2026.md 10.37 and 11.20 for
# its elements), or an error that starts with the step to change: a Markov
# model or, with `type = "des"`, a patient-level simulation. The numbers of
# the moves, effects, costs and qualities of life, and those of death from
# other causes with the age at the start, are fixed parameters whose
# descriptions hold their questions and answers; the model's description
# names the age at the start. With `type = "decision_tree"`, a decision tree
# (D202).
.pex_wizard_model <- function(answers) {
  a <- .pex_wizard_tidy(answers)
  tree <- identical(a$type, "decision_tree")
  checks <- if (tree) .pex_wizard_tree_checks else .pex_wizard_checks
  for (step in seq_along(checks)) {
    problem <- checks[[step]](a)
    if (!is.null(problem)) stop("Step ", step, ". ", problem, call. = FALSE)
  }
  if (tree) return(.pex_wizard_tree(a))
  p <- .pex_wizard_parts(a)
  if (a$type == "des") .pex_wizard_simulation(a, p) else .pex_wizard_markov(a, p)
}

# What both kinds of model take from checked answers: the names, the moves
# that happen (`mv`, from .pex_wizard_up()) and the states followed in time
# (D165), each strategy's hazard ratios other than 1 on the moves, the costs,
# the parameters (`pars`, with an id for each that `name` maps to the
# parameter's name: "p" for a number of the table of moves above 0, "pf"
# for a first-year number above 0), the expressions of the one-off
# values above 0 (D163): `start_cost` and `start_qaly` named by strategy,
# `arrival_cost` and `arrival_qaly` by state, and those of the events that
# happen again and again (D164): their rates above 0 (`ev`), their rate
# ratios other than 1 (`ee`), `event_rate(s, e, x)`, and `event_cost` and
# `event_loss` (positive), named by event; and the characteristics of step
# 3 (D166) with their keys (`tkey`) and their ratios other than 1: hazard
# ratios of the moves (`te`) and of death from other causes (`tother`), and
# rate ratios of the events (`tee`); the strategies' hazard ratios other than
# 1 (`ef`) and keys (`skey`); and the names of the parameters of the years
# that strategies' effects and yearly costs last (D167), named by strategy
# (`effect_years`, `cost_years`), and of the years over which effects then
# fade away (`effect_fade`, 11.31), with a phrase that says so (`lasting`,
# NULL without them).
.pex_wizard_parts <- function(a) {
  states <- a$states
  living <- .pex_wizard_living(a)
  dead <- states[length(states)]
  strategies <- a$strategies
  first <- strategies[1L]
  sim <- a$type == "des"
  has_age <- !.pex_wizard_none(a$age)
  other <- !.pex_wizard_none(a$other_death)
  # Death from other causes by Gompertz's law through two numbers, or by the
  # life table itself (D237), which in a partitioned survival model is the
  # lowest risk of death instead.
  life_table <- .pex_wizard_life_table(a$life_table, a$age)
  gompertz <- other && is.null(life_table)
  spread <- sim && has_age && !.pex_wizard_none(a$age_sd) && a$age_sd > 0
  lifetime <- identical(a$horizon, "lifetime")
  # The age at the start is a parameter where a formula uses it: in death
  # from other causes, in a simulation, whose people each have an age, and in
  # the age of the life table.
  aged <- other || (sim && has_age) || !is.null(life_table)
  horizon <- sim && !lifetime
  currency <- trimws(a$currency)
  num <- .pex_wizard_num
  key <- stats::setNames(.pex_wizard_key(states, "state"), states)
  skey <- stats::setNames(.pex_wizard_key(strategies, "strategy"), strategies)
  id <- .pex_wizard_pid

  mv <- .pex_wizard_up(a)
  followed <- .pex_wizard_followed(a, mv)
  later <- mv[mv$number > 0, , drop = FALSE]
  first_year <- mv[which(mv$first > 0), , drop = FALSE]
  # The survival curves of a partitioned survival model (D195), each with its
  # key ("os" for overall survival), those with a number at the second time
  # (`cv2`), and each strategy's hazard ratios other than 1 (`ch`).
  psm <- a$type == "psm"
  cv <- .pex_wizard_curves(a)
  if (!psm) cv <- cv[0L, , drop = FALSE]
  cv$key <- if (psm) c(unname(key[cv$state[-nrow(cv)]]), "os") else character(0)
  ckey <- stats::setNames(cv$key, cv$state)
  cv2 <- cv[!is.na(cv$second), , drop = FALSE]
  after <- function(t) if (psm && !is.na(t)) paste0("after ", num(t), " year", if (t != 1) "s")
  ch <- a$curve_effects[a$curve_effects$hr != 1, , drop = FALSE]
  ch <- ch[order(match(ch$state, states), match(ch$strategy, strategies)), , drop = FALSE]
  ef <- a$effects
  ef <- ef[ef$hr != 1, , drop = FALSE]
  ef <- ef[order(match(id(ef$from, ef$to), id(mv$from, mv$to)),
                 match(ef$strategy, strategies)), , drop = FALSE]
  care <- stats::setNames(rep(0, length(living)), living)
  care[names(a$state_costs)] <- a$state_costs
  gc <- a$strategy_costs[a$strategy_costs$cost > 0, , drop = FALSE]
  gc <- gc[order(match(gc$strategy, strategies), match(gc$state, states)), , drop = FALSE]
  c0 <- a$start_costs[a$start_costs > 0]
  c0 <- c0[order(match(names(c0), strategies))]
  ca <- a$arrival_costs[a$arrival_costs > 0]
  ca <- ca[order(match(names(ca), states))]
  d0 <- a$start_drops[a$start_drops$drop > 0, , drop = FALSE]
  d0 <- d0[order(match(d0$strategy, strategies)), , drop = FALSE]
  da <- a$arrival_drops[a$arrival_drops$drop > 0, , drop = FALSE]
  da <- da[order(match(da$state, states)), , drop = FALSE]
  events <- a$events
  ekey <- stats::setNames(.pex_wizard_key(events, "event"), events)
  ev <- a$event_rates[a$event_rates$rate > 0, , drop = FALSE]
  ev <- ev[order(match(ev$event, events), match(ev$state, states)), , drop = FALSE]
  ee <- a$event_effects[a$event_effects$rr != 1, , drop = FALSE]
  ee <- ee[order(match(ee$event, events), match(ee$strategy, strategies)), , drop = FALSE]
  ce <- a$event_costs[a$event_costs > 0]
  ce <- ce[order(match(names(ce), events))]
  de <- a$event_drops[a$event_drops$drop > 0, , drop = FALSE]
  de <- de[order(match(de$event, events)), , drop = FALSE]
  traits <- a$traits
  tkey <- stats::setNames(.pex_wizard_key(traits, "characteristic"), traits)
  te <- a$trait_effects[a$trait_effects$hr != 1, , drop = FALSE]
  te <- te[order(match(id(te$from, te$to), id(mv$from, mv$to)), match(te$trait, traits)), ,
           drop = FALSE]
  tother <- a$trait_other[a$trait_other != 1]
  tother <- tother[order(match(names(tother), traits))]
  tee <- a$trait_event_effects[a$trait_event_effects$rr != 1, , drop = FALSE]
  tee <- tee[order(match(tee$event, events), match(tee$trait, traits)), , drop = FALSE]
  # The years that strategies' effects and yearly costs last (D167), where
  # they change something: a strategy's effect is its hazard ratios and rate
  # ratios other than 1, and its yearly costs are those above 0.
  ye <- a$effect_years[names(a$effect_years) %in% c(ef$strategy, ee$strategy, ch$strategy)]
  ye <- ye[order(match(names(ye), strategies))]
  yc <- a$cost_years[names(a$cost_years) %in% gc$strategy]
  yc <- yc[order(match(names(yc), strategies))]
  # The years over which some of those effects then fade away (11.31): a
  # parameter after the strategy's years of effect.
  yf <- a$effect_fade[intersect(names(ye), names(a$effect_fade))]
  y_s <- rep(names(ye), 1L + (names(ye) %in% names(yf)))
  y_fade <- duplicated(y_s)
  y_value <- unname(ifelse(y_fade, yf[y_s], ye[y_s]))

  where <- function(to) {
    ifelse(to == dead, paste0("have died", if (other) " of the disease", " (", to, ")"),
           paste0("are in ", to))
  }
  pars <- data.frame(
    id = c(if (aged) "age", if (spread) "age_sd", if (gompertz) c("other", "doubling"),
           if (horizon) "horizon", if (psm) "t1", if (nrow(cv2)) "t2", id("s1", cv$state),
           id("s2", cv2$state), id("p", later$from, later$to),
           id("pf", first_year$from, first_year$to), id("rate", ev$event, ev$state),
           id("hr", ef$strategy, ef$from, ef$to), id("chr", ch$strategy, ch$state),
           id("rr", ee$strategy, ee$event),
           ifelse(y_fade, id("yf", y_s), id("ye", y_s)), id("ts", traits),
           id("th", te$trait, te$from, te$to),
           id("to", names(tother)), id("tr", tee$trait, tee$event), id("c", living),
           id("sc", gc$strategy, gc$state), id("yc", names(yc)), id("c0", names(c0)),
           id("ca", names(ca)), id("ce", names(ce)), id("u", living),
           c(rbind(id("ud0", d0$strategy), id("uw0", d0$strategy))),
           c(rbind(id("uda", da$state), id("uwa", da$state))),
           c(rbind(id("ude", de$event), id("uwe", de$event)))),
    name = c(if (aged) "age_start", if (spread) "age_sd",
             if (gompertz) c("p_other_death", "other_death_doubling"), if (horizon) "horizon",
             if (psm) "years_1", if (nrow(cv2)) "years_2",
             paste0("s1_", cv$key, recycle0 = TRUE), paste0("s2_", cv2$key, recycle0 = TRUE),
             paste("p", key[later$from], key[later$to], sep = "_", recycle0 = TRUE),
             paste("p_first", key[first_year$from], key[first_year$to], sep = "_",
                   recycle0 = TRUE),
             paste("rate", ekey[ev$event], key[ev$state], sep = "_", recycle0 = TRUE),
             paste("hr", skey[ef$strategy], key[ef$from], key[ef$to], sep = "_", recycle0 = TRUE),
             paste("hr", skey[ch$strategy], ckey[ch$state], sep = "_", recycle0 = TRUE),
             paste("rr", skey[ee$strategy], ekey[ee$event], sep = "_", recycle0 = TRUE),
             ifelse(y_fade, paste("years_fade", skey[y_s], sep = "_", recycle0 = TRUE),
                    paste("years_effect", skey[y_s], sep = "_", recycle0 = TRUE)),
             paste("share", tkey, sep = "_", recycle0 = TRUE),
             paste("hr", tkey[te$trait], key[te$from], key[te$to], sep = "_", recycle0 = TRUE),
             paste("hr", tkey[names(tother)], "other_death", sep = "_", recycle0 = TRUE),
             paste("rr", tkey[tee$trait], ekey[tee$event], sep = "_", recycle0 = TRUE),
             paste0("c_", key[living]),
             paste("c", skey[gc$strategy], key[gc$state], sep = "_", recycle0 = TRUE),
             paste("years_cost", skey[names(yc)], sep = "_", recycle0 = TRUE),
             paste("c_start", skey[names(c0)], sep = "_", recycle0 = TRUE),
             paste("c_arrive", key[names(ca)], sep = "_", recycle0 = TRUE),
             paste("c_event", ekey[names(ce)], sep = "_", recycle0 = TRUE),
             paste0("u_", key[living]),
             c(rbind(paste("u_drop_start", skey[d0$strategy], sep = "_", recycle0 = TRUE),
                     paste("drop_weeks_start", skey[d0$strategy], sep = "_", recycle0 = TRUE))),
             c(rbind(paste("u_drop", key[da$state], sep = "_", recycle0 = TRUE),
                     paste("drop_weeks", key[da$state], sep = "_", recycle0 = TRUE))),
             c(rbind(paste("u_drop_event", ekey[de$event], sep = "_", recycle0 = TRUE),
                     paste("drop_weeks_event", ekey[de$event], sep = "_", recycle0 = TRUE)))),
    description = c(
      if (aged) {
        paste0(if (spread) "Average age" else "Age", " at the start, in years (step 3): ",
               num(a$age), ".")
      },
      if (spread) {
        paste0("Standard deviation of the ages at the start, in years (step 3): ",
               num(a$age_sd), ".")
      },
      if (gompertz) {
        c(paste0("Of 100 people aged ", num(a$age), ", how many die of other causes within a ",
                 "year? (step 3): ", num(a$other_death), " of 100."),
          paste0("Years in which the yearly risk of death from other causes doubles, by ",
                 "Gompertz's law of mortality (step 3): ", num(.pex_wizard_doubling_years(a)), "."))
      },
      if (horizon) paste0("Time horizon, in years (step 3): ", num(a$horizon), "."),
      if (psm) {
        paste0("First time at which the survival curves are read, in years from the start ",
               "(step 4): ", num(a$curve_years[1L]), ".")
      },
      if (nrow(cv2)) {
        paste0("Second time at which the survival curves are read, in years from the start ",
               "(step 4): ", num(a$curve_years[2L]), ".")
      },
      paste0("Of 100 people with ", first, ", how many are still ", cv$still, " ",
             after(a$curve_years[1L]), "? (step 4): ", vapply(cv$first, num, ""), " of 100.",
             recycle0 = TRUE),
      paste0("Of 100 people with ", first, ", how many are still ", cv2$still, " ",
             after(a$curve_years[2L]), "? (step 4): ", vapply(cv2$second, num, ""), " of 100.",
             recycle0 = TRUE),
      paste0("Of 100 people in ", later$from, " at the start of a year, ",
             ifelse(is.na(later$first), "", "after their first year there, "), "how many ",
             where(later$to), " a year later? (step 4): ", vapply(later$number, num, ""),
             " of 100.", recycle0 = TRUE),
      paste0("Of 100 people who have just arrived in ", first_year$from,
             ifelse(first_year$from == a$start, " (or start there)", ""), ", how many ",
             where(first_year$to), " a year later? (step 4): ",
             vapply(first_year$first, num, ""), " of 100.", recycle0 = TRUE),
      paste0("How many times a year, on average, does ", ev$event, " happen to a person in ",
             ev$state, "? (step 4): ", vapply(ev$rate, num, ""), ".", recycle0 = TRUE),
      paste0("Hazard ratio of ", ef$strategy, " versus ", first, " for moving from ", ef$from,
             " to ", ef$to, " (step 5): ", vapply(ef$hr, num, ""), ".", recycle0 = TRUE),
      paste0("Hazard ratio of ", ch$strategy, " versus ", first, " for ",
             cv$leave[match(ch$state, cv$state)], ", which lowers the survival curve of the ",
             "people still ", cv$still[match(ch$state, cv$state)], " (step 5): ",
             vapply(ch$hr, num, ""), ".", recycle0 = TRUE),
      paste0("Rate ratio of ", ee$strategy, " versus ", first, " for ", ee$event, ", the same ",
             "in every state (step 5): ", vapply(ee$rr, num, ""), ".", recycle0 = TRUE),
      ifelse(y_fade,
             paste0("Years over which the effect of ", y_s, " fades away after it lasts in ",
                    "full: its hazard ratios and rate ratios against ", first, " move evenly to ",
                    "1, which they reach at the end (step 5): ", vapply(y_value, num, ""), ".",
                    recycle0 = TRUE),
             paste0("Years from the start that the effect of ", y_s, " lasts",
                    ifelse(y_s %in% names(yf), " in full", ""), ": its hazard ratios and rate ",
                    "ratios against ", first, " hold until then, and ",
                    ifelse(y_s %in% names(yf), "then fade away", "are 1 after"), " (step 5): ",
                    vapply(y_value, num, ""), ".", recycle0 = TRUE)),
      paste0("Of 100 people at the start, how many have the characteristic ", traits,
             "? (step 5): ", vapply(a$trait_shares[traits], num, ""), " of 100.",
             recycle0 = TRUE),
      paste0("Hazard ratio of moving from ", te$from, " to ", te$to, " for people with the ",
             "characteristic ", te$trait, ", against those without it (step 5): ",
             vapply(te$hr, num, ""), ".", recycle0 = TRUE),
      paste0("Hazard ratio of death from other causes for people with the characteristic ",
             names(tother), ", against those without it (step 5): ", vapply(tother, num, ""),
             ".", recycle0 = TRUE),
      paste0("Rate ratio of ", tee$event, " for people with the characteristic ", tee$trait,
             ", against those without it, the same in every state (step 5): ",
             vapply(tee$rr, num, ""), ".", recycle0 = TRUE),
      paste0("Yearly cost of care of a person in ", living, ", in all strategies, in ",
             currency, " (step 6): ", vapply(care, num, ""), "."),
      paste0("Yearly cost of ", gc$strategy, " for a person in ", gc$state, ", on top of the ",
             "care, in ", currency, " (step 6): ", vapply(gc$cost, num, ""), ".",
             recycle0 = TRUE),
      paste0("Years from the start that the yearly costs of ", names(yc), " last, after which ",
             "they stop and the care goes on (step 6): ", vapply(yc, num, ""), ".",
             recycle0 = TRUE),
      paste0("One-off cost of ", names(c0), " for each person at the start, such as an ",
             "operation, in ", currency, " (step 6): ", vapply(c0, num, ""), ".",
             recycle0 = TRUE),
      paste0("One-off cost of ", .pex_wizard_arriving(names(ca), dead), ", in every strategy, ",
             "in ", currency, " (step 6): ", vapply(ca, num, ""), ".", recycle0 = TRUE),
      paste0("Cost of each ", names(ce), ", in every strategy, in ", currency, " (step 6): ",
             vapply(ce, num, ""), ".", recycle0 = TRUE),
      paste0("Quality of life in ", living, ", from 0 (as bad as dead) to 1 (full health) ",
             "(step 7): ", vapply(a$utilities[living], num, ""), "."),
      c(rbind(paste0("Drop in quality of life with ", d0$strategy, " at the start, from 0 to 1 ",
                     "(step 7): ", vapply(d0$drop, num, ""), ".", recycle0 = TRUE),
              paste0("Weeks that the drop in quality of life with ", d0$strategy, " at the ",
                     "start lasts (step 7): ", vapply(d0$weeks, num, ""), ".",
                     recycle0 = TRUE))),
      c(rbind(paste0("Drop in quality of life on arriving in ", da$state, ", from 0 to 1 ",
                     "(step 7): ", vapply(da$drop, num, ""), ".", recycle0 = TRUE),
              paste0("Weeks that the drop in quality of life on arriving in ", da$state,
                     " lasts (step 7): ", vapply(da$weeks, num, ""), ".", recycle0 = TRUE))),
      c(rbind(paste0("Drop in quality of life at each ", de$event, ", from 0 to 1 (step 7): ",
                     vapply(de$drop, num, ""), ".", recycle0 = TRUE),
              paste0("Weeks that the drop in quality of life at each ", de$event,
                     " lasts (step 7): ", vapply(de$weeks, num, ""), ".", recycle0 = TRUE)))),
    value = c(if (aged) a$age, if (spread) a$age_sd,
              if (gompertz) c(a$other_death / 100, .pex_wizard_doubling_years(a)),
              if (horizon) a$horizon, if (psm) a$curve_years[1L],
              if (nrow(cv2)) a$curve_years[2L], cv$first / 100, cv2$second / 100,
              later$number / 100, first_year$first / 100, ev$rate, ef$hr, ch$hr, ee$rr, y_value,
              unname(a$trait_shares[traits]) / 100, te$hr, unname(tother), tee$rr, care,
              gc$cost, unname(yc), unname(c0), unname(ca),
              unname(ce), a$utilities[living], c(rbind(d0$drop, d0$weeks)),
              c(rbind(da$drop, da$weeks)), c(rbind(de$drop, de$weeks))))
  pars$name <- .pex_wizard_unique(pars$name, .pex_max_name_chars, .pex_des_reserved())
  pars <- .pex_wizard_ranges(pars, a)
  name <- stats::setNames(pars$name, pars$id)
  # A drop of d for w weeks loses d * w * 7 / 365.25 QALYs.
  loss <- function(drop, weeks) {
    paste0(name[drop], " * ", name[weeks], " * 7 / 365.25", recycle0 = TRUE)
  }
  # Strategy s's yearly rate of event e in state x: the number of step 4
  # times the strategy's rate ratio, or NA where the event does not happen.
  # A rate ratio given the name of a share (D167) holds for that share of a
  # cycle and is 1 for the rest: 1 + (rr - 1) * share is its average.
  event_rate <- function(s, e, x, share = NULL) {
    r <- id("rate", e, x)
    if (!(r %in% names(name))) return(NA_character_)
    rr <- id("rr", s, e)
    if (!(rr %in% names(name))) return(name[[r]])
    if (is.null(share)) paste(name[[r]], "*", name[[rr]]) else
      paste0(name[[r]], " * (1 + (", name[[rr]], " - 1) * ", share, ")")
  }
  lasting <- c(if (length(ye)) {
                 paste0("effects (their hazard ratios and rate ratios",
                        if (length(yf)) ", some fading away gradually", ")")
               },
               if (length(yc)) "yearly costs")
  steps <- c(if (length(ye)) "5", if (length(yc)) "6")
  list(title = if (nzchar(trimws(a$name))) trimws(a$name) else "New model",
       states = states, living = living, dead = dead, strategies = strategies, first = first,
       has_age = has_age, other = other, gompertz = gompertz, life_table = life_table,
       spread = spread, lifetime = lifetime,
       currency = currency, key = key, mv = mv, followed = followed, gc = gc, pars = pars,
       name = name,
       start_cost = stats::setNames(unname(name[id("c0", names(c0))]), names(c0)),
       arrival_cost = stats::setNames(unname(name[id("ca", names(ca))]), names(ca)),
       start_qaly = stats::setNames(paste0("-", loss(id("ud0", d0$strategy),
                                                     id("uw0", d0$strategy)), recycle0 = TRUE),
                                    d0$strategy),
       arrival_qaly = stats::setNames(paste0("-", loss(id("uda", da$state), id("uwa", da$state)),
                                             recycle0 = TRUE), da$state),
       ekey = ekey, happening = .pex_wizard_happening(a), ev = ev, ee = ee,
       event_rate = event_rate,
       event_cost = stats::setNames(unname(name[id("ce", names(ce))]), names(ce)),
       event_loss = stats::setNames(loss(id("ude", de$event), id("uwe", de$event)), de$event),
       traits = traits, tkey = tkey, te = te, tother = tother, tee = tee, ef = ef, skey = skey,
       psm = psm, cv = cv, ch = ch,
       effect_years = stats::setNames(unname(name[id("ye", names(ye))]), names(ye)),
       effect_fade = stats::setNames(unname(name[id("yf", names(yf))]), names(yf)),
       cost_years = stats::setNames(unname(name[id("yc", names(yc))]), names(yc)),
       lasting = if (length(lasting)) {
         paste0("some strategies' ", .pex_wizard_and(lasting), " last only some years from the ",
                "start (step", if (length(steps) > 1L) "s", " ", .pex_wizard_and(steps), ")")
       })
}

# The range of each number for the sensitivity analyses (D200): `a$ranges`
# of its value either way, within the number's limits, as a beta-PERT
# distribution with its mode at the value and as the DSA's low and high
# values. Numbers of 0 stay fixed, as do the ages, the life table's numbers,
# the horizon, the times at which the curves are read and the durations (the
# years that effects and costs last, the weeks of the drops in quality of
# life), which are better tested as scenarios. The ranges allow no model that
# the checks of the answers refuse: a curve's number at the first time stays
# above the midpoint of its two numbers, and that at the second time below
# it, both halfway to 1 at most; and where the tops of the ranges would make
# the moves out of a state add up to more than steps 4 and 5 allow, or an
# event happen more often than step 4 and its drops in quality of life allow
# (D164), the tops of the ranges concerned are pulled toward their values, by
# the same share for all, until they do not.
.pex_wizard_ranges <- function(pars, a) {
  pars$dist <- "fixed"
  pars[c("min", "max", "dsa_low", "dsa_high")] <- NA_real_
  share <- a$ranges
  if (!(share > 0)) return(pars)
  id <- .pex_wizard_pid
  part <- strsplit(pars$id, "\r", fixed = TRUE)
  arg <- \(k) vapply(part, \(x) if (length(x) >= k) x[[k]] else "", character(1))
  kind <- arg(1L)
  v <- pars$value
  lo <- v - share * abs(v)
  hi <- v + share * abs(v)
  lo[kind != "u"] <- pmax(lo[kind != "u"], 0)
  unit <- kind %in% c("p", "pf", "ts", "u", "ud0", "uda", "ude")
  hi[unit] <- pmin(hi[unit], 1)
  curve <- kind %in% c("s1", "s2")
  hi[curve] <- pmin(hi[curve], (v[curve] + 1) / 2)
  for (x in arg(2L)[kind == "s2"]) {
    k1 <- which(kind == "s1" & arg(2L) == x)
    k2 <- which(kind == "s2" & arg(2L) == x)
    mid <- (v[k1] + v[k2]) / 2
    lo[k1] <- max(lo[k1], mid)
    hi[k2] <- min(hi[k2], mid)
  }
  # Pulls the tops of rows k toward their values, by the largest share of
  # their ranges for which worst(), of all the tops, is at most `limit`.
  pull <- function(k, worst, limit) {
    top <- function(f) {
      h <- hi
      h[k] <- v[k] + f * (hi[k] - v[k])
      h
    }
    if (worst(top(1)) <= limit) return(hi)
    f <- c(0, 1)
    for (i in 1:50) {
      mid <- mean(f)
      f[if (worst(top(mid)) <= limit) 1L else 2L] <- mid
    }
    top(f[1L])
  }
  at <- function(h, keys, base) {
    k <- match(keys, pars$id)
    base[!is.na(k)] <- h[k[!is.na(k)]]
    base
  }
  # The moves out of each state, in the first year in it and later (D165),
  # with each strategy's hazard ratios in a Markov model, also in the cycles
  # in which an effect ends or fades away, as step 5 checks them (a
  # simulation's hazard ratios multiply rates, which have no limit).
  mv <- .pex_wizard_up(a)
  markov <- a$type == "markov"
  for (x in unique(mv$from)) {
    r <- which(mv$from == x)
    later_key <- id("p", mv$from[r], mv$to[r])
    first_key <- id("pf", mv$from[r], mv$to[r])
    blank <- is.na(mv$first[r])
    sets <- function(h) {
      later <- at(h, later_key, mv$number[r] / 100)
      list(later, ifelse(blank, later, at(h, first_key, mv$first[r] / 100)))
    }
    ratios <- list()
    for (s in if (markov) a$strategies[-1L]) {
      hr_key <- id("hr", s, mv$from[r], mv$to[r])
      if (!any(hr_key %in% pars$id)) next
      shares <- 1
      if (s %in% names(a$effect_years)) {
        fade <- if (s %in% names(a$effect_fade)) a$effect_fade[[s]]
        f <- .pex_wizard_effect_shares(a$effect_years[[s]], fade,
                                       .pex_wizard_cycles[[a$cycle]]$length,
                                       .pex_wizard_n_cycles(a))
        shares <- c(1, unique(f[f > 0 & f < 1]))
      }
      ratios[[s]] <- list(key = hr_key, shares = shares)
    }
    worst <- function(h) {
      n <- sets(h)
      totals <- vapply(n, sum, numeric(1))
      for (q in ratios) {
        hr <- at(h, q$key, rep(1, length(r)))
        for (f in q$shares) {
          totals <- c(totals, vapply(n, \(m) sum(apply_hr(m, 1 + (hr - 1) * f)), numeric(1)))
        }
      }
      max(totals)
    }
    k <- which(pars$id %in% c(later_key, first_key, unlist(lapply(ratios, `[[`, "key"))))
    limit <- if (a$type == "des") 1 - .pex_wizard_tol else max(1, worst(v))
    if (length(k)) hi <- pull(k, worst, limit)
  }
  # The events that happen again and again (D164), at their highest rate: a
  # simulation takes at most .pex_wizard_max_rate a year, and their drops in
  # quality of life must fit in a year.
  for (e in unique(arg(2L)[kind == "rate"])) {
    k <- which(kind == "rate" & arg(2L) == e | kind %in% c("rr", "tr") & arg(3L) == e)
    worst <- function(h) {
      max(h[kind == "rate" & arg(2L) == e]) * max(1, h[kind == "rr" & arg(3L) == e]) *
        prod(pmax(1, h[kind == "tr" & arg(3L) == e]))
    }
    weeks <- v[kind == "uwe" & arg(2L) == e]
    limit <- min(if (a$type == "des") .pex_wizard_max_rate,
                 if (length(weeks)) (1 + .pex_wizard_tol) * 365.25 / (7 * weeks), Inf)
    if (is.finite(limit)) hi <- pull(k, worst, max(limit, worst(v)))
  }
  fixed <- c("age", "age_sd", "other", "doubling", "horizon", "t1", "t2", "ye", "yf", "yc",
             "uw0", "uwa", "uwe")
  ranged <- !(kind %in% fixed) & hi > lo
  pars$dist[ranged] <- "pert"
  pars$min[ranged] <- pars$dsa_low[ranged] <- lo[ranged]
  pars$max[ranged] <- pars$dsa_high[ranged] <- hi[ranged]
  pars
}

# The sentence of a built model's description on the ranges of its numbers
# for the sensitivity analyses (D200); a decision tree (D202) has no numbers
# that stay fixed.
.pex_wizard_ranges_note <- function(share, tree = FALSE) {
  if (!(share > 0)) {
    return("Next: give each parameter's uncertainty (5) for the probabilistic analysis.")
  }
  paste0("Each parameter (5) varies up to ", .pex_wizard_num(100 * share), "% of its value ",
         "either way in the sensitivity analyses, within its limits, as a beta-PERT ",
         "distribution with its mode at the value: an assumption, to replace with ranges from ",
         "studies where they exist.",
         if (!tree) {
           paste(" The ages, death from other causes, the time horizon, the times at which",
                 "curves are read and how long effects, costs and drops last stay fixed.")
         })
}

# The Markov model of checked answers and their parts, or the partitioned
# survival model (D195), which has the same values and survival curves in
# place of transitions.
.pex_wizard_markov <- function(a, p) {
  states <- p$states
  living <- p$living
  dead <- p$dead
  strategies <- p$strategies
  other <- p$other
  mv <- p$mv
  gc <- p$gc
  name <- p$name
  psm <- p$psm
  num <- .pex_wizard_num
  id <- .pex_wizard_pid
  cycle <- .pex_wizard_cycles[[a$cycle]]

  # The share of each cycle before each strategy's effect or yearly costs
  # end (D167): calculations named by strategy, 1 until the end, the part
  # before it in the cycle in which it comes, and 0 after. A partitioned
  # survival model's curves hold the years of their hazard ratios
  # themselves, so its shares of an effect are those of its rate ratios.
  ye <- p$effect_years
  if (psm) ye <- ye[names(ye) %in% p$ee$strategy]
  yf <- p$effect_fade
  yc <- p$cost_years
  shares <- .pex_wizard_unique(c(paste0("effect_share_", p$skey[names(ye)], recycle0 = TRUE),
                                 paste0("cost_share_", p$skey[names(yc)], recycle0 = TRUE)),
                               .pex_max_name_chars, c(p$pars$name, if (other) c("age", "q_other")))
  effect_share <- stats::setNames(shares[seq_along(ye)], names(ye))
  cost_share <- stats::setNames(shares[length(ye) + seq_along(yc)], names(yc))
  # An effect that fades away (11.31) adds the average of what is left of it
  # in the rest of the cycle, falling evenly from 1 to 0 over its years of
  # fading B, as .pex_wizard_effect_shares().
  until <- \(A) paste0("pmin(pmax((", A, " - time) / cycle_length, 0), 1)", recycle0 = TRUE)
  fading <- function(A, B) {
    left <- \(t) paste0("pmin(pmax(", A, " + ", B, " - time", t, ", 0), ", B, ")^2")
    paste0(until(A), " + ifelse(time + cycle_length > ", A, " & ", B, " > 0, (", left(""),
           " - ", left(" - cycle_length"), ") / (2 * ", B, " * cycle_length), 0)")
  }
  fades <- names(ye) %in% names(yf)

  # Strategy s's hazard ratio of the move in row j of mv, NULL where it has
  # none. Where the strategy's effect ends (D167), the hazard ratio of a
  # cycle is weighted by the share of the cycle before the end, which gives
  # the cycle's cumulative hazard, as the rate is constant within a cycle.
  ratio_of <- function(s, j) {
    hr <- id("hr", s, mv$from[j], mv$to[j])
    if (!(hr %in% names(name))) return(NULL)
    if (s %in% names(effect_share)) {
      paste0("1 + (", name[[hr]], " - 1) * ", effect_share[[s]])
    } else {
      name[[hr]]
    }
  }
  # The probability in a cycle of the move in row k of mv, from the yearly
  # numbers `par` of the moves out of its state (rows `out` of mv, NA where a
  # move has none) and strategy s's hazard ratios, 0 where its number is 0.
  # One way out converts its yearly probability; two or more compete, so that
  # their yearly numbers come back over a year whatever the cycle (D142): with
  # hazard ratios, each way's probability alone in a cycle takes its ratio
  # before they are combined.
  in_cycle <- function(s, k, out, par) {
    if (is.na(par[out == k])) return("0")
    ways <- out[!is.na(par)]
    par <- par[!is.na(par)]
    with_hr <- function(j, x) {
      ratio <- ratio_of(s, j)
      if (is.null(ratio)) x else paste0("apply_hr(", x, ", ", ratio, ")")
    }
    if (length(ways) == 1L) return(paste0("rescale_prob(", with_hr(k, par), ", 1, cycle_length)"))
    # The way's own share first, then the others' in their order.
    shares <- function(j) paste(c(par[ways == j], par[ways != j]), collapse = ", ")
    if (all(vapply(ways, \(j) is.null(ratio_of(s, j)), logical(1)))) {
      return(paste0("rescale_competing(", shares(k), ", from = 1, to = cycle_length)"))
    }
    alone <- vapply(c(k, ways[ways != k]), function(j) {
      with_hr(j, paste0("rescale_competing(", shares(j), ", from = 1, to = cycle_length, ",
                        "alone = TRUE)"))
    }, character(1))
    paste0("competing_prob(", paste(alone, collapse = ", "), ")")
  }
  # A move in a cycle, for strategy s. In the first year in a state whose moves
  # differ then (D165), each move takes its first-year number, or its later one
  # where that box is blank. Death from other causes comes first.
  move <- function(s, from, to) {
    k <- which(mv$from == from & mv$to == to)
    if (!length(k)) return(if (other && to == dead) "q_other" else NA_character_)
    out <- which(mv$from == from)
    later <- unname(name[id("p", mv$from[out], mv$to[out])])
    m <- in_cycle(s, k, out, later)
    if (from %in% p$followed) {
      pf <- unname(name[id("pf", mv$from[out], mv$to[out])])
      m1 <- in_cycle(s, k, out, ifelse(is.na(mv$first[out]), later, pf))
      if (m1 != m) m <- paste0("ifelse(time_in_state < 1, ", m1, ", ", m, ")")
    }
    if (!other) m else if (to == dead) paste("q_other + (1 - q_other) *", m) else
      paste("(1 - q_other) *", m)
  }
  # One row for every strategy where the strategies' expressions `f` agree,
  # else a row for each.
  per_strategy <- function(x, y, f) {
    if (all(f == f[1L])) list(c(NA, x, y, f[1L])) else
      lapply(seq_along(strategies), \(i) c(strategies[i], x, y, f[i]))
  }
  rows <- list()
  for (from in if (!psm) living) {
    for (to in states) {
      if (to == from) {
        rows <- c(rows, list(c(NA, from, to, "C")))
        next
      }
      f <- vapply(strategies, \(s) move(s, from, to), character(1), USE.NAMES = FALSE)
      if (is.na(f[1L])) next
      rows <- c(rows, per_strategy(from, to, f))
    }
  }
  rows <- c(rows, list(c(NA, dead, dead, "1")))
  cell <- function(rows, j) vapply(rows, \(r) r[j], character(1))
  transitions <- if (!psm) {
    data.frame(strategy = cell(rows, 1L), from = cell(rows, 2L), to = cell(rows, 3L),
               expression = cell(rows, 4L))
  }

  calculations <- if (other || length(shares)) {
    data.frame(
      name = c(if (other) c("age", "q_other"), shares),
      description = c(
        if (other) {
          c("Age at the start of the cycle, in years.",
            if (p$gompertz) {
              paste("Probability of death from other causes in the cycle: the yearly risk at",
                    "the starting age, doubling every other_death_doubling years of age, for a",
                    "cycle of cycle_length years.")
            } else {
              paste("Probability of death from other causes in the cycle: the yearly risk of",
                    "the life table (step 3) at the age at the start of the cycle, for a cycle",
                    "of cycle_length years.")
            })
        },
        ifelse(fades,
               paste0("The share of the effect of ", names(ye), " in the cycle, on average: 1 ",
                      "for the first ", ye, " years from the start, then falling evenly to 0 ",
                      "over the next ", yf[names(ye)], " years, and 0 after (step 5).",
                      recycle0 = TRUE),
               paste0("The share of the cycle before the effect of ", names(ye), " ends, ", ye,
                      " years from the start: 1 until then, a part in the cycle in which it ",
                      "ends, and 0 after (step 5).", recycle0 = TRUE)),
        paste0("The share of the cycle before the yearly costs of ", names(yc), " end, ", yc,
               " years from the start: 1 until then, a part in the cycle in which they end, ",
               "and 0 after (step 6).", recycle0 = TRUE)),
      expression = c(if (other) {
        c(paste(name[["age"]], "+ time"),
          if (p$gompertz) {
            paste0("rescale_prob(apply_hr(", name[["other"]], ", 2^((age - ", name[["age"]],
                   ") / ", name[["doubling"]], ")), 1, cycle_length)")
          } else {
            "rescale_prob(lookup(life_table, age), 1, cycle_length)"
          })
      }, vapply(names(ye), \(s) if (s %in% names(yf)) fading(ye[[s]], yf[[s]]) else until(ye[[s]]),
                character(1), USE.NAMES = FALSE), until(yc)))
  }
  # A partitioned survival model's curves (D195): a Weibull curve through
  # each curve's two numbers, or an exponential one (shape 1) through its one
  # number, from calculations of its shape and scale. A strategy's hazard
  # ratio raises its curve to that power, which holds for its years of
  # effect, if any, after which the curve falls as fast as the first
  # strategy's: S(t) S(min(t, years))^(hr - 1).
  curves <- NULL
  if (psm) {
    cv <- p$cv
    two <- !is.na(cv$second)
    calc <- .pex_wizard_unique(c(paste0("shape_", cv$key[two], recycle0 = TRUE),
                                 paste0("scale_", cv$key)),
                               .pex_max_name_chars, c(p$pars$name, calculations$name))
    shape <- rep("1", nrow(cv))
    shape[two] <- calc[seq_len(sum(two))]
    scale <- calc[sum(two) + seq_len(nrow(cv))]
    t1 <- name[["t1"]]
    s1 <- unname(name[id("s1", cv$state)])
    s2 <- unname(name[id("s2", cv$state)])
    whom <- paste("the people still", cv$still)
    calculations <- rbind(data.frame(
      name = calc,
      description = c(
        paste0("Shape of the Weibull survival curve of ", whom[two], ", through its numbers at ",
               "the two times of step 4.", recycle0 = TRUE),
        ifelse(two, paste0("Scale, in years, of the Weibull survival curve of ", whom,
                           ", through its numbers at the two times of step 4."),
               paste0("Scale, in years, of the exponential survival curve (a Weibull curve of ",
                      "shape 1) of ", whom, ", through its number at the first time of ",
                      "step 4."))),
      expression = c(
        if (any(two)) {
          paste0("log(log(", s2[two], ") / log(", s1[two], ")) / log(", name[["t2"]], " / ", t1,
                 ")")
        },
        ifelse(two, paste0(t1, " / (-log(", s1, "))^(1 / ", shape, ")"),
               paste0(t1, " / -log(", s1, ")")))), calculations)
    base <- paste0("surv_weibull(time, ", shape, ", ", scale, ")")
    curves <- data.frame(strategy = rep(strategies, times = nrow(cv)),
                         state = rep(cv$state, each = length(strategies)))
    curves$expression <- unlist(lapply(seq_len(nrow(cv)), function(k) {
      vapply(strategies, function(s) {
        hr <- name[id("chr", s, cv$state[k])]
        years <- p$effect_years[s]
        if (is.na(hr)) return(base[k])
        if (is.na(years)) return(paste0(base[k], "^", hr))
        paste0(base[k], " * surv_weibull(pmin(time, ", years, "), ", shape[k], ", ", scale[k],
               ")^(", hr, " - 1)")
      }, character(1), USE.NAMES = FALSE)
    }))
  }
  # Utilities are yearly in the engine; costs are per cycle, so the yearly
  # costs are multiplied by the cycle length. The events that happen again and
  # again (D164) count their expected number in each state: each strategy's
  # yearly rate times the event's cost, or its QALYs lost, which lower the
  # yearly utility.
  cost <- p$event_cost
  loss <- p$event_loss
  terms <- function(s, x, per) {
    share <- if (s %in% names(effect_share)) effect_share[[s]]
    r <- vapply(names(per), \(e) p$event_rate(s, e, x, share), character(1), USE.NAMES = FALSE)
    paste(r, "*", per, recycle0 = TRUE)[!is.na(r)]
  }
  values <- list()
  for (x in living) {
    u <- vapply(strategies, \(s) paste(c(name[[id("u", x)]], terms(s, x, loss)), collapse = " - "),
                character(1), USE.NAMES = FALSE)
    values <- c(values, per_strategy(x, "utility", u),
                list(c(NA, x, "care", paste(name[[id("c", x)]], "* cycle_length"))))
  }
  for (k in seq_len(nrow(gc))) {
    s <- gc$strategy[k]
    f <- paste(name[[id("sc", s, gc$state[k])]], "* cycle_length")
    if (s %in% names(cost_share)) f <- paste(f, "*", cost_share[[s]])
    values <- c(values, list(c(s, gc$state[k], "treatment", f)))
  }
  for (x in intersect(living, p$ev$state[p$ev$event %in% names(cost)])) {
    f <- vapply(strategies, function(s) {
      t <- terms(s, x, cost)
      if (length(t) == 1L) paste(t, "* cycle_length") else
        paste0("(", paste(t, collapse = " + "), ") * cycle_length")
    }, character(1), USE.NAMES = FALSE)
    values <- c(values, per_strategy(x, "events", f))
  }
  state_values <- data.frame(strategy = cell(values, 1L), state = cell(values, 2L),
                             value = cell(values, 3L), expression = cell(values, 4L))
  # One-off values (D163): those at the start count once for each strategy's
  # people, all in the start state; those of arriving in a state count for
  # each person who enters it, in every strategy.
  once <- length(p$start_cost) + length(p$arrival_cost) > 0L
  start_values <- if (length(p$start_cost) || length(p$start_qaly)) {
    data.frame(strategy = c(names(p$start_cost), names(p$start_qaly)), state = a$start,
               value = rep(c("one_off", "qaly"), c(length(p$start_cost), length(p$start_qaly))),
               expression = unname(c(p$start_cost, p$start_qaly)))
  }
  entry_values <- if (length(p$arrival_cost) || length(p$arrival_qaly)) {
    data.frame(strategy = NA_character_,
               state = c(names(p$arrival_cost), names(p$arrival_qaly)),
               value = rep(c("one_off", "qaly"),
                           c(length(p$arrival_cost), length(p$arrival_qaly))),
               expression = unname(c(p$arrival_cost, p$arrival_qaly)))
  }

  pex_model(
    name = p$title,
    description = paste0(
      "Built step by step from ",
      if (psm) "survival curves read at one or two times" else "yearly numbers",
      ": everyone starts in ", a$start,
      if (p$has_age) paste0(", aged ", num(a$age), ","), " and is followed ",
      if (p$lifetime) paste0("to age ", .pex_wizard_max_age) else
        paste0("for ", num(a$horizon), " years"),
      " in cycles of ", cycle$text,
      if (p$gompertz) {
        paste0(", and the risk of death from other causes doubles every ",
               num(.pex_wizard_doubling_years(a)), " years of age")
      } else if (other) {
        ", and the risk of death from other causes is that of the life table (tables, 5)"
      } else if (!is.null(p$life_table)) {
        paste(", and each curve keeps the life table's risk of death as the lowest (Settings",
              "and tables, 5)")
      },
      ". Each answer is a parameter (5) whose description holds its question; the ",
      if (psm) {
        paste0("calculations (5) draw a Weibull curve through each curve's two numbers, or an ",
               "exponential one through one, and the survival curves (6) share the people ",
               "among the states, a strategy's hazard ratio being a power of a curve")
      } else "transitions (6) turn the yearly numbers into those of a cycle",
      if (length(p$followed)) {
        paste0("; the moves out of ", .pex_wizard_and(p$followed), " differ in the first year ",
               "there, so the health states (3) track the time in ",
               if (length(p$followed) == 1L) "it" else "them", " for a year's cycles plus one ",
               "(change it with the cycle length)")
      },
      if (!is.null(start_values) || !is.null(entry_values)) {
        paste("; the one-off costs and QALYs count when people enter a state or at the start",
              "(7)")
      },
      if (length(cost) || length(loss)) {
        paste0("; the events of step 2 count ",
               .pex_wizard_and(c(if (length(cost)) "their yearly costs (category events)",
                                 if (length(loss)) "their losses of quality of life")),
               " in the states where they happen (7)")
      },
      if (!is.null(p$lasting) && psm) {
        paste0("; ", p$lasting, ": until then, a strategy's hazard ratios hold, after which its ",
               "curves fall as fast as those of ", p$first,
               if (length(shares)) ", and the calculations (5) give the share of each cycle")
      } else if (!is.null(p$lasting)) {
        paste0("; ", p$lasting, ", as the calculations (5) give the share of each cycle before ",
               "they end", if (length(p$effect_fade)) {
                 ", or the share of the effect left, on average, as it fades"
               })
      },
      ". ", .pex_wizard_ranges_note(a$ranges)),
    settings = pex_settings(cycle_length = cycle$length, n_cycles = .pex_wizard_n_cycles(a),
                            discount_costs = a$discount / 100,
                            discount_effects = a$discount / 100, wtp = a$wtp,
                            currency = p$currency, comparator = p$first,
                            cycle_unit = cycle$unit,
                            mortality_table = if (psm && !is.null(p$life_table)) "life_table"
                              else NA,
                            start_age = if (psm && !is.null(p$life_table)) name[["age"]]
                              else NA),
    tables = if (!is.null(p$life_table)) {
      data.frame(name = "life_table", x = p$life_table$age, y = p$life_table$q)
    },
    states = data.frame(name = states, initial = as.numeric(states == a$start),
                        dead = states == dead,
                        max_cycle_in_state = ifelse(states %in% p$followed,
                                                    round(1 / cycle$length) + 1, NA)),
    strategies = strategies,
    cost_categories = data.frame(
      name = c("care", if (nrow(gc)) "treatment", if (once) "one_off", if (length(cost)) "events"),
      description = c("Yearly cost of care in each state, the same in every strategy",
                      if (nrow(gc)) "Each strategy's own yearly cost, such as a drug or a test",
                      if (once) {
                        paste("One-off costs: each strategy's at the start, such as an",
                              "operation, and those of arriving in a state, such as an acute",
                              "event or the end of life")
                      },
                      if (length(cost)) {
                        paste("Costs of the events that happen again and again, such as a stay",
                              "in hospital, from their yearly numbers")
                      })),
    parameters = p$pars[c("name", "description", "value", "dist", "min", "max", "dsa_low",
                          "dsa_high")],
    calculations = calculations,
    type = if (psm) "psm" else "markov",
    transitions = transitions,
    curves = curves,
    state_values = state_values,
    entry_values = entry_values,
    start_values = start_values)
}

# A name as an R text in a formula, such as a health state's ("Sick"), with its
# double quotes and backslashes escaped.
.pex_wizard_text <- function(x) paste0("\"", gsub("([\"\\\\])", "\\\\\\1", x), "\"")

# The patient-level simulation of checked answers and their parts (D162).
# Each person draws an age, if one is given, and a time of death from other
# causes, if any; then the moves out of each state they are in compete: each
# is drawn from an exponential distribution at its yearly rate, and the first
# to happen takes them to its state, where the moves out of that state are
# drawn. A move's rate is the rate of leaving its state, from the sum of the
# numbers of its moves, shared among them in proportion to their numbers, so
# that each number holds without death from other causes; a hazard ratio
# multiplies the rate of its move. Every strategy draws one uniform number
# for each move it schedules, in the same order, from the person's own
# stream (D103), so that a person's times are the same in every strategy
# until their paths part. Strategies have rows of their own in the
# reactions, so that no formula holds the name of a strategy. One-off costs
# and QALYs (D163) count at the event whose reactions set them, as WARDEN
# sets such values to 0 before each event's reactions. An event that happens
# again and again (D164) is drawn at its yearly rate in the state a person
# is in, times its highest rate ratio (at least 1), and drawn again after it
# happens or when the person moves; each strategy keeps a draw with the
# chance of its own rate ratio over the highest, so that all strategies draw
# the same numbers in the same order. In a state whose moves differ in the
# first year there (D165), the moves are drawn on arriving at their
# first-year rates, from its first-year numbers (the numbers of the table of
# moves where blank) in the same way, and the event a year later draws them
# again at their later rates; a move with no rate in a period is not drawn
# in it. Rates constant within each period and times without memory keep
# both numbers. Each person has each characteristic of step 3 (D166) or not,
# drawn once at the start, before the time of death from other causes, so
# that a model without characteristics draws as before; a person's ratio of
# a move, of death from other causes or of an event is the product of those
# of the characteristics they have, and multiplies its rate.
.pex_wizard_simulation <- function(a, p) {
  states <- p$states
  dead <- p$dead
  strategies <- p$strategies
  other <- p$other
  key <- p$key
  mv <- p$mv
  gc <- p$gc
  name <- p$name
  num <- .pex_wizard_num
  id <- .pex_wizard_pid
  treatment <- nrow(gc) > 0L
  once <- length(p$start_cost) + length(p$arrival_cost) > 0L
  lost <- length(p$start_qaly) + length(p$arrival_qaly) + length(p$event_loss) > 0L
  happening <- p$happening
  costly <- length(p$event_cost) > 0L
  ekey <- p$ekey[happening]

  # Names given after the parameters', each unique among all the model's
  # names and allowed in a simulation (D164).
  reserved <- .pex_des_reserved()
  used <- p$pars$name
  fresh <- function(x) {
    x <- .pex_wizard_unique(c(used, x), .pex_max_name_chars, reserved)[-seq_along(used)]
    used <<- c(used, x)
    x
  }
  followed <- p$followed
  # The moves with a later rate (a number in the table of moves) and those
  # with a first-year rate (a move out of a followed state with a first-year
  # number, or the number of the table of moves where blank).
  later <- mv$number > 0
  in_first_year <- ifelse(is.na(mv$first), mv$number, mv$first)
  first_year <- mv$from %in% followed & in_first_year > 0
  calc_names <- fresh(c(if (p$gompertz) "rate_other_death",
                        paste("r", key[mv$from[later]], key[mv$to[later]], sep = "_",
                              recycle0 = TRUE),
                        paste("r_first", key[mv$from[first_year]], key[mv$to[first_year]],
                              sep = "_", recycle0 = TRUE)))
  base_items <- c(if (p$has_age) "age", if (other) "time_other_death", "utility", "care",
                  if (treatment) "treatment", if (once) "one_off", if (lost) "one_off_qaly")
  # The item that holds the name of each person's health state (D176; calls.md).
  state_item <- fresh("state")
  # The event of entering each state, for the states that moves reach.
  enter <- stats::setNames(paste0("to_", key), states)
  reached <- states[states %in% mv$to]
  used <- c(used, base_items, "start", enter[reached], if (other) "other_death", "horizon_end")
  year_in <- stats::setNames(fresh(paste0("year_in_", key[followed], recycle0 = TRUE)), followed)
  ratios <- unique(p$ee$event)
  rr_max <- stats::setNames(fresh(paste0("rr_max_", p$ekey[ratios], recycle0 = TRUE)), ratios)
  event_item <- if (costly) fresh("events")
  ev_rate <- stats::setNames(fresh(paste0("rate_", ekey, recycle0 = TRUE)), happening)
  ev_n <- stats::setNames(fresh(paste0("n_", ekey, recycle0 = TRUE)), happening)
  # An event's name is its key where WARDEN takes it as one.
  plain <- grepl("^[a-z]", ekey) & nchar(ekey) >= 2L & !(ekey %in% reserved)
  ev_name <- stats::setNames(fresh(ifelse(plain, ekey, paste0("event_", ekey))), happening)
  # The characteristics (D166): whether each person has each one, and their
  # ratios of the moves (named by the moves' ids), of death from other causes
  # and of the events, where a characteristic has one other than 1.
  traits <- p$traits
  te <- p$te
  tother <- p$tother
  tee <- p$tee
  has <- stats::setNames(fresh(paste0("has_", p$tkey, recycle0 = TRUE)), traits)
  te_move <- id(te$from, te$to)
  k_hr <- match(unique(te_move), te_move)
  hr_person <- stats::setNames(fresh(paste("hr_person", key[te$from[k_hr]], key[te$to[k_hr]],
                                           sep = "_", recycle0 = TRUE)), te_move[k_hr])
  hr_person_other <- if (length(tother)) fresh("hr_person_other_death")
  rr_events <- unique(tee$event)
  rr_person <- stats::setNames(fresh(paste0("rr_person_", p$ekey[rr_events], recycle0 = TRUE)),
                               rr_events)
  # The strategies whose effect ends (D167) and that have a hazard ratio draw
  # each move from one number of an exponential distribution of rate 1, the
  # cumulative hazard at which it happens; those whose yearly costs end
  # schedule the event at which they stop.
  ye <- p$effect_years
  yf <- p$effect_fade
  yc <- p$cost_years
  piecewise <- intersect(names(ye), p$ef$strategy)
  hazard <- if (length(piecewise)) fresh("hazard_draw")
  # The strategies whose effect fades away (11.31) set the share of it left
  # at an event before drawing their moves with a hazard ratio (`fade_moves`,
  # which also keep the part of the draw used while it fades) or keeping
  # their draws of events with a rate ratio.
  fade_moves <- intersect(piecewise, names(yf))
  fade_events <- intersect(names(yf), p$ee$strategy)
  share_item <- if (length(fade_moves) || length(fade_events)) fresh("effect_share")
  fade_item <- if (length(fade_moves)) fresh("fade_draw")
  stop_costs <- if (length(yc)) fresh("treatment_end")
  # The yearly rate at which event e is drawn in state x, NA where it does
  # not happen there.
  drawn <- function(e, x) {
    r <- p$event_rate(p$first, e, x)
    if (is.na(r)) return(r)
    if (e %in% ratios) r <- paste(r, "*", rr_max[[e]])
    if (e %in% rr_events) r <- paste(r, "*", rr_person[[e]])
    r
  }

  rate_other <- if (p$gompertz) calc_names[1L]
  # Each move's later and first-year rate, NA where it has none; a state that
  # is not followed draws its moves at their later rates.
  rate <- rep(NA_character_, nrow(mv))
  rate[later] <- calc_names[seq_len(sum(later)) + p$gompertz]
  rate_first <- rate
  rate_first[mv$from %in% followed] <- NA_character_
  rate_first[first_year] <- calc_names[seq_len(sum(first_year)) + p$gompertz + sum(later)]
  # The rates of the moves of `keep`, from their yearly probabilities `prob`:
  # the rate of leaving a state, from the sum of its moves' numbers, shared
  # among them in proportion to their numbers; `when` says in which years.
  rates <- function(keep, prob, when) {
    k <- which(keep)
    several <- vapply(k, \(i) sum(keep & mv$from == mv$from[i]) > 1L, logical(1))
    total <- vapply(k, \(i) paste(prob[keep & mv$from == mv$from[i]], collapse = " + "), "")
    list(expression = ifelse(several,
                             paste0("prob_to_rate(", total, ") * ", prob[k], " / (", total, ")"),
                             paste0("prob_to_rate(", prob[k], ")")),
         description = paste0("Yearly rate of moving from ", mv$from[k], " to ", mv$to[k],
                              when[k],
                              ifelse(several, paste0(": the rate of leaving ", mv$from[k],
                                                     ", from the moves of step 4, shared among ",
                                                     "them in proportion to their numbers."),
                                     ", from the number of step 4."), recycle0 = TRUE))
  }
  prob <- unname(name[id("p", mv$from, mv$to)])
  r_later <- rates(later, prob, ifelse(mv$from %in% followed,
                                       paste(" after the first year in", mv$from), ""))
  r_first <- rates(first_year,
                   ifelse(is.na(mv$first), prob, unname(name[id("pf", mv$from, mv$to)])),
                   paste(" in the first year in", mv$from))
  calculations <- if (p$gompertz || nrow(mv) || length(ratios)) {
    data.frame(
      name = c(rate_other, rate[later], rate_first[first_year], unname(rr_max)),
      description = c(
        if (p$gompertz) {
          paste("Yearly rate of death from other causes at the age at the start (step 3); it",
                "doubles every other_death_doubling years of age.")
        },
        r_later$description, r_first$description,
        paste0("The highest rate ratio of ", ratios, " (step 5), at least 1: every strategy ",
               "draws ", ratios, " at this multiple of its yearly numbers and keeps each draw ",
               "with the chance of its own rate ratio over this one, so that the strategies ",
               "share their draws.", recycle0 = TRUE)),
      expression = c(if (p$gompertz) paste0("prob_to_rate(", name[["other"]], ")"),
                     r_later$expression, r_first$expression,
                     vapply(ratios, function(e) {
                       rr <- name[id("rr", p$ee$strategy[p$ee$event == e], e)]
                       paste0("max(1, ", paste(rr, collapse = ", "), ")")
                     }, character(1), USE.NAMES = FALSE)))
  }

  age <- if (p$has_age) name[["age"]]
  sd <- if (p$spread) name[["age_sd"]]
  doubling <- if (p$gompertz) name[["doubling"]]
  items <- data.frame(
    name = c(base_items, event_item, c(rbind(ev_rate, ev_n))),
    description = c(
      if (p$has_age) {
        if (p$spread) {
          paste("Each person's age at the start, drawn from a normal distribution with mean",
                "age_start and standard deviation age_sd, kept between 0 and 100.")
        } else {
          "Each person's age at the start: the same for everyone."
        }
      },
      if (p$gompertz) {
        paste("Each person's time to death from other causes, drawn from a Gompertz",
              "distribution: the yearly rate at their age, rate_other_death at age_start,",
              "doubles every other_death_doubling years.")
      } else if (other) {
        paste("Each person's time to death from other causes, drawn from the life table",
              "(step 3): from their age on, the yearly rate at each age is -log(1 - q) of",
              "the table's probability of death q at that age (qpiecewise()).")
      },
      "The quality of life of the state each person is in; the reactions (7) change it.",
      "The yearly cost of care of the state each person is in; the reactions (7) change it.",
      if (treatment) {
        paste("Each strategy's own yearly cost in the state each person is in, set at the",
              "start and as they move (7).")
      },
      if (once) {
        paste("The one-off cost of the event that has just happened: each strategy's at the",
              "start, or that of arriving in a state; the reactions (7) set it, and it counts",
              "once.")
      },
      if (lost) {
        paste("The QALYs lost at the event that has just happened (a negative number), for a",
              "drop in quality of life that lasts some weeks; the reactions (7) set it, and it",
              "counts once.")
      },
      if (costly) {
        paste("The cost of the event of step 2 that has just happened, such as a stay in",
              "hospital; the reactions (7) set it, and it counts once.")
      },
      c(rbind(paste0("The yearly rate at which ", happening, " is drawn in the state each ",
                     "person is in", ifelse(happening %in% ratios, ", times its highest rate ratio",
                                            ""),
                     ", 0 where it does not happen; the reactions (7) set it as people move.",
                     recycle0 = TRUE),
              paste0("1 when ", happening, " has just happened, else 0: its sum is the number ",
                     "of times it happens.", recycle0 = TRUE)))),
    level = c(if (p$has_age) "patient", if (other) "patient",
              rep("patient_strategy", 2L + treatment + once + lost + costly +
                    2L * length(happening))),
    expression = c(
      if (p$has_age) {
        if (p$spread) {
          paste0("qnorm(runif(1, pnorm(0, ", age, ", ", sd, "), pnorm(",
                 .pex_wizard_max_age, ", ", age, ", ", sd, ")), ", age, ", ", sd, ")")
        } else {
          age
        }
      },
      if (p$gompertz) {
        paste0("qgompertz(runif(1), log(2) / ", doubling, ", ", rate_other,
               if (length(tother)) paste(" *", hr_person_other), " * 2^((age - ", age, ") / ",
               doubling, "))")
      } else if (other) {
        .pex_wizard_table_draw(p$life_table, if (length(tother)) hr_person_other)
      },
      name[[id("u", a$start)]], name[[id("c", a$start)]], if (treatment) "0", if (once) "0",
      if (lost) "0", if (costly) "0",
      c(rbind(vapply(happening, \(e) {
        r <- drawn(e, a$start)
        if (is.na(r)) "0" else r
      }, character(1), USE.NAMES = FALSE), rep("0", length(happening))))),
    output = c(if (p$has_age) TRUE, rep(FALSE, other + 2L + treatment + once + lost + costly +
                                          2L * length(happening))))
  items <- rbind(items, data.frame(
    name = state_item,
    description = paste("The health state each person is in, by its name: set at the start and",
                        "on arriving in a state (7); the results by health state read it."),
    level = "patient_strategy", expression = .pex_wizard_text(a$start), output = FALSE))
  if (length(traits)) {
    # A person's ratio: the product of the ratios of the characteristics, each
    # to the power of whether the person has it (0^0 is 1).
    product <- function(ratio, trait) paste(paste0(ratio, "^", has[trait]), collapse = " * ")
    with_them <- "the product of those of the characteristics they have."
    share <- unname(name[id("ts", traits)])
    hr_rows <- lapply(k_hr, \(k) which(te_move == te_move[k]))
    n_ratios <- length(hr_person) + length(hr_person_other) + length(rr_person)
    person <- data.frame(
      name = c(unname(has), unname(hr_person), hr_person_other, unname(rr_person)),
      description = c(
        paste0("1 if the person has the characteristic ", traits, ", drawn at the start with ",
               "the chance ", share, ", else 0; the same in every strategy.", recycle0 = TRUE),
        paste0("The person's hazard ratio of moving from ", te$from[k_hr], " to ", te$to[k_hr],
               ": ", with_them, recycle0 = TRUE),
        if (length(tother)) paste("The person's hazard ratio of death from other causes:",
                                  with_them),
        paste0("The person's rate ratio of ", rr_events, ": ", with_them, recycle0 = TRUE)),
      level = "patient",
      expression = c(
        paste0("as.numeric(runif(1) < ", share, ")"),
        vapply(hr_rows, \(r) {
          product(name[id("th", te$trait[r], te$from[r], te$to[r])], te$trait[r])
        }, character(1)),
        if (length(tother)) product(name[id("to", names(tother))], names(tother)),
        vapply(rr_events, \(e) {
          r <- tee$event == e
          product(name[id("tr", tee$trait[r], e)], tee$trait[r])
        }, character(1), USE.NAMES = FALSE)),
      output = rep(c(TRUE, FALSE), c(length(traits), n_ratios)))
    aged <- seq_len(nrow(items)) <= p$has_age
    items <- rbind(items[aged, , drop = FALSE], person, items[!aged, , drop = FALSE])
    rownames(items) <- NULL
  }
  if (length(piecewise)) {
    items <- rbind(items, data.frame(
      name = hazard,
      description = paste("A number drawn from an exponential distribution of rate 1 before each",
                          "move of a strategy whose effect ends (step 5): the move happens when",
                          "its rate, times the strategy's hazard ratio until the end and alone",
                          "after, adds up to this number."),
      level = "patient_strategy", expression = "0", output = FALSE))
    rownames(items) <- NULL
  }
  if (!is.null(share_item)) {
    items <- rbind(items, data.frame(
      name = c(share_item, fade_item),
      description = c(
        paste("The share left of the effect of a strategy whose effect fades away (step 5),",
              "at the time of the event: 1 while it lasts in full, falling evenly to 0 as it",
              "fades, and 0 after; the reactions (7) set it before the strategy's moves and",
              "events are drawn."),
        if (!is.null(fade_item)) {
          paste0("The part of ", hazard, " that a move of a strategy whose effect fades away ",
                 "(step 5) uses while it fades: the move's rate, times the strategy's hazard ",
                 "ratio moving evenly to 1, adds up to this part over the years of fading.")
        }),
      level = "patient_strategy", expression = "0", output = FALSE))
    rownames(items) <- NULL
  }

  events <- data.frame(
    name = c("start", unname(enter[reached]), unname(year_in), if (other) "other_death",
             "horizon_end", unname(ev_name), stop_costs),
    description = c(
      paste0("Start: everyone is in ", a$start),
      ifelse(reached == dead, paste0(if (other) "Dies of the disease" else "Dies", " (", dead, ")"),
             paste0("Moves to ", reached)),
      paste0("A year after arriving in ", followed,
             ifelse(followed == a$start, " (or after the start, for those who start there)", ""),
             ": the moves out of ", followed, " are drawn again at their later rates",
             recycle0 = TRUE),
      if (other) "Dies of other causes",
      if (p$lifetime) paste("End of the time horizon, at age", .pex_wizard_max_age) else
        paste0("End of the time horizon, after ", num(a$horizon), " years"),
      vapply(happening, \(e) {
        paste0(e, ", which happens again and again in ",
               .pex_wizard_and(p$ev$state[p$ev$event == e]), " without changing the state")
      }, character(1), USE.NAMES = FALSE),
      if (length(yc)) "The yearly costs of a strategy stop, at the years of step 6 from the start"))

  rows <- list()
  row <- function(event, strategy, action, target = "", expression = "") {
    rows[[length(rows) + 1L]] <<- c(event, strategy, action, target, expression)
  }
  # A row for every strategy, or a row for each where their values differ.
  each <- function(event, action, target, values) {
    if (all(values == values[1L])) {
      row(event, "", action, target, values[1L])
    } else {
      for (i in seq_along(strategies)) row(event, strategies[i], action, target, values[i])
    }
  }
  # The share of the effect of strategy s left at an event (11.31), set once
  # for each event and strategy before its draws: (A + B - time) / B between
  # 0 and 1, A and B its years in full and of fading, or whether the effect
  # still lasts where B is 0 or below (an edit after Create). At the start,
  # time is 0.
  shared <- character(0)
  set_share <- function(event, s) {
    if (paste(event, s) %in% shared) return(invisible(NULL))
    shared <<- c(shared, paste(event, s))
    A <- ye[[s]]
    B <- yf[[s]]
    start <- !nzchar(event)
    row(event, s, "set", share_item, paste0(
      "ifelse(", B, " > 0, min(max((", A, " + ", B, if (!start) " - time", ") / ", B,
      ", 0), 1), as.numeric(", if (start) paste(A, "> 0") else paste("time <", A), "))"))
  }
  # Move k drawn at rate r (each strategy's, with its hazard ratio, and the
  # person's, D166). A strategy whose effect ends (D167) moves when the
  # cumulative hazard reaches a number drawn from an exponential distribution
  # of rate 1, at the rate times the hazard ratio for the D years of effect
  # left and at the rate alone after: at min(E / (r * hr), D) + max(0, E - r *
  # hr * D) / r. Each strategy draws one number for each move. Where the
  # effect then fades away over B years (11.31), its share w falling evenly
  # from w0 (the share left now) to 0, the cumulative hazard of the fading
  # is at most F = r * w0 * B * (1 + (hr - 1) * w0 / 2); the part f of E
  # used in it, between 0 and F, takes the root of r * (1 + (hr - 1) * w0) *
  # x - r * (hr - 1) * x^2 / (2 * B) = f, in its stable form, and the rest
  # goes at the rate alone.
  draw_move <- function(event, k, r, after) {
    m <- id(mv$from[k], mv$to[k])
    if (m %in% names(hr_person)) r <- paste(r, "*", hr_person[[m]])
    to <- enter[[mv$to[k]]]
    hr <- unname(name[id("hr", strategies, mv$from[k], mv$to[k])])
    rate_of <- ifelse(is.na(hr), r, paste(r, "*", hr))
    piece <- !is.na(hr) & strategies %in% piecewise
    if (!any(piece)) {
      each(event, "schedule", to, paste0(after, "qexp(runif(1), ", rate_of, ")"))
      return(invisible(NULL))
    }
    r_alone <- if (grepl(" ", r, fixed = TRUE)) paste0("(", r, ")") else r
    for (i in seq_along(strategies)) {
      s <- strategies[i]
      if (!piece[i]) {
        row(event, s, "schedule", to, paste0(after, "qexp(runif(1), ", rate_of[i], ")"))
        next
      }
      if (s %in% fade_moves) {
        set_share(event, s)
        left <- paste0("max(0, ", ye[[s]], if (nzchar(after)) " - time", ")")
        B <- yf[[s]]
        used <- paste0(hazard, " - ", rate_of[i], " * ", left)
        rate_now <- paste0(r, " * (1 + (", hr[i], " - 1) * ", share_item, ")")
        row(event, s, "set", hazard, "qexp(runif(1))")
        row(event, s, "set", fade_item, paste0(
          "min(max(", used, ", 0), ", r, " * ", share_item, " * max(0, ", B, ") * (1 + (", hr[i],
          " - 1) * ", share_item, " / 2))"))
        row(event, s, "schedule", to, paste0(
          after, "min(", hazard, " / (", rate_of[i], "), ", left, ") + ifelse(", fade_item,
          " > 0, 2 * ", fade_item, " / (", rate_now, " + sqrt((", rate_now, ")^2 + 2 * ", r,
          " * (1 - ", hr[i], ") * ", fade_item, " / ", B, ")), 0) + max(0, ", used, " - ",
          fade_item, ") / ", r_alone))
        next
      }
      left <- paste0("max(0, ", ye[[s]], if (nzchar(after)) " - time", ")")
      row(event, s, "set", hazard, "qexp(runif(1))")
      row(event, s, "schedule", to, paste0(
        after, "min(", hazard, " / (", rate_of[i], "), ", left, ") + max(0, ", hazard, " - ",
        rate_of[i], " * ", left, ") / ", r_alone))
    }
  }
  # The moves out of a state that are drawn on arriving there, or at the
  # start: those with a first-year rate where it is followed in time (D165).
  on_arrival <- function(from) {
    r <- if (from %in% followed) rate_first else rate
    which(mv$from == from & !is.na(r))
  }
  schedule_moves <- function(event, from, after) {
    r <- if (from %in% followed) rate_first else rate
    for (k in on_arrival(from)) draw_move(event, k, r[k], after)
    if (from %in% p$followed) {
      row(event, "", "schedule", year_in[[from]], if (nzchar(after)) "time + 1" else "1")
    }
  }
  own_cost <- function(s, state) {
    k <- id("sc", s, state)
    if (!(k %in% names(name))) return("0")
    if (s %in% names(yc)) paste0("ifelse(time < ", yc[[s]], ", ", name[[k]], ", 0)") else name[[k]]
  }
  # Each strategy's one-off value at the start, "0" where it has none.
  at_start <- function(x) {
    vapply(strategies, \(s) if (s %in% names(x)) x[[s]] else "0", character(1),
           USE.NAMES = FALSE)
  }
  # Death ends the simulation, after its one-off cost, of any cause.
  die <- function(event) {
    row(event, "", "set", state_item, .pex_wizard_text(dead))
    if (dead %in% names(p$arrival_cost)) row(event, "", "set", "one_off", p$arrival_cost[[dead]])
    row(event, "", "end")
  }

  row("", "", "schedule", "start", "0")
  schedule_moves("", a$start, "")
  if (other) row("", "", "schedule", "other_death", "time_other_death")
  row("", "", "schedule", "horizon_end",
      if (p$lifetime) paste(.pex_wizard_max_age, "- age") else name[["horizon"]])
  for (k in which(gc$state == a$start)) {
    row("", gc$strategy[k], "set", "treatment", name[[id("sc", gc$strategy[k], a$start)]])
  }
  # Years below 0, which only an edit after Create can give, count as 0, as in
  # a Markov model and in the later draws (calls.md, test question 4).
  for (s in names(yc)) row("", s, "schedule", stop_costs, paste0("max(0, ", yc[[s]], ")"))
  # The events that happen again and again in a state: drawn on entering it,
  # and gone on leaving it for a state where they do not happen.
  draw_events <- function(event, y, after) {
    for (e in happening) {
      if (!is.na(drawn(e, y))) {
        if (nzchar(after)) row(event, "", "set", ev_rate[[e]], drawn(e, y))
        row(event, "", "schedule", ev_name[[e]],
            paste0(after, "qexp(runif(1), ", ev_rate[[e]], ")"))
      } else if (nzchar(after) &&
                 any(!is.na(vapply(mv$from[mv$to == y], \(x) drawn(e, x), character(1))))) {
        row(event, "", "set", ev_rate[[e]], "0")
        row(event, "", "remove", ev_name[[e]])
      }
    }
  }
  draw_events("", a$start, "")
  if (length(p$start_cost)) each("start", "set", "one_off", at_start(p$start_cost))
  if (length(p$start_qaly)) each("start", "set", "one_off_qaly", at_start(p$start_qaly))
  for (y in reached) {
    event <- enter[[y]]
    if (y == dead) {
      die(event)
      next
    }
    row(event, "", "set", state_item, .pex_wizard_text(y))
    row(event, "", "set", "utility", name[[id("u", y)]])
    row(event, "", "set", "care", name[[id("c", y)]])
    if (treatment) {
      each(event, "set", "treatment", vapply(strategies, \(s) own_cost(s, y), character(1)))
    }
    if (y %in% names(p$arrival_cost)) row(event, "", "set", "one_off", p$arrival_cost[[y]])
    if (y %in% names(p$arrival_qaly)) row(event, "", "set", "one_off_qaly", p$arrival_qaly[[y]])
    # The moves still pending: those out of the states from which people come
    # here. Scheduling a move again replaces it, so only the others go, with
    # the event a year after arriving in a followed state left.
    from <- mv$from[mv$to == y]
    pending <- unique(enter[mv$to[mv$from %in% from & mv$to != y]])
    for (e in setdiff(pending, enter[mv$to[on_arrival(y)]])) row(event, "", "remove", e)
    for (x in intersect(followed, from)) row(event, "", "remove", year_in[[x]])
    schedule_moves(event, y, "time + ")
    draw_events(event, y, "time + ")
  }
  # A year after arriving in a followed state, its moves are drawn again at
  # their later rates, and a move without one goes.
  for (y in followed) {
    for (k in which(mv$from == y)) {
      if (is.na(rate[k])) row(year_in[[y]], "", "remove", enter[[mv$to[k]]]) else
        draw_move(year_in[[y]], k, rate[k], "time + ")
    }
  }
  if (other) die("other_death")
  row("horizon_end", "", "end")
  # Each strategy keeps a draw of an event with rate ratios with the chance of
  # its own ratio over the highest; every strategy draws a number for it.
  for (e in happening) {
    event <- ev_name[[e]]
    n <- ev_n[[e]]
    if (e %in% ratios) {
      for (s in intersect(fade_events, p$ee$strategy[p$ee$event == e])) set_share(event, s)
      each(event, "set", n, vapply(strategies, function(s) {
        rr <- id("rr", s, e)
        ratio <- if (!(rr %in% names(name))) "1" else if (s %in% names(yf)) {
          paste0("(1 + (", name[[rr]], " - 1) * ", share_item, ")")
        } else if (s %in% names(ye)) {
          paste0("ifelse(time < ", ye[[s]], ", ", name[[rr]], ", 1)")
        } else {
          name[[rr]]
        }
        paste0("as.numeric(runif(1) < ", ratio, " / ", rr_max[[e]], ")")
      }, character(1), USE.NAMES = FALSE))
    } else {
      row(event, "", "set", n, "1")
    }
    if (e %in% names(p$event_cost)) {
      row(event, "", "set", event_item, paste(p$event_cost[[e]], "*", n))
    }
    if (e %in% names(p$event_loss)) {
      row(event, "", "set", "one_off_qaly", paste0("-", p$event_loss[[e]], " * ", n))
    }
    row(event, "", "schedule", event, paste0("time + qexp(runif(1), ", ev_rate[[e]], ")"))
  }
  if (length(yc)) row(stop_costs, "", "set", "treatment", "0")
  cell <- function(j) vapply(rows, \(r) r[j], character(1))
  reactions <- data.frame(event = cell(1L), strategy = cell(2L), action = cell(3L),
                          target = cell(4L), expression = cell(5L), condition = "")

  pex_model(
    type = "des",
    name = p$title,
    description = paste0(
      "Built step by step from yearly numbers: a patient-level simulation of ",
      num(a$patients), " people who all start in ", a$start,
      if (p$has_age) {
        paste0(", aged ", num(a$age),
               if (p$spread) paste0(" on average (standard deviation ", num(a$age_sd), ")"))
      },
      ", followed ", if (p$lifetime) paste0("to age ", .pex_wizard_max_age) else
        paste0("for ", num(a$horizon), " years"),
      ". Each person's moves happen at random times, at rates that keep the yearly numbers",
      if (length(followed)) {
        paste0(" (those out of ", .pex_wizard_and(followed), " at rates of their own in the ",
               "first year there)")
      },
      if (p$gompertz) {
        paste0(", and the risk of death from other causes doubles every ",
               num(.pex_wizard_doubling_years(a)), " years of age")
      } else if (other) {
        ", and the risk of death from other causes is that of the life table at each age"
      },
      if (length(happening)) {
        paste(". The events of step 2 happen again and again at random times, at their yearly",
              "rates, without changing the state")
      },
      if (length(traits)) {
        paste0(". Each person has each characteristic of step 3 (", .pex_wizard_and(traits),
               ") or not, by chance, and its hazard and rate ratios change their risks")
      },
      if (!is.null(p$lasting)) paste0(". S", substring(p$lasting, 2L)),
      ". Each answer is a parameter (5) whose description holds its question; the ",
      "calculations (5) turn the yearly numbers into rates, the items (6) hold each person's ",
      "values and the reactions (7) what each event changes. ",
      .pex_wizard_ranges_note(a$ranges)),
    settings = pex_settings(discount_costs = a$discount / 100,
                            discount_effects = a$discount / 100, wtp = a$wtp,
                            currency = p$currency, comparator = p$first, patients = a$patients,
                            state_item = state_item),
    strategies = strategies,
    parameters = p$pars[c("name", "description", "value", "dist", "min", "max", "dsa_low",
                          "dsa_high")],
    calculations = calculations,
    items = items,
    events = events,
    reactions = reactions,
    outcomes = data.frame(
      variable = c("utility", "care", if (treatment) "treatment", if (once) "one_off",
                   if (lost) "one_off_qaly", event_item, unname(ev_n)),
      kind = c("qaly", "cost", if (treatment) "cost", if (once) "cost", if (lost) "qaly",
               if (costly) "cost", rep("other", length(happening))),
      accrual = c(rep("ongoing", 2L + treatment),
                  rep("instant", once + lost + costly + length(happening))),
      description = c("QALYs: the quality of life of each person's state over time",
                      "Costs of care in each person's state",
                      if (treatment) "Each strategy's own costs, such as a drug or a test",
                      if (once) {
                        paste("One-off costs: each strategy's at the start and those of",
                              "arriving in a state")
                      },
                      if (lost) {
                        paste0("QALYs lost to drops in quality of life of some weeks, at the ",
                               "start or on arriving in a state",
                               if (length(p$event_loss)) ", or at the events of step 2")
                      },
                      if (costly) "Costs of the events of step 2, such as a stay in hospital",
                      paste0("Number of times ", happening, " happens per person",
                             recycle0 = TRUE))))
}

# The review of step 8 -------------------------------------------------------------

# The prompts of step 4 on where people can go: nobody dies, and the states
# that nobody reaches, leaves or dies from directly, from the moves the first
# strategy has (`from`, `to`), those of death from other causes included.
.pex_wizard_paths <- function(states, dead, start, from, to) {
  living <- setdiff(states, dead)
  reached <- start
  repeat {
    more <- setdiff(to[from %in% reached], reached)
    if (!length(more)) break
    reached <- c(reached, more)
  }
  prompts <- character(0)
  add <- function(...) prompts <<- c(prompts, paste0(...))
  if (!all(dead %in% reached)) {
    add("Step 4. Nobody dies: no move goes to ", .pex_wizard_and(dead), ", and there is no ",
        "death from other causes (step 3). Check that this is what you meant.")
  }
  lost <- setdiff(living, reached)
  if (length(lost)) {
    add("Step 4. Nobody reaches ", .pex_wizard_and(lost), ": no move goes there from where ",
        "people start or go.")
  }
  here <- intersect(living, reached)
  stuck <- here[!here %in% from]
  if (length(stuck)) {
    add("Step 4. Nobody leaves ", .pex_wizard_and(stuck), ": no move goes out, so the people ",
        "who get there stay until the end.")
  }
  safe <- setdiff(here[!here %in% from[to %in% dead]], stuck)
  if (all(dead %in% reached) && length(safe)) {
    add("Step 4. Nobody in ", .pex_wizard_and(safe), " dies directly: people die only after ",
        "moving to another state, and there is no death from other causes (step 3). Check ",
        "that this is what you meant.")
  }
  prompts
}

# The prompts of steps 5 to 7: a move that a strategy stops or makes more
# common than the first strategy, a strategy that changes nothing, a state
# without a cost of care, and a quality of life below 0 or higher in a worse
# state. `move(s, x, y)` is the size of the move from x to y in strategy s,
# for each of the moves in `pairs` (`from`, `to`); `own(s)` holds what
# strategy s changes beyond the first strategy, each 0 where it changes
# nothing: its own yearly costs, its one-off cost and QALYs at the start,
# and its events that happen again and again (D164); `care` and `u` are the
# yearly costs of care and the qualities of life, named by the living
# states.
.pex_wizard_choices <- function(strategies, pairs, move, own, care, u, changes = "no move") {
  first <- strategies[1L]
  living <- names(u)
  prompts <- character(0)
  add <- function(...) prompts <<- c(prompts, paste0(...))
  for (s in strategies[-1L]) {
    same <- TRUE
    for (k in seq_len(nrow(pairs))) {
      x <- pairs$from[k]
      y <- pairs$to[k]
      m0 <- move(first, x, y)
      m <- move(s, x, y)
      if (m0 > 0 && m == 0) {
        add("Step 5. With ", s, ", nobody moves from ", x, " to ", y, " (a hazard ratio of 0): ",
            "check that this is what you meant.")
      } else if (m > m0 * (1 + .pex_wizard_tol)) {
        add("Step 5. With ", s, ", people move from ", x, " to ", y, " more often than with ",
            first, " (a hazard ratio above 1): check that this is what you meant.")
      }
      if (abs(m - m0) > .pex_wizard_tol * max(m, m0)) same <- FALSE
    }
    if (same && all(own(s) == 0)) {
      add("Step 5. ", s, " changes ", changes, " and costs nothing more than ", first,
          " (step 6), so the two give the same results: check that this is what you meant.")
    }
  }
  free <- living[care[living] == 0]
  if (length(free)) {
    add("Step 6. There is no cost of care in ", .pex_wizard_and(free), ": check that this is ",
        "what you meant (a blank box is 0).")
  }
  for (k in which(u < 0)) {
    add("Step 7. The quality of life in ", living[k], " is below 0, which means that a year in ",
        living[k], " is worse than death: check that this is what you meant.")
  }
  for (k in which(u[-1L] > u[-length(u)])) {
    add("Step 7. The quality of life is higher in ", living[k + 1L], " than in ", living[k],
        ", though the states go from the best health to the worst (step 2): check the order ",
        "of the states or the numbers.")
  }
  prompts
}

# The prompts of steps 4 to 6 on the events that happen again and again
# (D164): an event that happens in no state, a rate ratio that stops an event
# or makes it more common than with the first strategy, and an event without
# a cost or a drop in quality of life.
.pex_wizard_event_prompts <- function(a) {
  happening <- .pex_wizard_happening(a)
  first <- a$strategies[1L]
  ee <- a$event_effects
  prompts <- character(0)
  add <- function(...) prompts <<- c(prompts, paste0(...))
  for (e in setdiff(a$events, happening)) {
    add("Step 4. ", e, " happens in no state, so the model leaves it out: give how often it ",
        "happens in step 4, or remove it from step 2.")
  }
  for (k in seq_len(nrow(ee))) {
    if (ee$rr[k] == 0) {
      add("Step 5. With ", ee$strategy[k], ", ", ee$event[k], " never happens (a rate ratio of ",
          "0): check that this is what you meant.")
    } else if (ee$rr[k] > 1) {
      add("Step 5. With ", ee$strategy[k], ", ", ee$event[k], " happens more often than with ",
          first, " (a rate ratio above 1): check that this is what you meant.")
    }
  }
  counted <- c(names(a$event_costs)[a$event_costs > 0], a$event_drops$event[a$event_drops$drop > 0])
  for (e in setdiff(happening, counted)) {
    add("Step 6. ", e, " has no cost and no drop in quality of life (step 7), so it changes ",
        "neither costs nor QALYs: check that this is what you meant.")
  }
  prompts
}

# The prompts of step 5 on the characteristics of step 3 (D166): one that
# nobody has, one that changes no risk (all its ratios are 1, a blank box
# being 1), and one that everybody has, for whom the numbers of steps 3 and
# 4, those of the people with none of the characteristics, hold for nobody.
.pex_wizard_trait_prompts <- function(a) {
  prompts <- character(0)
  for (t in a$traits) {
    share <- a$trait_shares[[t]]
    ratios <- c(a$trait_effects$hr[a$trait_effects$trait == t],
                a$trait_other[names(a$trait_other) == t],
                a$trait_event_effects$rr[a$trait_event_effects$trait == t])
    prompts <- c(prompts, if (share == 0) {
      paste0("Step 5. Nobody has the characteristic ", t, " (0 of 100), so it changes nothing: ",
             "check the number, or remove it from step 3.")
    } else if (all(ratios == 1)) {
      paste0("Step 5. The characteristic ", t, " changes no risk, as its hazard ratios and rate ",
             "ratios are all 1 (a blank box is 1): give them, or remove it from step 3.")
    } else if (share == 100) {
      paste0("Step 5. Everyone has the characteristic ", t, " (100 of 100), so the numbers of ",
             "steps 3 and 4, which are those of the people with none of the characteristics, ",
             "hold for nobody: check that this is what you meant.")
    })
  }
  prompts
}

# The prompts of steps 5 and 6 on years that change nothing (D167): those of
# the effect of a strategy with no hazard ratio or rate ratio other than 1,
# and those of the yearly costs of a strategy with no yearly cost.
.pex_wizard_duration_prompts <- function(a) {
  effective <- c(a$effects$strategy[a$effects$hr != 1],
                 a$event_effects$strategy[a$event_effects$rr != 1],
                 a$curve_effects$strategy[a$curve_effects$hr != 1])
  ye <- a$effect_years[!(names(a$effect_years) %in% effective)]
  yc <- a$cost_years[!(names(a$cost_years) %in% a$strategy_costs$strategy[
    a$strategy_costs$cost > 0])]
  fades <- names(ye) %in% names(a$effect_fade)
  lasts <- vapply(names(ye), function(s) {
    if (!(s %in% names(a$effect_fade))) return(" years")
    paste0(" years in full and then fades away over ", .pex_wizard_num(a$effect_fade[[s]]),
           " years")
  }, character(1), USE.NAMES = FALSE)
  c(paste0("Step 5. The effect of ", names(ye), " lasts ", vapply(ye, .pex_wizard_num, ""),
           lasts, ", but ", names(ye), " has no hazard ratio or rate ratio other than 1, so the ",
           "years change nothing: check its numbers, or leave the ",
           ifelse(fades, "boxes", "box"), " blank.", recycle0 = TRUE),
    paste0("Step 6. The yearly costs of ", names(yc), " last ", vapply(yc, .pex_wizard_num, ""),
           " years, but ", names(yc), " has no yearly cost, so the years change nothing: check ",
           "the table of yearly costs, or leave the box blank.", recycle0 = TRUE))
}

# Prompts in the order of their steps, those of a step in the order given.
.pex_wizard_by_step <- function(prompts) {
  prompts[order(as.integer(sub("^Step ([0-9]+)\\..*", "\\1", prompts)))]
}

# Each strategy's events per person, without discounting, as ", events per
# person: Fall 4.5, Stay in hospital 0.4", from `count(s, e)`; "" without
# events (D164).
.pex_wizard_events_fact <- function(s, happening, count) {
  if (!length(happening)) return("")
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  paste0("; events per person: ",
         paste(happening, vapply(happening, \(e) one(count(s, e)), ""), collapse = ", "))
}

# What a Markov model built by .pex_wizard_model() implies, from the model,
# its results, the age at the start (NA if not given) and its answers (NULL
# for none, which leaves out what comes from the events that happen again
# and again): `facts`, a sentence for each strategy, undiscounted, and
# `prompts`, each about an answer that is allowed but unusual and naming its
# step, in the order of the steps.
.pex_wizard_review <- function(model, results, age = NA, answers = NULL) {
  st <- model$states
  states <- st$name
  dead <- states[st$dead]
  living <- states[!st$dead]
  strategies <- model$strategies$name
  first <- strategies[1L]
  set <- model$settings
  one <- function(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  end_year <- format(signif(set$n_cycles * set$cycle_length, 4), big.mark = ",")
  alive <- lapply(stats::setNames(strategies, strategies),
                  \(s) 1 - rowSums(results$trace[[s]][, st$dead, drop = FALSE]))
  tidy <- if (!is.null(answers)) .pex_wizard_tidy(answers)
  happening <- if (!is.null(tidy)) .pex_wizard_happening(tidy) else character(0)
  rates <- if (length(happening)) .pex_wizard_event_rates(tidy)
  # The number of times event e happens to a person with strategy s: its
  # yearly rate times the years in each state where it happens. Where the
  # strategy's effect ends (D167), its rate ratio counts only for the years
  # before the end: the share of each cycle before it times the cycle's
  # years in each state, with the model's correction.
  ye <- if (!is.null(tidy)) tidy$effect_years
  yf <- if (!is.null(tidy)) tidy$effect_fade
  ee <- if (!is.null(tidy)) tidy$event_effects
  count <- function(s, e) {
    r <- rates[rates$strategy == s & rates$event == e, ]
    by <- results$by_state[results$by_state$strategy == s, ]
    years <- by$ly_undisc[match(r$state, by$state)]
    rr <- ee$rr[ee$strategy == s & ee$event == e & ee$rr != 1]
    if (!(s %in% names(ye)) || !length(rr)) return(sum(r$rate * years))
    trace <- results$trace[[s]]
    n <- nrow(trace) - 1L
    h <- set$cycle_length
    before <- trace[-(n + 1L), r$state, drop = FALSE]
    after <- trace[-1L, r$state, drop = FALSE]
    w <- .pex_cycle_weights(set$correction, n)
    held <- before * w[, 1L] + after * w[, 2L]
    share <- .pex_wizard_effect_shares(ye[[s]], if (s %in% names(yf)) yf[[s]], h, n)
    early <- colSums(held * share) * h
    ref <- rates[rates$strategy == first & rates$event == e, ]
    base <- ref$rate[match(r$state, ref$state)]
    sum(base * (rr[1L] * early + years - early))
  }

  facts <- vapply(strategies, function(s) {
    row <- results$summary[results$summary$strategy == s, ]
    a <- alive[[s]]
    end <- one(100 * a[length(a)])
    below <- which(a <= 0.5)
    half <- if (length(below)) {
      j <- below[1L]
      t <- set$cycle_length * ((j - 2) + (a[j - 1L] - 0.5) / (a[j - 1L] - a[j]))
      paste0("half of them have died by year ", one(t), ", and ", end,
             "% are alive at the end (year ", end_year, ")")
    } else {
      paste0("more than half are alive at the end (", end, "% at year ", end_year, ")")
    }
    by <- results$by_state[results$by_state$strategy == s, ]
    paste0(s, ": people live ", one(row$ly_undisc), " years on average (",
           one(row$qaly_undisc), " in full health), without discounting; ", half, "; years ",
           paste0("in ", living, " ", one(by$ly_undisc[match(living, by$state)]),
                  collapse = ", "),
           .pex_wizard_events_fact(s, happening, count),
           "; average cost ", formatC(row$cost_undisc, format = "f", digits = 0, big.mark = ","),
           " ", set$currency, ".")
  }, character(1), USE.NAMES = FALSE)

  # The formulas evaluated in the model's sandbox, without death from other
  # causes, which is the same in every strategy, at a time in the state: in
  # its first year (0) or after it (1), where moves differ (D165).
  # The calculations other than q_other are evaluated at the start (time 0),
  # in the order of the model, such as the share of a cycle before the end of
  # an effect (D167).
  env <- list2env(c(as.list(stats::setNames(model$parameters$value, model$parameters$name)),
                    list(q_other = 0, time = 0, cycle = 1)), parent = .pex_sandbox())
  tb <- model$tables
  for (tn in unique(tb$name)) {
    assign(tn, .pex_table(tb$x[tb$name == tn], tb$y[tb$name == tn], tn,
                          by = tb$by[tb$name == tn]), envir = env)
  }
  cl <- model$calculations
  calc <- if (!is.null(cl)) which(cl$name != "q_other") else integer(0)
  calc_expr <- lapply(cl$expression[calc], \(x) .pex_parse(x, "Review"))
  value <- function(expr, cycle_length, time_in_state = 0) {
    assign("cycle_length", cycle_length, envir = env)
    assign("time_in_state", time_in_state, envir = env)
    for (k in seq_along(calc)) {
      assign(cl$name[calc[k]], .pex_eval(calc_expr[[k]], env, 1L, "Review"), envir = env)
    }
    .pex_eval(.pex_parse(expr, "Review"), env, 1L, "Review")
  }
  psm <- model$type == "psm"
  tr <- if (!psm) model$transitions else data.frame(strategy = character(0), from = character(0),
                                                     to = character(0), expression = character(0))
  applies <- function(x, s) is.na(x$strategy) | x$strategy == s
  move_at <- function(s, from, to, time_in_state) {
    k <- which(applies(tr, s) & tr$from == from & tr$to == to)
    if (length(k)) value(tr$expression[k[1L]], set$cycle_length, time_in_state) else 0
  }
  # The larger of a move's sizes in the first year in its state and after it.
  move <- function(s, from, to) max(move_at(s, from, to, 0), move_at(s, from, to, 1))
  sv <- model$state_values
  yearly <- function(s, state, what) {
    k <- which(applies(sv, s) & sv$state == state & sv$value == what)
    sum(vapply(sv$expression[k], value, numeric(1), cycle_length = 1))
  }
  out <- tr[applies(tr, first) & tr$from != tr$to, ]
  pairs <- unique(tr[tr$from != tr$to & tr$from %in% living, c("from", "to")])

  prompts <- character(0)
  add <- function(...) prompts <<- c(prompts, paste0(...))
  if (length(strategies) == 1L) {
    add("Step 1. There is only one strategy, so the model compares nothing: add the option ",
        "you want to compare it with.")
  }
  ends <- vapply(alive, \(a) a[length(a)], numeric(1))
  par <- stats::setNames(model$parameters$value, model$parameters$name)
  lifetime <- !is.na(age) && set$n_cycles * set$cycle_length >=
    .pex_wizard_max_age - age - set$cycle_length / 2
  if (max(ends) > 0.05) {
    add("Step 3. With ", strategies[which.max(ends)], ", ", one(100 * max(ends)), "% of the ",
        "people are alive at the end",
        if (lifetime) {
          paste(", at age", .pex_wizard_max_age, "or older: check death from other causes",
                "(step 3) and the moves to death (step 4).")
        } else {
          paste(": a longer time horizon, such as their lifetime, would show all the",
                "differences between the strategies.")
        })
  }
  if (!psm) {
    prompts <- c(prompts, .pex_wizard_paths(states, dead, states[st$initial > 0], out$from,
                                            out$to))
  }
  # A partitioned survival model's curves (D195), each strategy's evaluated
  # at the end of every cycle: the first time that one rises above the curve
  # of the next state, which the model then lowers it to; and the hazard
  # ratios that stop a curve or make it fall faster than the first
  # strategy's.
  ch <- if (psm && !is.null(tidy)) tidy$curve_effects else NULL
  if (psm) {
    cv <- model$curves
    times <- set$cycle_length * seq_len(set$n_cycles)
    # The calculations at time 0, then each curve at the end of every cycle.
    value("0", set$cycle_length)
    assign("time", times, envir = env)
    for (s in strategies) {
      curve <- vapply(living, function(x) {
        expr <- .pex_parse(cv$expression[cv$strategy == s & cv$state == x], "Review")
        .pex_eval(expr, env, length(times), "Review")
      }, numeric(length(times)))
      curve <- matrix(curve, ncol = length(living))
      for (k in seq_len(length(living) - 1L)) {
        above <- which(curve[, k] > curve[, k + 1L] + 1e-9)
        if (length(above)) {
          add(if (s == first) "Step 4" else "Step 5", ". With ", s, ", the survival curve of ",
              living[k], " rises above that of ", living[k + 1L], " from year ",
              one(times[above[1L]]), ": the model lowers it to that curve, so that nobody is ",
              "in ", living[k + 1L], " then. Check the numbers of step 4",
              if (s != first) " and the hazard ratios of step 5", ".")
        }
      }
    }
    assign("time", 0, envir = env)
  }
  for (k in seq_len(NROW(ch))) {
    leave <- .pex_wizard_curves(tidy)$leave[match(ch$state[k], living)]
    if (ch$hr[k] == 0) {
      add("Step 5. With ", ch$strategy[k], ", the hazard ratio for ", leave, " is 0, so that ",
          "curve never falls: check that this is what you meant.")
    } else if (ch$hr[k] > 1) {
      add("Step 5. With ", ch$strategy[k], ", the hazard ratio for ", leave, " is above 1, so ",
          "it comes sooner than with ", first, ": check that this is what you meant.")
    }
  }
  # Death from other causes comes first and grows with age, so the people who
  # leave a state in every cycle include at least the first cycle's deaths.
  q_first <- if ("p_other_death" %in% names(par)) {
    value("rescale_prob(p_other_death, 1, cycle_length)", set$cycle_length)
  } else if (any(cl$name == "q_other")) {
    value(cl$expression[cl$name == "q_other"], set$cycle_length)
  } else {
    0
  }
  for (x in if (!psm) living) {
    to <- pairs$to[pairs$from == x]
    leave <- vapply(c(0, 1), function(t) {
      q_first + (1 - q_first) * max(vapply(strategies, function(s) {
        sum(vapply(to, \(y) move_at(s, x, y, t), numeric(1)))
      }, numeric(1)))
    }, numeric(1))
    if (max(leave) >= 0.5) {
      add("Step 4. Half or more of the people in ", x, " leave it in each cycle",
          if (leave[1L] > leave[2L]) " of their first year there", " (",
          formatC(100 * max(leave), format = "f", digits = 0), " of 100): with shorter cycles ",
          "(step 3), the model also counts the people who move twice in what is now one cycle.")
    }
  }
  sv0 <- model$start_values
  at_start <- function(s, what) {
    k <- which(applies(sv0, s) & sv0$value == what)
    sum(vapply(sv0$expression[k], value, numeric(1), cycle_length = 1))
  }
  # A strategy's events change its utilities (their drops) and its costs of
  # category events.
  own <- function(s) {
    differ <- \(what) vapply(living, \(x) yearly(s, x, what) - yearly(first, x, what), numeric(1))
    c(differ("treatment"), differ("events"), differ("utility"),
      at_start(s, "one_off") - at_start(first, "one_off"),
      at_start(s, "qaly") - at_start(first, "qaly"), ch$hr[ch$strategy == s] - 1)
  }
  prompts <- c(prompts, .pex_wizard_choices(
    strategies, pairs, move, own, care = vapply(living, \(x) yearly(first, x, "care"), numeric(1)),
    u = vapply(living, \(x) yearly(first, x, "utility"), numeric(1)),
    changes = if (psm) "no survival curve" else "no move"),
    if (!is.null(tidy)) c(.pex_wizard_event_prompts(tidy), .pex_wizard_duration_prompts(tidy)))
  list(facts = facts, prompts = .pex_wizard_by_step(prompts))
}

# What a simulation built by .pex_wizard_model() implies, from its answers and
# the results of a run of its first people (NULL on the website until its
# simulation engine is installed, D146, D181): `facts`, a sentence for each
# strategy, `note`, where the facts come from, and `prompts`, as
# .pex_wizard_review()'s, with a check of chance in place of the cycles'
# (D162). `engine`, the website's simulation engine (.pex_web_engine_info()),
# if it has one, is kept with no results for the button that installs it.
.pex_wizard_review_sim <- function(answers, results = NULL, engine = NULL) {
  a <- .pex_wizard_tidy(answers)
  states <- a$states
  living <- .pex_wizard_living(a)
  dead <- states[length(states)]
  strategies <- a$strategies
  first <- strategies[1L]
  happening <- .pex_wizard_happening(a)
  other <- !.pex_wizard_none(a$other_death)
  lifetime <- identical(a$horizon, "lifetime")
  people <- a$patients
  one <- function(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  num <- .pex_wizard_num

  # Each move's yearly rate in each strategy, as the model's calculations and
  # reactions make it, after the first year in its state (`base`) and in it
  # (`base_first`, the same where the state is not followed, D165): the rate
  # of leaving the state, shared in proportion to the numbers, 0 for a number
  # of 0.
  mv <- .pex_wizard_up(a)
  rates <- function(n) {
    total <- vapply(mv$from, \(x) sum(n[mv$from == x]), numeric(1)) / 100
    ifelse(n > 0, -log1p(-total) * n / 100 / total, 0)
  }
  base <- rates(mv$number)
  base_first <- rates(ifelse(is.na(mv$first), mv$number, mv$first))
  ef <- a$effects
  move_in <- function(b, s, x, y) {
    k <- which(mv$from == x & mv$to == y)
    if (!length(k)) return(0)
    hr <- ef$hr[ef$strategy == s & ef$from == x & ef$to == y]
    b[k] * if (length(hr)) hr[1L] else 1
  }
  move <- function(s, x, y) max(move_in(base_first, s, x, y), move_in(base, s, x, y))

  if (is.null(results)) {
    facts <- vapply(strategies, function(s) {
      leave <- function(b) {
        vapply(living, function(x) {
          sum(vapply(mv$to[mv$from == x], \(y) move_in(b, s, x, y), numeric(1)))
        }, numeric(1))
      }
      r1 <- leave(base_first)
      r2 <- leave(base)
      stay <- living[r2 > 0]
      once <- living[r1 > 0 & r2 == 0]
      if (!length(stay) && !length(once)) {
        return(paste0(s, ": nobody leaves ", a$start, ", where everyone starts."))
      }
      # The average stay, at rate r1 in the first year in a state and r2 after it.
      years <- ifelse(r1 == r2, 1 / r2, ifelse(r1 > 0, -expm1(-r1) / r1, 1) + exp(-r1) / r2)
      paste0(s, ": ", paste(c(
        if (length(stay)) {
          paste0("on average, a stay lasts ",
                 .pex_wizard_and(paste0(one(years[stay]), " years in ", stay)))
        },
        paste0(one(-100 * expm1(-r1[once])), "% of the people in ", once, " leave it in their ",
               "first year there, and the others stay", recycle0 = TRUE)), collapse = "; "),
        if (s %in% names(a$effect_years) && any(ef$strategy == s & ef$hr != 1)) {
          fade <- if (s %in% names(a$effect_fade)) a$effect_fade[[s]]
          paste0(", at its rates while its effect lasts", if (length(fade)) " in full",
                 " (the first ", .pex_wizard_num(a$effect_years[[s]]), " years",
                 if (length(fade)) {
                   paste0(", after which it fades away over ", .pex_wizard_num(fade), " years")
                 }, ")")
        },
        if (length(a$traits)) ", for people with none of the characteristics",
        if (other) ", not counting death from other causes", ".")
    }, character(1), USE.NAMES = FALSE)
    note <- if (is.null(engine)) {
      paste("The website does not run simulations: after Create, Run simulation (in the",
            "Status panel) gives the files and the steps to run this one in R on your",
            "computer.")
    } else {
      paste0("These come from your answers alone. Run it in your browser to check the ",
             "results: the first run of a visit downloads the simulation engine, about ",
             engine$size, ".")
    }
  } else {
    run <- results$model$settings$patients
    dies <- paste0("to_", .pex_wizard_key(states, "state")[length(states)])
    share <- function(s, event) {
      ev <- results$events
      sum(ev$per_patient[ev$strategy == s & ev$event == event])
    }
    # The model counts each event that happens again and again in an outcome
    # of its own, the only ones of kind "other", in the order of the events.
    oc <- results$model$outcomes
    n_var <- stats::setNames(oc$variable[oc$kind == "other"], happening)
    count <- function(s, e) {
      out <- results$outcomes
      out$value_undisc[out$strategy == s & out$variable == n_var[[e]]]
    }
    facts <- vapply(strategies, function(s) {
      row <- results$summary[results$summary$strategy == s, ]
      paste0(s, ": people live ", one(row$ly_undisc), " years on average (",
             one(row$qaly_undisc), " in full health), without discounting; ",
             one(100 * share(s, dies)),
             if (other) {
               paste0("% die of the disease, ", one(100 * share(s, "other_death")),
                      "% of other causes and ")
             } else {
               "% die and "
             },
             one(100 * share(s, "horizon_end")), "% are alive at the end (",
             if (lifetime) paste("age", .pex_wizard_max_age) else paste("year", num(a$horizon)),
             ")", .pex_wizard_events_fact(s, happening, count), "; average cost ",
             formatC(row$cost_undisc, format = "f", digits = 0, big.mark = ","), " ",
             trimws(a$currency), ".")
    }, character(1), USE.NAMES = FALSE)
    note <- paste0("These numbers come from a simulation of ",
                   if (run < people) paste0("the first ", num(run), " of "), "the ",
                   num(people), " people of step 3; after Create, press Run simulation (in ",
                   "the Status panel) ", if (run < people) "to simulate them all." else
                     "for the full results.")
  }

  prompts <- character(0)
  add <- function(...) prompts <<- c(prompts, paste0(...))
  if (length(strategies) == 1L) {
    add("Step 1. There is only one strategy, so the model compares nothing: add the option ",
        "you want to compare it with.")
  }
  if (!is.null(results)) {
    ends <- vapply(strategies, \(s) share(s, "horizon_end"), numeric(1))
    if (max(ends) > 0.05) {
      add("Step 3. With ", strategies[which.max(ends)], ", ", one(100 * max(ends)), "% of the ",
          "people are alive at the end",
          if (lifetime) {
            paste0(", at age ", .pex_wizard_max_age, ": check death from other causes (step ",
                   "3) and the moves to death (step 4).")
          } else {
            paste(": a longer time horizon, such as their lifetime, would show all the",
                  "differences between the strategies.")
          })
    }
    # The standard error of a difference in QALYs with the people of step 3,
    # from that of the run, which falls with the square root of their number.
    mc <- results$mc_se[results$mc_se$measure == "qaly", ]
    for (s in strategies[-1L]) {
      d <- mc$difference[mc$strategy == s]
      se <- mc$se_difference[mc$strategy == s] * sqrt(run / people)
      if (is.finite(se) && se > 0 && abs(d) < 2 * se) {
        add("Step 3. With ", num(people), " people, the difference in QALYs between ", s,
            " and ", first, " (", num(signif(d, 3)), ") is less than twice its standard error (",
            num(signif(se, 3)), "), so chance alone could explain it: simulate more people.")
      }
    }
  }
  prompts <- c(prompts, .pex_wizard_paths(states, dead, a$start, c(mv$from, if (other) living),
                                          c(mv$to, if (other) rep(dead, length(living)))))
  care <- stats::setNames(rep(0, length(living)), living)
  care[names(a$state_costs)] <- a$state_costs
  gc <- a$strategy_costs
  cost <- function(s, x) sum(gc$cost[gc$strategy == s & gc$state == x])
  d0 <- a$start_drops
  at_start <- function(s) {
    c(sum(a$start_costs[names(a$start_costs) == s]), sum((d0$drop * d0$weeks)[d0$strategy == s]))
  }
  # The rate ratios of the events with a cost or a drop in quality of life;
  # the others change neither costs nor QALYs.
  de <- a$event_drops
  counted <- intersect(happening, c(names(a$event_costs)[a$event_costs > 0], de$event[de$drop > 0]))
  ee <- a$event_effects
  ratio <- function(s, e) {
    r <- ee$rr[ee$strategy == s & ee$event == e]
    if (length(r)) r[1L] else 1
  }
  own <- function(s) {
    c(vapply(living, \(x) cost(s, x) - cost(first, x), numeric(1)), at_start(s) - at_start(first),
      vapply(counted, \(e) ratio(s, e) - ratio(first, e), numeric(1)))
  }
  # The qualities of life net of the first strategy's yearly losses to its
  # events, as a Markov model's utilities are.
  r <- .pex_wizard_event_rates(a)
  r <- r[r$strategy == first & r$event %in% de$event[de$drop > 0], , drop = FALSE]
  r$loss <- r$rate * (de$drop * de$weeks)[match(r$event, de$event)] * 7 / 365.25
  u <- a$utilities[living] - vapply(living, \(x) sum(r$loss[r$state == x]), numeric(1))
  prompts <- c(prompts, .pex_wizard_choices(strategies, mv[c("from", "to")], move, own, care, u),
               .pex_wizard_event_prompts(a), .pex_wizard_trait_prompts(a),
               .pex_wizard_duration_prompts(a))
  c(list(facts = facts, note = note, prompts = .pex_wizard_by_step(prompts)),
    if (is.null(results) && !is.null(engine)) list(engine = engine))
}

# The number of people step 8 simulates: those of step 3 up to
# .pex_wizard_review_people and, with events that happen again and again, so
# few that they draw about .pex_wizard_review_events of them at most, as if
# each person stayed for the whole time horizon in the state that draws the
# most, with the average person's characteristics (D166), but at least
# .pex_wizard_review_min people (D164).
.pex_wizard_review_patients <- function(a) {
  web <- isTRUE(getOption("pexeasy.web"))
  n <- min(a$patients, if (web) .pex_wizard_web_review_people else .pex_wizard_review_people)
  r <- .pex_wizard_event_rates(a, "average")
  if (nrow(r)) {
    years <- if (identical(a$horizon, "lifetime")) .pex_wizard_max_age - a$age else a$horizon
    drawn <- stats::aggregate(rate ~ event + state, data = r, FUN = max)
    most <- max(tapply(drawn$rate, drawn$state, sum))
    n <- min(n, max(.pex_wizard_review_min,
                    floor(.pex_wizard_review_events / (length(a$strategies) * years * most))))
  }
  as.integer(n)
}

# The model of the answers, run and reviewed, or the message that stops it. A
# simulation runs with the people of .pex_wizard_review_patients(), and on
# the website only once its simulation engine is installed (D146, D181);
# `engine` is the website's engine, if it has one.
.pex_wizard_try <- function(answers, engine = NULL) {
  tryCatch({
    model <- .pex_wizard_model(answers)
    a <- .pex_wizard_tidy(answers)
    review <- if (model$type == "des") {
      results <- NULL
      if (!isTRUE(getOption("pexeasy.web")) || isTRUE(getOption("pexeasy.web_engine"))) {
        run <- model
        run$settings$patients <- .pex_wizard_review_patients(a)
        results <- pex_run(run)
      }
      .pex_wizard_review_sim(a, results, engine)
    } else if (model$type == "decision_tree") {
      .pex_wizard_tree_review(model, pex_run(model), a)
    } else {
      .pex_wizard_review(model, pex_run(model), if (.pex_wizard_none(a$age)) NA else a$age, a)
    }
    c(review, list(model = model))
  }, error = function(e) list(error = conditionMessage(e)))
}

# The dialog ---------------------------------------------------------------------

# The answers of the dialog, read through `get(id)`: boxes left blank are left
# out of the tables, and a box whose text is not a number gives NaN.
.pex_wizard_answers <- function(get) {
  number <- function(x) {
    if (is.null(x) || length(x) != 1L) return(NULL)
    if (is.character(x)) {
      x <- .pex_as_number(x)
      return(if (is.na(x)) NaN else x)
    }
    if (is.na(x) && !is.nan(x)) NULL else as.numeric(x)
  }
  required <- function(x) {
    x <- number(x)
    if (is.null(x)) NaN else x
  }
  text <- function(x) if (is.character(x) && length(x) == 1L) x else NA_character_
  # The rows of a table whose boxes are not blank, with their numbers.
  filled <- function(rows, prefix, column) {
    values <- lapply(seq_len(nrow(rows)), function(i) {
      number(get(do.call(.pex_wizard_id, c(prefix, unname(as.list(rows[i, ]))))))
    })
    keep <- !vapply(values, is.null, logical(1))
    rows <- rows[keep, , drop = FALSE]
    rows[[column]] <- as.numeric(unlist(values[keep]))
    rownames(rows) <- NULL
    rows
  }
  named <- function(prefix, living) {
    values <- lapply(living, \(x) number(get(.pex_wizard_id(prefix, x))))
    keep <- !vapply(values, is.null, logical(1))
    if (!any(keep)) return(NULL)
    stats::setNames(as.numeric(unlist(values[keep])), living[keep])
  }
  # The drops of a table's rows whose two boxes are not both blank, a blank
  # box being 0.
  drops <- function(rows, column, prefix_drop, prefix_weeks) {
    drop <- lapply(rows, \(x) number(get(.pex_wizard_id(prefix_drop, x))))
    weeks <- lapply(rows, \(x) number(get(.pex_wizard_id(prefix_weeks, x))))
    keep <- !(vapply(drop, is.null, logical(1)) & vapply(weeks, is.null, logical(1)))
    zero <- \(v) vapply(v, \(x) if (is.null(x)) 0 else x, numeric(1))
    stats::setNames(data.frame(rows[keep], zero(drop[keep]), zero(weeks[keep])),
                    c(column, "drop", "weeks"))
  }
  strategies <- .pex_lines(get("wz_strategies"))
  others <- strategies[-1L]
  states <- .pex_lines(get("wz_states"))
  living <- states[-length(states)]
  sim <- identical(get("wz_type"), "des")
  # A partitioned survival model has survival curves in place of moves, and
  # no death from other causes, which its curve of overall survival counts
  # (D195).
  psm <- identical(get("wz_type"), "psm")
  # A decision tree has branches in place of states, and no time (D202): its
  # boxes are the chances of the branches but the last of each point, the
  # costs of the strategies and branches and the QALYs of the ends.
  tree <- identical(get("wz_structure"), "tree")
  nodes <- .pex_wizard_tree_nodes(if (tree) get("wz_branches"))
  boxed <- .pex_wizard_tree_boxed(nodes)
  from <- rep(living, each = length(states))
  to <- rep(states, times = length(living))
  pairs <- data.frame(from = from[from != to], to = to[from != to])
  if (psm) pairs <- pairs[0L, , drop = FALSE]
  box <- function(id) {
    x <- number(get(id))
    if (is.null(x)) NA_real_ else x
  }
  moves <- filled(pairs, "wz_mv", "number")
  first_year <- filled(pairs, "wz_fy", "number")
  up <- .pex_wizard_up(list(states = states, moves = moves, first_year = first_year))
  effects <- filled(data.frame(strategy = rep(others, times = nrow(up)),
                               from = rep(up$from, each = length(others)),
                               to = rep(up$to, each = length(others))), "wz_hr", "hr")
  strategy_costs <- filled(data.frame(strategy = rep(strategies, each = length(living)),
                                      state = rep(living, times = length(strategies))),
                           "wz_sc", "cost")
  # Only the rows that steps 6 and 7 show: the states that people arrive in.
  other <- isTRUE(get("wz_other")) && !psm
  # A country's life table used itself, for death from other causes or as a
  # partitioned survival model's lowest risk of death (D237).
  life_table <- if ((other && isTRUE(get("wz_lt_use"))) || (psm && isTRUE(get("wz_floor")))) {
    lt_country <- text(get("wz_lt_country"))
    lt_sex <- text(get("wz_lt_sex"))
    list(country = if (is.na(lt_country)) "" else lt_country,
         sex = if (is.na(lt_sex)) "both" else lt_sex, share = box("wz_lt_share"))
  }
  dead <- states[length(states)]
  reached <- states[states %in% c(up$to, if (other || psm) dead)]
  # Only the events that happen in some state (step 4) have boxes in steps 5
  # to 7.
  events <- .pex_lines(get("wz_events"))
  event_rates <- filled(data.frame(event = rep(events, each = length(living)),
                                   state = rep(living, times = length(events))), "wz_ev", "rate")
  happening <- .pex_wizard_happening(list(events = events, event_rates = event_rates))
  age <- number(get("wz_age"))
  age_sd <- if (sim) number(get("wz_age_sd"))
  # The characteristics of step 3, in a simulation alone (D166), whose boxes
  # in step 5 are those of the moves that happen, of death from other causes
  # and of the events that happen.
  traits <- if (sim) .pex_lines(get("wz_traits")) else character(0)
  name <- text(get("wz_name"))
  currency <- text(get("wz_currency"))
  list(
    name = if (is.na(name)) "" else name,
    strategies = strategies,
    states = states,
    start = text(get("wz_start")),
    events = events,
    type = if (tree) "decision_tree" else if (sim) "des" else if (psm) "psm" else "markov",
    branches = if (tree) text(get("wz_branches")),
    chances = if (tree) {
      filled(data.frame(strategy = rep(strategies, each = length(boxed)),
                        node = rep(boxed, times = length(strategies))), "wz_tp", "number")
    },
    branch_costs = if (tree) named("wz_tc", nodes$name),
    leaf_qalys = if (tree) named("wz_tq", .pex_wizard_tree_leaves(nodes)),
    age = if (is.null(age)) NA else age,
    age_sd = if (is.null(age_sd)) NA else age_sd,
    other_death = if (other && !is.null(life_table)) {
      .pex_wizard_table_risk(life_table, if (is.null(age)) NA else age)
    } else if (other) required(get("wz_other_death")) else NA,
    life_table = life_table,
    other_doubling = if (other) {
      doubling <- number(get("wz_other_doubling"))
      if (is.null(doubling)) .pex_wizard_doubling else doubling
    } else NA,
    horizon = if (identical(get("wz_horizon_kind"), "lifetime")) "lifetime" else
      required(get("wz_horizon")),
    cycle = text(get("wz_cycle")),
    patients = if (sim) required(get("wz_patients")) else NA,
    moves = moves,
    first_year = first_year,
    event_rates = event_rates,
    effects = effects,
    event_effects = filled(data.frame(strategy = rep(others, times = length(happening)),
                                      event = rep(happening, each = length(others))),
                           "wz_rr", "rr"),
    traits = traits,
    trait_shares = named("wz_ts", traits),
    trait_effects = filled(data.frame(trait = rep(traits, times = nrow(up)),
                                      from = rep(up$from, each = length(traits)),
                                      to = rep(up$to, each = length(traits))), "wz_th", "hr"),
    trait_other = if (other) named("wz_to", traits),
    trait_event_effects = filled(data.frame(trait = rep(traits, times = length(happening)),
                                            event = rep(happening, each = length(traits))),
                                 "wz_tr", "rr"),
    curve_years = if (psm) c(box("wz_ct1"), box("wz_ct2")),
    curves = if (psm) {
      data.frame(state = living,
                 first = vapply(living, \(x) box(.pex_wizard_id("wz_cs1", x)), numeric(1)),
                 second = vapply(living, \(x) box(.pex_wizard_id("wz_cs2", x)), numeric(1)),
                 row.names = NULL)
    },
    curve_effects = if (psm) {
      filled(data.frame(strategy = rep(others, times = length(living)),
                        state = rep(living, each = length(others))), "wz_chr", "hr")
    },
    effect_years = named("wz_ye", others),
    effect_fade = if (!psm) named("wz_yf", others),
    state_costs = named("wz_c", living),
    strategy_costs = strategy_costs,
    cost_years = named("wz_yc", strategies),
    start_costs = named("wz_c0", strategies),
    arrival_costs = named("wz_ca", reached),
    event_costs = named("wz_ce", happening),
    utilities = named("wz_u", living),
    start_drops = drops(strategies, "strategy", "wz_d0", "wz_w0"),
    arrival_drops = drops(setdiff(reached, dead), "state", "wz_da", "wz_wa"),
    event_drops = drops(happening, "event", "wz_de", "wz_we"),
    currency = if (is.na(currency)) "" else trimws(currency),
    discount = required(get("wz_discount")),
    wtp = required(get("wz_wtp")),
    ranges = {
      ranges <- number(get("wz_ranges"))
      if (is.null(ranges)) 0 else ranges
    })
}

# A number box with its question as its accessible name. The class gives it
# the binding of pex-app.js, which reports text that is not a number, where
# Shiny's own binding would report a blank box.
.pex_wizard_number <- function(id, value, label) {
  shiny::tags$input(id = id, type = "number", class = "form-control pex-wz-number",
                    value = value, step = "any", "aria-label" = label)
}

# A number box with its question above it.
.pex_wizard_field <- function(id, value, label, width = "14rem") {
  shiny::div(class = "form-group shiny-input-container", style = paste0("width: ", width, ";"),
             shiny::tags$label(class = "control-label", `for` = id, label),
             .pex_wizard_number(id, value, label))
}

# The value to show again in a box: the number it holds, or none.
.pex_wizard_value <- function(x) if (.pex_wizard_finite(x)) x else NULL

# A table of number boxes, a row for each of `rows` and a column for each of
# `cols`; `box(i, j)` gives the content of a cell.
.pex_wizard_table <- function(caption, rows, cols, box) {
  shiny::tags$table(
    class = "table table-sm pex-wizard-table",
    shiny::tags$caption(caption),
    shiny::tags$thead(shiny::tags$tr(shiny::tags$td(),
                                     lapply(cols, \(x) shiny::tags$th(scope = "col", x)))),
    shiny::tags$tbody(lapply(seq_along(rows), function(i) {
      shiny::tags$tr(shiny::tags$th(scope = "row", rows[i]),
                     lapply(seq_along(cols), \(j) shiny::tags$td(box(i, j))))
    })))
}

# Step 4: of 100 people in each living state, how many are in each other
# state a year later; in a section that opens on a click (open when it holds
# numbers), the same for those who have just arrived there, where the first
# year differs (D165); and how many times a year each event of step 2
# happens to a person in each living state (D164).
.pex_wizard_moves_ui <- function(a, get) {
  if (identical(a$type, "decision_tree")) return(.pex_wizard_tree_chances_ui(a, get))
  if (identical(a$type, "psm")) return(.pex_wizard_curves_ui(a, get))
  states <- a$states
  living <- .pex_wizard_living(a)
  dead <- states[length(states)]
  other <- !.pex_wizard_none(a$other_death)
  events <- a$events
  where <- function(to) {
    if (to == dead) paste0("have died", if (other) " of the disease", " (", to, ")") else
      paste0("are in ", to)
  }
  moves <- .pex_wizard_table(
    paste0("Of 100 people in the state of a row at the start of a year, how many are in the ",
           "state of a column a year later? A blank box is 0, and the people not counted stay ",
           "where they are.", if (other) paste(
             " Count only the deaths from the disease: the model adds the deaths from other",
             "causes of step 3.")),
    living, states,
    function(i, j) {
      from <- living[i]
      to <- states[j]
      if (from == to) return(shiny::span(class = "text-muted", "the rest stay"))
      id <- .pex_wizard_id("wz_mv", from, to)
      .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
        "Of 100 people in ", from, " at the start of a year, how many ", where(to),
        " a year later?"))
    })
  first_year <- shiny::tags$details(
    open = if (nrow(a$first_year)) NA,
    shiny::tags$summary("Moves that differ in the first year in a state (optional)"),
    .pex_wizard_table(
      paste("Of 100 people who have just arrived in the state of a row (or start there), how",
            "many are in the state of a column a year later? Fill in only the moves that differ",
            "in the first year, such as death soon after a stroke or an operation. A blank box",
            "is the same as in the table above, which then holds for the years after the first;",
            "0 means that nobody makes the move in the first year."),
      living, states,
      function(i, j) {
        from <- living[i]
        to <- states[j]
        if (from == to) return(shiny::span(class = "text-muted", "the rest stay"))
        id <- .pex_wizard_id("wz_fy", from, to)
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "Of 100 people who have just arrived in ", from, if (from == a$start) " (or start there)",
          ", how many ", where(to), " a year later?"))
      }))
  shiny::tagList(moves, first_year, .pex_wizard_events_ui(a, get))
}

# Step 4 of a partitioned survival model (D195): how many of 100 people with
# the first strategy are still in each survival curve at the two times of
# the step, and the events of step 2.
.pex_wizard_curves_ui <- function(a, get) {
  cv <- .pex_wizard_curves(a)
  first <- a$strategies[1L]
  when <- c("first", "second")
  shiny::tagList(
    .pex_wizard_table(
      paste0("Of 100 people with ", first, " at the start, how many are still in each curve at ",
             "the first and at the second time? A curve counts the people alive in its state or ",
             "a better one; the last counts all the people alive (overall survival). A blank ",
             "box at the second time gives an exponential curve through the first number."),
      paste("Still", cv$still), c("At the first time", "At the second time"),
      function(i, j) {
        id <- .pex_wizard_id(c("wz_cs1", "wz_cs2")[j], cv$state[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "Of 100 people with ", first, ", how many are still ", cv$still[i], " at the ",
          when[j], " time?"))
      }),
    .pex_wizard_events_ui(a, get))
}

# Step 4's table of how many times a year each event of step 2 happens to a
# person in each living state (D164), or NULL without events.
.pex_wizard_events_ui <- function(a, get) {
  events <- a$events
  living <- .pex_wizard_living(a)
  if (!length(events)) return(NULL)
  .pex_wizard_table(
    paste0("How many times a year, on average, does each event happen to a person in each ",
           "living state? A blank box is 0: it does not happen there. The deaths that an event ",
           "causes ", if (a$type == "psm") "count in the survival curves" else
             "go in the moves to death", " above.",
           if (a$type == "des") {
             paste0(" A simulation takes at most ", .pex_wizard_max_rate, " times a year.")
           }),
    events, living,
    function(i, j) {
      id <- .pex_wizard_id("wz_ev", events[i], living[j])
      .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
        "How many times a year, on average, does ", events[i], " happen to a person in ",
        living[j], "?"))
    })
}

# Step 5: each strategy's hazard ratio for each move of step 4, its rate
# ratio for each event that happens (D164) and for how many years from the
# start they hold (D167); then, in a simulation, the characteristics of step
# 3 (D166).
.pex_wizard_effects_ui <- function(a, get) {
  if (identical(a$type, "decision_tree")) {
    return(shiny::p("Step 4 gave the chances of each strategy, so a decision tree has nothing to",
                    "add here."))
  }
  first <- a$strategies[1L]
  others <- a$strategies[-1L]
  mv <- .pex_wizard_up(a)
  happening <- .pex_wizard_happening(a)
  traits <- if (a$type == "des") a$traits else character(0)
  psm <- identical(a$type, "psm")
  cv <- if (psm) .pex_wizard_curves(a)
  done <- if (length(traits)) "." else ": choose Next."
  strategies <- if (!length(others)) {
    shiny::p(paste0("There is only one strategy, so there is nothing to compare", done))
  } else if (!psm && !nrow(mv) && !length(happening)) {
    shiny::p(paste0("Step 4 has no moves, so a strategy cannot change any", done))
  } else {
    shiny::tagList(
      # A partitioned survival model's hazard ratios of its curves (D195).
      if (psm) {
        .pex_wizard_table(
          paste0("The hazard ratio of each strategy against ", first, " for each survival ",
                 "curve, as trials report it, such as that of progression or death for ",
                 "progression-free survival: below 1 people stay in the curve longer than with ",
                 first, ", above 1 they leave it sooner. A blank box is 1, no change."),
          paste0(toupper(substring(cv$leave, 1L, 1L)), substring(cv$leave, 2L)), others,
          function(i, j) {
            id <- .pex_wizard_id("wz_chr", others[j], cv$state[i])
            .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
              "Hazard ratio of ", others[j], " against ", first, " for ", cv$leave[i]))
          })
      },
      if (nrow(mv)) {
        .pex_wizard_table(
          paste0("The hazard ratio of each strategy against ", first, " for each move, as ",
                 "trials report it: below 1 the move is rarer than with ", first, ", above 1 ",
                 "more common. A blank box is 1, no change."),
          paste(mv$from, "to", mv$to), others,
          function(i, j) {
            id <- .pex_wizard_id("wz_hr", others[j], mv$from[i], mv$to[i])
            .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
              "Hazard ratio of ", others[j], " against ", first, " for moving from ",
              mv$from[i], " to ", mv$to[i]))
          })
      },
      if (length(happening)) {
        .pex_wizard_table(
          paste0("The rate ratio of each strategy against ", first, " for each event, as ",
                 "trials report it, the same in every state: below 1 the event is rarer than ",
                 "with ", first, ", above 1 more common. A blank box is 1, no change."),
          happening, others,
          function(i, j) {
            id <- .pex_wizard_id("wz_rr", others[j], happening[i])
            .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
              "Rate ratio of ", others[j], " against ", first, " for ", happening[i]))
          })
      },
      if (psm) {
        .pex_wizard_table(
          paste0("For how many years from the start each strategy's hazard ratios and rate ",
                 "ratios hold: after that, its people have the risks of the people of ", first,
                 ", as when a treatment stops or its effect wanes. A blank box is the whole ",
                 "time."),
          others, "Years its effect lasts",
          function(i, j) {
            id <- .pex_wizard_id("wz_ye", others[i])
            .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
              "Years from the start that the effect of ", others[i], " lasts"))
          })
      } else .pex_wizard_table(
        paste0("For how many years from the start each strategy's hazard ratios and rate ",
               "ratios hold in full, and over how many years after that they fade away, moving ",
               "evenly to 1: after that, its people have the risks of the people of ", first,
               ", as when a treatment stops or its effect wanes. A blank box of years in full ",
               "is the whole time; a blank box of years of fading is none: the effect stops at ",
               "once."),
        others, c("Years its effect lasts in full", "Years it then takes to fade away"),
        function(i, j) {
          id <- .pex_wizard_id(c("wz_ye", "wz_yf")[j], others[i])
          .pex_wizard_number(id, .pex_wizard_value(get(id)), if (j == 1L) {
            paste0("Years from the start that the effect of ", others[i], " lasts")
          } else {
            paste0("Years over which the effect of ", others[i], " fades away after it lasts ",
                   "in full")
          })
        }))
  }
  if (!length(traits)) return(strategies)
  shiny::tagList(strategies, .pex_wizard_traits_ui(a, get, traits, mv, happening))
}

# Step 5's tables of the characteristics of step 3 (D166): how many of 100
# people have each at the start, and its hazard ratios of the moves `mv` and
# of death from other causes and its rate ratios of the events `happening`.
.pex_wizard_traits_ui <- function(a, get, traits, mv, happening) {
  other <- !.pex_wizard_none(a$other_death)
  with <- paste("for people with the characteristic", traits)
  rows <- c(paste(mv$from, "to", mv$to), if (other) "Death from other causes")
  shiny::tagList(
    shiny::h6("Characteristics of step 3"),
    shiny::p(class = "text-muted",
             "The numbers of steps 3 and 4 are those of the people with none of the",
             "characteristics: each characteristic that a person has multiplies their risks by",
             "its ratios. The ratios of several characteristics multiply each other and those",
             "of the strategies."),
    .pex_wizard_table(
      paste("How many of 100 people have each characteristic at the start? Each person has it",
            "or not, by chance, whatever their age and their other characteristics."),
      traits, "Of 100 people",
      function(i, j) {
        id <- .pex_wizard_id("wz_ts", traits[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "Of 100 people at the start, how many have the characteristic ", traits[i], "?"))
      }),
    if (length(rows)) {
      .pex_wizard_table(
        paste("The hazard ratio of each characteristic for each move, as studies report it:",
              "the people with it against those without it, below 1 the move is rarer, above 1",
              "more common. A blank box is 1, no change."),
        rows, traits,
        function(i, j) {
          if (i > nrow(mv)) {
            id <- .pex_wizard_id("wz_to", traits[j])
            label <- paste("Hazard ratio of death from other causes", with[j])
          } else {
            id <- .pex_wizard_id("wz_th", traits[j], mv$from[i], mv$to[i])
            label <- paste("Hazard ratio of moving from", mv$from[i], "to", mv$to[i], with[j])
          }
          .pex_wizard_number(id, .pex_wizard_value(get(id)), label)
        })
    },
    if (length(happening)) {
      .pex_wizard_table(
        paste("The rate ratio of each characteristic for each event, the same in every state.",
              "A blank box is 1, no change."),
        happening, traits,
        function(i, j) {
          id <- .pex_wizard_id("wz_tr", traits[j], happening[i])
          .pex_wizard_number(id, .pex_wizard_value(get(id)), paste(
            "Rate ratio of", happening[i], with[j]))
        })
    })
}

# Step 6: the yearly cost of care in each living state, and each strategy's
# own yearly cost there, and for how many years from the start each
# strategy's yearly costs last (D167); then the one-off costs, each
# strategy's at the start, those of arriving in each state that people
# arrive in (D163) and that of each event that happens (D164).
.pex_wizard_costs_ui <- function(a, get) {
  if (identical(a$type, "decision_tree")) return(.pex_wizard_tree_costs_ui(a, get))
  living <- .pex_wizard_living(a)
  strategies <- a$strategies
  n <- length(strategies)
  dead <- a$states[length(a$states)]
  reached <- .pex_wizard_reached(a)
  happening <- .pex_wizard_happening(a)
  shiny::tagList(
    .pex_wizard_table(
      paste("The yearly cost per person in each living state: the care that everyone in the",
            "state has, whatever the strategy, and what each strategy adds, such as a drug or a",
            "test. A blank box is 0."),
      living, c("Care, in every strategy", strategies),
      function(i, j) {
        id <- if (j == 1L) .pex_wizard_id("wz_c", living[i]) else
          .pex_wizard_id("wz_sc", strategies[j - 1L], living[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), if (j == 1L) {
          paste0("Yearly cost of care of a person in ", living[i], ", in every strategy")
        } else {
          paste0("Yearly cost of ", strategies[j - 1L], " for a person in ", living[i],
                 ", on top of the care")
        })
      }),
    .pex_wizard_table(
      paste("For how many years from the start each strategy's yearly costs last: after that,",
            "they stop and the care goes on, as when a treatment is given for some years. A",
            "blank box is the whole time."),
      strategies, "Years its yearly costs last",
      function(i, j) {
        id <- .pex_wizard_id("wz_yc", strategies[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "Years from the start that the yearly costs of ", strategies[i], " last"))
      }),
    .pex_wizard_table(
      paste0("One-off costs per person: what each strategy costs at the start, such as an ",
             "operation, and what arriving in a state costs in every strategy, such as the ",
             "acute care of a stroke", if (dead %in% reached) " or the care at the end of life",
             ". A blank box is 0.",
             if (length(happening)) {
               " The cost of an event counts each time it happens, in every strategy."
             }),
      c(paste0("At the start, with ", strategies),
        paste0("On ", .pex_wizard_arriving(reached, dead), recycle0 = TRUE),
        paste0("At each ", happening, recycle0 = TRUE)),
      "One-off cost",
      function(i, j) {
        if (i <= n) {
          id <- .pex_wizard_id("wz_c0", strategies[i])
          label <- paste0("One-off cost of ", strategies[i], " for a person at the start")
        } else if (i <= n + length(reached)) {
          y <- reached[i - n]
          id <- .pex_wizard_id("wz_ca", y)
          label <- paste0("One-off cost of ", .pex_wizard_arriving(y, dead), ", in every strategy")
        } else {
          e <- happening[i - n - length(reached)]
          id <- .pex_wizard_id("wz_ce", e)
          label <- paste0("Cost of each ", e, ", in every strategy")
        }
        .pex_wizard_number(id, .pex_wizard_value(get(id)), label)
      }))
}

# Step 7: the quality of life in each living state; then the drops in quality
# of life that last some weeks, with each strategy at the start, on arriving
# in each living state that people arrive in (D163) and at each event that
# happens (D164).
.pex_wizard_utilities_ui <- function(a, get) {
  if (identical(a$type, "decision_tree")) return(.pex_wizard_tree_qalys_ui(a, get))
  living <- .pex_wizard_living(a)
  strategies <- a$strategies
  n <- length(strategies)
  arrive <- intersect(.pex_wizard_reached(a), living)
  happening <- .pex_wizard_happening(a)
  shiny::tagList(
    .pex_wizard_table(
      paste("The quality of life in each living state, from 0 (as bad as dead) to 1 (full",
            "health), such as the mean EQ-5D value of the people in that state in a study."),
      living, "Quality of life",
      function(i, j) {
        id <- .pex_wizard_id("wz_u", living[i])
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "Quality of life in ", living[i], ", from 0 (as bad as dead) to 1 (full health)"))
      }),
    .pex_wizard_table(
      paste("A drop in quality of life that lasts some weeks: with a strategy at the start,",
            "such as after an operation, or on arriving in a state, such as after a stroke. The",
            "drop is from 0 to 1, such as 0.1 for a drop from 0.8 to 0.7, and the model counts",
            "the whole loss when it starts. Leave both boxes blank for no drop.",
            if (length(happening)) "The drop at an event counts each time it happens."),
      c(paste0("At the start, with ", strategies),
        paste0("On arriving in ", arrive, recycle0 = TRUE),
        paste0("At each ", happening, recycle0 = TRUE)),
      c("Drop in quality of life", "For how many weeks"),
      function(i, j) {
        kind <- if (i <= n) "start" else if (i <= n + length(arrive)) "arrive" else "event"
        x <- switch(kind, start = strategies[i], arrive = arrive[i - n],
                    event = happening[i - n - length(arrive)])
        when <- switch(kind, start = paste("with", x, "at the start"),
                       arrive = paste("on arriving in", x), event = paste("at each", x))
        prefix <- switch(kind, start = c("wz_d0", "wz_w0"), arrive = c("wz_da", "wz_wa"),
                         event = c("wz_de", "wz_we"))[j]
        id <- .pex_wizard_id(prefix, x)
        .pex_wizard_number(id, .pex_wizard_value(get(id)), if (j == 1L) {
          paste0("Drop in quality of life ", when, ", from 0 to 1")
        } else {
          paste0("Weeks that the drop in quality of life ", when, " lasts")
        })
      }))
}

# Step 8: what the model implies, and the answers to check.
.pex_wizard_review_ui <- function(r) {
  if (!is.null(r$error)) {
    return(shiny::div(class = "alert alert-danger", role = "alert",
                      paste("The model could not be built:", r$error)))
  }
  shiny::tagList(
    shiny::h6("What the model implies"),
    shiny::tags$ul(lapply(r$facts, shiny::tags$li)),
    if (!is.null(r$note)) shiny::p(class = "text-muted", r$note),
    if (!is.null(r$engine)) {
      shiny::actionButton("wz_engine_run", paste0("Run it in your browser (about ",
                                                  r$engine$size, ")"),
                          class = "btn-outline-primary btn-sm mb-3")
    },
    shiny::h6("Answers to check"),
    if (length(r$prompts)) {
      shiny::tags$ul(lapply(r$prompts, shiny::tags$li))
    } else {
      shiny::p("None of the checks found anything unusual.")
    },
    if (any(r$model$parameters$dist != "fixed")) {
      shiny::p(class = "text-muted",
               "The sensitivity analyses vary the numbers within the ranges of step 7. Create",
               "opens the model, where you can see and change every number, range and",
               "formula.")
    } else {
      shiny::p(class = "text-muted",
               "Every number is fixed: before the probabilistic analysis, give the uncertainty",
               "of each one in 5. Parameters. Create opens the model, where you can see and",
               "change every number and formula.")
    })
}

# The dialog, its boxes holding the answers that `get(id)` gives, if any.
# `engine` is the website's simulation engine (.pex_web_engine_info()), if it
# has one (D181).
.pex_wizard_ui <- function(get = function(id) NULL, engine = NULL) {
  text <- function(id, default) {
    x <- get(id)
    if (is.character(x) && length(x) == 1L) x else default
  }
  number <- function(id, default) {
    x <- get(id)
    if (.pex_wizard_finite(x)) x else default
  }
  shape <- text("wz_shape", "healthy_sick")
  if (!shape %in% names(.pex_wizard_shapes)) shape <- "healthy_sick"
  states <- text("wz_states", paste(.pex_wizard_shapes[[shape]]$states, collapse = "\n"))
  living <- .pex_lines(states)
  living <- living[-length(living)]
  start <- text("wz_start", "")
  other <- get("wz_other")
  web <- isTRUE(getOption("pexeasy.web"))
  # On the website, simulations run once the simulation engine is installed:
  # "loaded", "offered" (downloaded at the first run) or "none" (D181).
  engine_state <- if (!web || isTRUE(getOption("pexeasy.web_engine"))) {
    "loaded"
  } else if (is.null(engine)) "none" else "offered"
  review_people <- if (web) .pex_wizard_web_review_people else .pex_wizard_review_people
  # Parts shown for one kind of model: a decision tree (D202), which has no
  # time, or a model of health states over time: a Markov model, a
  # partitioned survival model (D195), both of which have cycles, or a
  # simulation.
  panel <- \(condition) function(...) shiny::conditionalPanel(condition, ...)
  timed <- "input.wz_structure !== 'tree'"
  tree_only <- panel("input.wz_structure === 'tree'")
  timed_only <- panel(timed)
  cycles_only <- panel(paste(timed, "&& input.wz_type !== 'des'"))
  markov_only <- panel(paste(timed, "&& input.wz_type !== 'des' && input.wz_type !== 'psm'"))
  psm_only <- panel(paste(timed, "&& input.wz_type === 'psm'"))
  not_psm <- panel(paste(timed, "&& input.wz_type !== 'psm'"))
  not_sim <- panel("input.wz_structure === 'tree' || input.wz_type !== 'des'")
  sim_only <- panel(paste(timed, "&& input.wz_type === 'des'"))
  # A step's title, or its titles in the models of states but a partitioned
  # survival model, in a partitioned survival model and in a decision tree.
  step <- function(k, title, ...) {
    head <- \(x) shiny::h5(paste0(k, ". ", x))
    title <- rep_len(title, 3L)
    shiny::tabPanelBody(as.character(k), if (length(unique(title)) == 1L) head(title[[1L]]) else
      shiny::tagList(not_psm(head(title[[1L]])), psm_only(head(title[[2L]])),
                     tree_only(head(title[[3L]]))), ...)
  }
  intro <- function(...) shiny::p(class = "text-muted", ...)
  shiny::modalDialog(
    title = "Build a model step by step", size = "l",
    shiny::div(
      class = "pex-wizard",
      shiny::tabsetPanel(
        id = "wz_step", type = "hidden",
        step(1, "Your question",
             intro("Name the decision and the options to compare, the strategies. The first",
                   "is what is done today: each other strategy is compared with it."),
             shiny::textInput("wz_name", "Name of the model", text("wz_name", "New model"),
                              width = "100%"),
             shiny::textAreaInput("wz_strategies",
                                  "Strategies, one per line (the first is what is done today)",
                                  text("wz_strategies", "Current care\nNew treatment"),
                                  rows = 3, width = "100%")),
        step(2, c("Health states", "Health states", "What can happen"),
             shiny::radioButtons(
               "wz_structure", "What does the decision change?", width = "100%",
               choiceNames = c(
                 paste("What happens to people over time: they move between health states",
                       "(a Markov model, a partitioned survival model or a simulation, chosen",
                       "in step 3)"),
                 paste("What happens once, such as the result of a test, an operation or a",
                       "short treatment: a decision tree, which has no time")),
               choiceValues = c("states", "tree"),
               selected = if (identical(get("wz_structure"), "tree")) "tree" else "states"),
             tree_only(
               intro("What can happen to people with each strategy, one branch per line. A",
                     "line indented under another, by two spaces, is a branch that follows",
                     "it: the people who reach that branch take one of the branches that",
                     "follow it. Step 4 asks how many people take each branch with each",
                     "strategy."),
               shiny::textAreaInput(
                 "wz_branches", "Branches, one per line (indent the branches that follow one)",
                 text("wz_branches", paste("Recovers", "Does not recover",
                                           "  Admitted to hospital", "  Treated at home",
                                           sep = "\n")),
                 rows = 6, width = "100%")),
             timed_only(
               intro("The states people go through, from the best health to the worst, and",
                     "death last. Choose the shape closest to the disease, then rename, add or",
                     "remove states in the list."),
               shiny::radioButtons(
                 "wz_shape", "A common shape", width = "100%", selected = shape,
                 choiceNames = unname(vapply(.pex_wizard_shapes, \(x) x$label, character(1))),
                 choiceValues = names(.pex_wizard_shapes)),
               shiny::textAreaInput("wz_states", paste("Health states, one per line, from the best",
                                                       "to the worst (the last one is death)"),
                                    states, rows = 4, width = "100%"),
               shiny::selectInput("wz_start", "Where everyone starts", living,
                                  selected = if (start %in% living) start else living[1L]),
               intro("Events that happen again and again while people stay in a state, such as",
                     "an exacerbation, a fall or a stay in hospital: an event does not change the",
                     "state, but it can cost something and lower the quality of life for some",
                     "weeks."),
               shiny::textAreaInput("wz_events",
                                    paste("Events that can happen again and again, one per",
                                          "line (optional)"),
                                    text("wz_events", ""), rows = 2, width = "100%"))),
        step(3, "People and time",
             tree_only(intro("A decision tree has no time: each strategy's costs and QALYs are",
                             "counted once per person, over the time the decision affects,",
                             "without discounting. There is nothing to answer here.")),
             timed_only(
               intro("Who the people are, how the model follows them, and for how long."),
               shiny::radioButtons(
                 "wz_type", "How should the model follow the people?", width = "100%",
                 choiceNames = c(
                   "As one group, in cycles: a Markov model, quick to run",
                   paste("As one group, by survival curves: a partitioned survival model, for",
                         "trials that report curves such as progression-free and overall",
                         "survival"),
                   paste("One person at a time: a patient-level simulation, in which each person",
                         "has an age of their own and moves at times drawn by chance")),
                 choiceValues = c("markov", "psm", "des"),
                 selected = if (isTRUE(get("wz_type") %in% c("psm", "des"))) get("wz_type") else
                   "markov"),
               switch(engine_state,
                      none = sim_only(intro(
                        "The website builds simulations but does not run them: after Create,",
                        "Run simulation (in the Status panel) gives the files and the steps",
                        "to run one in R on your computer.")),
                      offered = sim_only(intro(
                        "The website runs simulations in your browser: the first run of a",
                        "visit downloads the simulation engine, about", paste0(engine$size, "."))),
                      NULL),
               .pex_wizard_field("wz_age", number("wz_age", NULL),
                                 "Age at the start, in years"),
               sim_only(.pex_wizard_field("wz_age_sd", number("wz_age_sd", NULL),
                                          paste("Standard deviation of the ages at the start, in",
                                                "years (blank: everyone has the same age)"),
                                          width = "100%"),
                        intro("People can also differ in characteristics other than age, such as",
                              "sex, smoking or another disease. Each person has a characteristic",
                              "or not, by chance, and it changes their risks: step 5 asks how many",
                              "people have it and how it changes each risk. A characteristic that",
                              "people gain during the simulation, and a limit on how many can be",
                              "treated at once, are added after Create on the simulation's own",
                              "pages (items with reactions, and resources)."),
                        shiny::textAreaInput("wz_traits",
                                             paste("Characteristics that change the risks, one per",
                                                   "line (optional), such as Woman or Smoker"),
                                             text("wz_traits", ""), rows = 2, width = "100%")),
               psm_only(intro("The curve of overall survival (step 4) counts the deaths from",
                              "every cause, so a partitioned survival model adds none. Curves",
                              "fitted to a trial can fall below the general population's risk",
                              "of death late in life, which reviewers ask to prevent:"),
                        shiny::checkboxInput(
                          "wz_floor",
                          paste("Keep each curve's risk of death at least the general",
                                "population's, from a country's life table"),
                          isTRUE(get("wz_floor")), width = "100%")),
               not_psm(shiny::checkboxInput(
                 "wz_other", "People also die of other causes, more often as they age",
                 if (is.logical(other) && length(other) == 1L && !is.na(other)) other else TRUE,
                 width = "100%")),
               shiny::conditionalPanel(
                 "input.wz_other && input.wz_type !== 'psm'",
                 .pex_wizard_field("wz_other_death", number("wz_other_death", NULL),
                                   paste("Of 100 people of that age, how many die of other causes",
                                         "within a year?"), width = "100%"),
                 .pex_wizard_field("wz_other_doubling", number("wz_other_doubling", NULL),
                                   paste0("Years of age in which that risk doubles (blank: ",
                                          .pex_wizard_doubling, ")"), width = "100%"),
                 intro("Take them from a life table of the country: the probability of death",
                       "within a year at that age (qx), times 100, and the years in which it",
                       "doubles, about", .pex_wizard_doubling, "in people. Or fill both in from",
                       "a country's life table of 2023 (United Nations), fitted from the age at",
                       "the start:")),
               shiny::conditionalPanel(
                 paste("(input.wz_other && input.wz_type !== 'psm') ||",
                       "(input.wz_type === 'psm' && input.wz_floor)"),
                 shiny::div(class = "pex-inline",
                            shiny::selectizeInput("wz_lt_country", "Life table of",
                                                  .pex_life_table_choices(),
                                                  selected = text("wz_lt_country", ""),
                                                  width = "14rem"),
                            shiny::selectInput("wz_lt_sex", "For",
                                               c("Men and women" = "both", "Men" = "male",
                                                 "Women" = "female"),
                                               selected = text("wz_lt_sex", "both"),
                                               width = "10rem"),
                            shiny::conditionalPanel(
                              "input.wz_lt_sex == 'both'",
                              .pex_wizard_field("wz_lt_share", number("wz_lt_share", 0.5),
                                                "Share of men", width = "8rem")),
                            shiny::conditionalPanel(
                              "input.wz_type !== 'psm'",
                              shiny::actionButton("wz_lt_fill", "Fill in",
                                                  class = "pex-btn-inline")))),
               shiny::conditionalPanel(
                 "input.wz_other && input.wz_type !== 'psm'",
                 shiny::uiOutput("wz_lt_note"),
                 shiny::checkboxInput(
                   "wz_lt_use",
                   paste("Use the life table itself, year by year of age, in place of the two",
                         "numbers above (choose its country here)"),
                   isTRUE(get("wz_lt_use")), width = "100%")),
               shiny::radioButtons("wz_horizon_kind", "For how long?", width = "100%",
                                   choiceNames = c("Their lifetime, to age 100",
                                                   "A number of years"),
                                   choiceValues = c("lifetime", "years"),
                                   selected = text("wz_horizon_kind", "lifetime")),
               shiny::conditionalPanel(
                 "input.wz_horizon_kind === 'years'",
                 .pex_wizard_field("wz_horizon", number("wz_horizon", 20), "Number of years")),
               cycles_only(
                 intro("The model counts time in cycles: in each cycle, people can move to",
                       "another state."),
                 shiny::selectInput(
                   "wz_cycle", "How often can people change state? (the cycle)",
                   stats::setNames(names(.pex_wizard_cycles),
                                   vapply(.pex_wizard_cycles, \(x) x$label, character(1))),
                   selected = text("wz_cycle", "year"))),
               sim_only(
                 .pex_wizard_field("wz_patients", number("wz_patients", 1000),
                                   "Number of people to simulate"),
                 intro("1,000 people are quick for a first look; final results usually need many",
                       "more, such as 10,000, so that they change little from one run to the",
                       "next.")))),
        step(4, c("Moves between states", "Survival curves", "Chances"),
             tree_only(intro("Of 100 people at each point of the tree, how many take each",
                             "branch with each strategy, as studies report it. The last branch",
                             "of a point takes the rest, so it has no box.")),
             markov_only(intro("How many people move between the states within a year, as",
                               "studies or registries report it, whatever the cycle: the model",
                               "converts the numbers to its cycle.")),
             psm_only(intro("How many people are still in each survival curve at one or two",
                            "times with the first strategy, as read off a trial's",
                            "Kaplan-Meier curves: the model draws a Weibull curve through two",
                            "numbers, or an exponential one through one."),
                      shiny::div(class = "pex-inline",
                                 .pex_wizard_field("wz_ct1", number("wz_ct1", 1),
                                                   "First time, in years from the start"),
                                 .pex_wizard_field("wz_ct2", number("wz_ct2", 2),
                                                   "Second time, in years (blank: none)"))),
             sim_only(intro("How many people move between the states within a year, as studies",
                            "or registries report it: the simulation turns the numbers into the",
                            "rates at which each person moves.")),
             shiny::uiOutput("wz_moves")),
        step(5, "What changes the risks",
             markov_only(intro("How each strategy changes the moves and the events of step 4,",
                               "compared with the first.")),
             psm_only(intro("How each strategy changes the survival curves and the events of",
                            "step 4, compared with the first.")),
             sim_only(intro("How each strategy changes the moves and the events of step 4,",
                            "compared with the first, and how the characteristics of step 3",
                            "change them.")),
             shiny::uiOutput("wz_effects")),
        step(6, "Costs",
             timed_only(intro("What care and each strategy cost in a year, what is paid once,",
                              "and how much less future costs and health count: take the",
                              "discount rate from the guidelines you report to.")),
             tree_only(intro("What each strategy costs per person, and what reaching each",
                             "branch costs. A decision tree counts each cost once, without",
                             "discounting.")),
             shiny::uiOutput("wz_costs"),
             shiny::div(class = "pex-inline",
                        shiny::textInput("wz_currency", "Currency", text("wz_currency", "GBP"),
                                         width = "9rem"),
                        timed_only(.pex_wizard_field("wz_discount", number("wz_discount", 3.5),
                                                     "Discount rate, % a year")))),
        step(7, c("Quality of life", "Quality of life", "Quality-adjusted life years"),
             timed_only(intro("How good life is in each state, how much worse it is for some",
                              "weeks after an event, and the threshold: the most the payer",
                              "would pay for a year in full health (a QALY). Take it from the",
                              "guidelines you report to.")),
             tree_only(intro("The QALYs of a person at each end of the tree, and the threshold:",
                             "the most the payer would pay for a year in full health (a QALY).",
                             "Take it from the guidelines you report to.")),
             shiny::uiOutput("wz_utilities"),
             .pex_wizard_field("wz_wtp", number("wz_wtp", 20000),
                               "Threshold per year in full health (QALY)", width = "18rem"),
             intro("The sensitivity analyses vary each number within a range: give one for",
                   "all of them here, and ranges from studies later where you have them",
                   "(Build > Parameters)."),
             shiny::selectInput(
               "wz_ranges", "Each number could be", width = "18rem",
               c("10% higher or lower" = "0.1", "20% higher or lower" = "0.2",
                 "30% higher or lower" = "0.3", "50% higher or lower" = "0.5",
                 "Leave without ranges" = "0"),
               selected = text("wz_ranges", "0.2"))),
        step(8, "Is this sensible?",
             not_sim(intro("The model is built from your answers and run. Check what it",
                           "implies, and go back to change an answer.")),
             sim_only(intro(if (engine_state == "none") {
               paste("The simulation is built from your answers; the website does not run it.",
                     "Check what the answers imply, and go back to change one.")
             } else {
               paste0("The simulation is built from your answers and run",
                      if (engine_state == "offered") ", once the engine is installed,",
                      " with up to ", format(review_people, big.mark = ","), " people. ",
                      "Check what it implies, and go back to change an answer.")
             })),
             shiny::uiOutput("wz_review"))),
      shiny::uiOutput("wz_error")),
    footer = shiny::tagList(
      shiny::modalButton("Cancel"),
      shiny::conditionalPanel("input.wz_step && input.wz_step !== '1'",
                              shiny::actionButton("wz_back", "Back")),
      shiny::conditionalPanel("!input.wz_step || input.wz_step !== '8'",
                              shiny::actionButton("wz_next", "Next", class = "btn-primary")),
      shiny::conditionalPanel("input.wz_step === '8'",
                              shiny::actionButton("wz_create", "Create", class = "btn-primary"))))
}

# The dialog's server part. It returns its step, its message and its review
# for the tests. `engine`, on the website, gives its simulation engine
# (`info()`, .pex_web_engine_info()'s) and installs it (`ready()`, TRUE once
# installed; D181).
.pex_wizard_server <- function(input, output, session, replace_model, engine = NULL) {
  step <- shiny::reactiveVal(1L)
  error <- shiny::reactiveVal(NULL)
  review <- shiny::reactiveVal(NULL)
  lt_note <- shiny::reactiveVal(NULL)
  get <- function(id) input[[id]]
  answers <- function() shiny::isolate(.pex_wizard_answers(get))
  engine_info <- function() if (!is.null(engine)) shiny::isolate(engine$info())
  go_to <- function(k) {
    step(k)
    shiny::updateTabsetPanel(session, "wz_step", selected = as.character(k))
  }
  shiny::observeEvent(input$wz_open, {
    error(NULL)
    review(NULL)
    lt_note(NULL)
    step(1L)
    shiny::showModal(.pex_wizard_ui(function(id) shiny::isolate(input[[id]]), engine_info()))
  })
  # The states follow the shape until they are edited, and the start follows
  # the states.
  shiny::observeEvent(input$wz_shape, {
    if (!isTRUE(input$wz_shape %in% names(.pex_wizard_shapes))) return()
    shapes <- vapply(.pex_wizard_shapes, \(x) paste(x$states, collapse = "\n"), character(1))
    if (isTRUE(input$wz_states %in% shapes)) {
      shiny::updateTextAreaInput(session, "wz_states", value = shapes[[input$wz_shape]])
    }
  }, ignoreInit = TRUE)
  shiny::observeEvent(input$wz_states, {
    living <- .pex_lines(input$wz_states)
    living <- living[-length(living)]
    start <- input$wz_start
    shiny::updateSelectInput(session, "wz_start", choices = living,
                             selected = if (isTRUE(start %in% living)) start else living[1L])
  }, ignoreInit = TRUE)
  # Step 3's life table fills in the yearly risk of death from other causes at
  # the age at the start and the years in which it doubles, from a Gompertz
  # curve fitted to the table from that age (D192).
  output$wz_lt_note <- shiny::renderUI(lt_note())
  shiny::observeEvent(input$wz_lt_fill, {
    say <- function(...) lt_note(shiny::p(class = "text-muted", paste0(...)))
    country <- input$wz_lt_country %||% ""
    age <- input$wz_age
    sex <- input$wz_lt_sex %||% "both"
    share <- input$wz_lt_share
    if (!nzchar(country)) return(say("Choose a country first."))
    if (!(.pex_wizard_finite(age) && age >= 0 && age < .pex_wizard_max_age)) {
      return(say("Give the age at the start first, from 0 to below ", .pex_wizard_max_age,
                 ": the life table is fitted from that age."))
    }
    if (sex == "both" && !(.pex_wizard_finite(share) && share >= 0 && share <= 1)) {
      return(say("The share of men must be a number from 0 to 1."))
    }
    from <- floor(age)
    lt <- pex_life_table(country, sex, male_share = if (sex == "both") share else 0.5,
                         start_age = from)
    fit <- .pex_gompertz_from_life_table(lt)
    if (is.null(fit)) {
      return(say("The risk of death in this life table does not grow with age from age ",
                 from, ", so no curve that doubles it can be fitted."))
    }
    # The fitted risk at the age itself, which can fall within the year.
    other <- signif(100 * (1 - exp(-fit$h0 * exp(fit$shape * (age - from)))), 4)
    doubling <- signif(fit$doubling, 4)
    session$sendInputMessage("wz_other_death", list(value = other))
    session$sendInputMessage("wz_other_doubling", list(value = doubling))
    countries <- pex_life_table_countries()
    who <- switch(sex, male = "men", female = "women",
                  paste0("men and women (", signif(100 * share, 3), "% men at ", from, ")"))
    later <- match(from + 20, fit$age)
    say("Filled in from the life table of ", countries$country[countries$iso3 == country],
        " for ", who, ", 2023, fitted from age ", from, ": ", other, " of 100 die within a ",
        "year at ", age, ", and the risk doubles every ", doubling, " years. The curve keeps ",
        "the table's years lived from ", from, " to ", .pex_wizard_max_age, " (",
        format(round(fit$years, 1), nsmall = 1), ")",
        if (!is.na(later)) {
          paste0("; alive at ", from + 20, ": ", round(100 * fit$alive_curve[later]),
                 "% by the curve, ", round(100 * fit$alive_table[later]), "% by the table")
        },
        ". The table counts deaths from every cause, the disease's included.")
  })
  shiny::observeEvent(input$wz_back, {
    if (step() > 1L) {
      error(NULL)
      go_to(step() - 1L)
    }
  })
  # An error the checks did not foresee is shown as the step's message rather
  # than ending the session. Step 8's run can take some seconds, and outputs
  # change only once it ends: the step's last message goes at once, and a
  # progress bar shows the run.
  shiny::observeEvent(input$wz_next, {
    k <- step()
    if (k >= 8L) return()
    a <- NULL
    problem <- tryCatch({
      a <- answers()
      .pex_wizard_check(a, k)
    }, error = function(e) paste0("Step ", k, ". ", conditionMessage(e)))
    error(problem)
    if (!is.null(problem)) return()
    if (k == 7L) {
      shiny::removeUI("#wz_error .alert", immediate = TRUE)
      review(shiny::withProgress(.pex_wizard_try(a, engine_info()), message = "Running the model"))
    }
    go_to(k + 1L)
  })
  # Step 8's button installs the website's simulation engine, then runs the
  # simulation as on the desktop (D181).
  shiny::observeEvent(input$wz_engine_run, {
    if (step() != 8L || is.null(engine) || !engine$ready()) return()
    review(shiny::withProgress(.pex_wizard_try(answers()), message = "Running the model"))
  })
  shiny::observeEvent(input$wz_create, {
    model <- review()$model
    if (step() == 8L && !is.null(model)) replace_model(model)
  })
  output$wz_error <- shiny::renderUI({
    if (!is.null(error())) {
      shiny::div(class = "alert alert-danger py-2 mt-3", role = "alert", error())
    }
  })
  # A step's table is drawn when the step is shown, with the answers so far.
  table_output <- function(k, build) {
    shiny::renderUI({
      if (step() != k) return(NULL)
      shiny::isolate(build(.pex_wizard_tidy(answers()), get))
    })
  }
  output$wz_moves <- table_output(4L, .pex_wizard_moves_ui)
  output$wz_effects <- table_output(5L, .pex_wizard_effects_ui)
  output$wz_costs <- table_output(6L, .pex_wizard_costs_ui)
  output$wz_utilities <- table_output(7L, .pex_wizard_utilities_ui)
  output$wz_review <- shiny::renderUI({
    if (step() == 8L && !is.null(review())) .pex_wizard_review_ui(review())
  })
  list(step = step, error = error, review = review)
}
