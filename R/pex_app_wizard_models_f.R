# The step-by-step builder: the models made from the answers -------------------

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
  # The characteristics that people gain during a simulation (L47, D390), in
  # their order: the yearly numbers above 0 (`tg`) and the events of step 2
  # at which people gain them (`tge`).
  # A place people wait for (L47, D398): in a simulation, a state whose people
  # each need one of a number of places, waiting in turn when none is free.
  q <- a$queue
  queue <- sim && length(q$state) == 1L && isTRUE(q$state %in% living) &&
    nzchar(q$name %||% "")
  qkey <- if (queue) .pex_wizard_key(q$name, "place")
  # Moves given by fitted curves (L42, round 8; L48, round 8d), in a
  # simulation: each with its distribution, parameters and cure fraction
  # (`fc`), and the coefficients of its covariates other than 0 (`fcc`). Their
  # parameters, as rows: each named as pex_survival_fit() names a fit's
  # (<move>_shape, <move>_mu, <move>_gamma0 and so on; a spline's knots are
  # written in its formula), its cure fraction (<move>_cure), and the
  # coefficients (<move>_age, <move>_smoker).
  fam <- .pex_wizard_curve_families
  fc <- a$move_curves
  fc <- fc[order(match(id(fc$from, fc$to), id(mv$from, mv$to))), , drop = FALSE]
  fcc <- a$curve_coefs
  fcc <- fcc[id(fcc$from, fcc$to) %in% id(fc$from, fc$to) & fcc$coefficient != 0, ,
             drop = FALSE]
  fcc <- fcc[order(match(id(fcc$from, fcc$to), id(fc$from, fc$to)),
                   match(fcc$covariate, c("age", traits))), , drop = FALSE]
  fc_rows <- list(id = character(0), name = character(0), description = character(0),
                  value = numeric(0))
  fc_add <- function(i, n, d, v) {
    fc_rows$id <<- c(fc_rows$id, i)
    fc_rows$name <<- c(fc_rows$name, n)
    fc_rows$description <<- c(fc_rows$description, d)
    fc_rows$value <<- c(fc_rows$value, v)
  }
  for (k in seq_len(nrow(fc))) {
    from <- fc$from[k]
    to <- fc$to[k]
    f <- fam[[fc$dist[k]]]
    move <- paste(key[[from]], key[[to]], sep = "_")
    since <- paste0(", in years since the person arrived in ", from,
                    if (from == a$start) " (or the start)")
    curve <- paste0("the ", f$label, " curve of the move from ", from, " to ", to)
    if (fc$dist[k] %in% .pex_curve_splines) {
      g <- .pex_wizard_numbers(fc$gamma[k])
      for (j in seq_along(g)) {
        fc_add(id("cg", from, to, j), paste0(move, "_gamma", j - 1L),
               paste0("The gamma", j - 1L, " of ", curve, ", on log time", since, " (step 4): ",
                      num(g[j]), "."), g[j])
      }
    } else {
      vals <- c(fc$a[k], fc$b[k], fc$c[k], fc$d[k])
      for (j in seq_along(f$pars)) {
        fc_add(id(c("ca", "cb", "c3", "c4")[j], from, to), paste0(move, "_", f$pars[j]),
               paste0("The ", f$pars[j], " of ", curve, since, " (step 4): ", num(vals[j]), "."),
               vals[j])
      }
    }
    if (fc$cure[k] > 0) {
      fc_add(id("cu", from, to), paste0(move, "_cure"),
             paste0("The share of people who are cured and never make the move from ", from,
                    " to ", to, " (", if (fc$mixture[k]) "a mixture" else "a non-mixture",
                    " cure model; step 4): ", num(fc$cure[k]), "."), fc$cure[k])
    }
  }
  for (k in seq_len(nrow(fcc))) {
    from <- fcc$from[k]
    to <- fcc$to[k]
    cov <- fcc$covariate[k]
    f <- fam[[fc$dist[fc$from == from & fc$to == to]]]
    fc_add(id("cc", from, to, cov),
           paste(key[[from]], key[[to]], if (cov == "age") "age" else tkey[[cov]], sep = "_"),
           paste0("The coefficient of ",
                  if (cov == "age") "the age when the curve starts, per year," else
                    paste0("having the characteristic ", cov, ","), " on the ",
             if (f$location == 1L && f$pars[1L] == "gammas") "gamma0" else f$pars[f$location],
             " of the ", f$label, " curve of the move from ", from, " to ", to,
             ", as the fit reports it (step 4): ", num(fcc$coefficient[k]), "."),
           fcc$coefficient[k])
  }
  tg <- if (sim) a$trait_gains[intersect(traits, names(a$trait_gains))] else numeric(0)
  tg <- tg[tg > 0]
  tge <- if (sim) a$trait_gain_events[intersect(traits, names(a$trait_gain_events))] else
    character(0)
  tge <- tge[nzchar(tge)]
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
           ifelse(y_fade, id("yf", y_s), id("ye", y_s)), id("ts", traits), id("tg", names(tg)),
           id("th", te$trait, te$from, te$to),
           id("to", names(tother)), id("tr", tee$trait, tee$event), id("c", living),
           id("sc", gc$strategy, gc$state), id("yc", names(yc)), id("c0", names(c0)),
           id("ca", names(ca)), id("ce", names(ce)), id("u", living),
           c(rbind(id("ud0", d0$strategy), id("uw0", d0$strategy))),
           c(rbind(id("uda", da$state), id("uwa", da$state))),
           c(rbind(id("ude", de$event), id("uwe", de$event))), if (queue) id("qn"),
           fc_rows$id),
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
             paste("p_gain", tkey[names(tg)], sep = "_", recycle0 = TRUE),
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
                     paste("drop_weeks_event", ekey[de$event], sep = "_", recycle0 = TRUE))),
             if (queue) paste0("places_", qkey), fc_rows$name),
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
      paste0("Of 100 people without the characteristic ", names(tg), ", how many gain it in a ",
             "year, in any state? (step 5): ", vapply(tg, num, ""), " of 100.", recycle0 = TRUE),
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
                     " lasts (step 7): ", vapply(de$weeks, num, ""), ".", recycle0 = TRUE))),
      if (queue) {
        paste0("How many ", q$name, " there are, each for one person in ", q$state,
               " (step 4): ", num(q$units), ".")
      },
      fc_rows$description),
    value = c(if (aged) a$age, if (spread) a$age_sd,
              if (gompertz) c(a$other_death / 100, .pex_wizard_doubling_years(a)),
              if (horizon) a$horizon, if (psm) a$curve_years[1L],
              if (nrow(cv2)) a$curve_years[2L], cv$first / 100, cv2$second / 100,
              later$number / 100, first_year$first / 100, ev$rate, ef$hr, ch$hr, ee$rr, y_value,
              unname(a$trait_shares[traits]) / 100, unname(tg) / 100, te$hr, unname(tother),
              tee$rr, care,
              gc$cost, unname(yc), unname(c0), unname(ca),
              unname(ce), a$utilities[living], c(rbind(d0$drop, d0$weeks)),
              c(rbind(da$drop, da$weeks)), c(rbind(de$drop, de$weeks)), if (queue) q$units,
              fc_rows$value))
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
       gain_number = stats::setNames(unname(name[id("tg", names(tg))]), names(tg)),
       queue = if (queue) list(state = q$state, name = q$name, key = qkey,
                               units = name[[id("qn")]]),
       fc = fc, fcc = fcc,
       gain_event = tge,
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
# (D164), the tops of the ranges concerned are pulled towards their values, by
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
  unit <- kind %in% c("p", "pf", "ts", "tg", "u", "ud0", "uda", "ude")
  hi[unit] <- pmin(hi[unit], 1)
  # A yearly number of people who gain a characteristic stays below 1 (L47).
  hi[kind == "tg"] <- pmin(hi[kind == "tg"], 1 - .pex_wizard_tol)
  curve <- kind %in% c("s1", "s2")
  hi[curve] <- pmin(hi[curve], (v[curve] + 1) / 2)
  for (x in arg(2L)[kind == "s2"]) {
    k1 <- which(kind == "s1" & arg(2L) == x)
    k2 <- which(kind == "s2" & arg(2L) == x)
    mid <- (v[k1] + v[k2]) / 2
    lo[k1] <- max(lo[k1], mid)
    hi[k2] <- min(hi[k2], mid)
  }
  # Pulls the tops of rows k towards their values, by the largest share of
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
             "uw0", "uwa", "uwe", "qn", "ca", "cb", "c3", "c4", "cg", "cu", "cc")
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
    analysis_settings = pex_analysis_settings(wtp_max = .pex_curves_max(a$wtp)),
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
  # A place people wait for (L47, D398): the resource, and whether each person
  # got a place, waits for one, and the years they waited.
  queue <- p$queue
  if (!is.null(queue)) {
    res <- fresh(queue$key)
    got <- fresh(paste0("got_", queue$key))
    queued <- fresh(paste0("queued_", queue$key))
    waited <- fresh(paste0("waited_", queue$key))
  }
  # Moves given by fitted curves (L42, round 8): the time each person arrived
  # in their state, the curves' clock.
  fc <- p$fc
  fcc <- p$fcc
  curved <- id(mv$from, mv$to) %in% id(fc$from, fc$to)
  entered <- if (nrow(fc)) fresh("time_entered")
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
  # The characteristics that people gain during the simulation (L47, D390):
  # whether each person has each one now (`with`), the time at which they
  # gain it at its yearly rate, its yearly rate, and the event of gaining it.
  # The person's ratios of the moves and events that a characteristic gained
  # changes are each strategy's own, set again when it is gained; the ratio
  # of death from other causes serves the first draw alone.
  gain_number <- p$gain_number
  gain_event <- p$gain_event
  gained <- traits[traits %in% c(names(gain_number), names(gain_event))]
  with_now <- stats::setNames(fresh(paste0("with_", p$tkey[gained], recycle0 = TRUE)), gained)
  by_year <- names(gain_number)
  gain_time <- stats::setNames(fresh(paste0("time_gain_", p$tkey[by_year], recycle0 = TRUE)),
                               by_year)
  gain_rate <- stats::setNames(fresh(paste0("r_gain_", p$tkey[by_year], recycle0 = TRUE)),
                               by_year)
  gain_ev <- stats::setNames(fresh(paste0("gain_", p$tkey[gained], recycle0 = TRUE)), gained)
  changing_hr <- unique(te_move[te$trait %in% gained])
  changing_rr <- unique(tee$event[tee$trait %in% gained])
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
  calculations <- if (p$gompertz || nrow(mv) || length(ratios) || length(gain_rate)) {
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
  if (length(gain_rate)) {
    calculations <- rbind(calculations, data.frame(
      name = unname(gain_rate),
      description = paste0("Yearly rate at which people without the characteristic ", by_year,
                           " gain it, in any state, from the number of step 5."),
      expression = paste0("prob_to_rate(", gain_number[by_year], ")")))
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
  if (!is.null(entered)) {
    items <- rbind(items, data.frame(
      name = entered,
      description = paste("The time at which the person arrived in their state, 0 at the start:",
                          "the clock of the fitted curves of the moves out of it (7)."),
      level = "patient_strategy", expression = "0", output = FALSE))
  }
  if (!is.null(queue)) {
    items <- rbind(items, data.frame(
      name = c(got, queued, waited),
      description = c(
        paste0("1 if the person got one of the ", queue$name, " on moving to ", queue$state,
               ", 0 if none was free (7)."),
        paste0("1 while the person waits for one of the ", queue$name, ", in turn (7)."),
        paste0("The years the person waited for one of the ", queue$name, ", set when they get ",
               "one, leave the queue (a move elsewhere, death) or are still waiting at the end ",
               "(7); the outcome of waiting counts it.")),
      level = "patient_strategy", expression = "0", output = FALSE))
  }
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
      level = c(rep("patient", length(traits)),
                ifelse(names(hr_person) %in% changing_hr, "patient_strategy", "patient"),
                if (length(tother)) "patient",
                ifelse(rr_events %in% changing_rr, "patient_strategy", "patient")),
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
    changing <- person$name %in% c(hr_person[changing_hr], rr_person[changing_rr])
    person$description[changing] <- sub(with_them, paste("the product of those of the",
                                                         "characteristics they have, set again",
                                                         "when they gain one (L47)."),
                                        person$description[changing], fixed = TRUE)
    if (length(gained)) {
      person <- rbind(person, data.frame(
        name = c(unname(gain_time), unname(with_now)),
        description = c(
          paste0("The time at which a person gains the characteristic ", by_year, ", drawn at ",
                 "its yearly rate (step 5), the same in every strategy: the event ",
                 gain_ev[by_year], " then, for those who do not have it.", recycle0 = TRUE),
          paste0("1 if the person has the characteristic ", gained, " now: ", has[gained],
                 " at the start, and 1 from the event ", gain_ev[gained], " on.",
                 recycle0 = TRUE)),
        level = rep(c("patient", "patient_strategy"), c(length(gain_time), length(with_now))),
        expression = c(paste0("qexp(runif(1), ", gain_rate[by_year], ")", recycle0 = TRUE),
                       unname(has[gained])),
        output = rep(c(FALSE, TRUE), c(length(gain_time), length(with_now)))))
    }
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
             "horizon_end", unname(ev_name), stop_costs, unname(gain_ev)),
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
      if (length(yc)) "The yearly costs of a strategy stop, at the years of step 6 from the start",
      paste0("Gains the characteristic ", gained, ": its ratios hold from then, and the moves, ",
             "death from other causes and events the person waits for are drawn again from the ",
             "new risks, each person keeping their luck (L47)", recycle0 = TRUE)))

  rows <- list()
  row <- function(event, strategy, action, target = "", expression = "", condition = "") {
    rows[[length(rows) + 1L]] <<- c(event, strategy, action, target, expression, condition)
  }
  # A row for every strategy, or a row for each where their values differ.
  each <- function(event, action, target, values, condition = "") {
    if (all(values == values[1L])) {
      row(event, "", action, target, values[1L], condition)
    } else {
      for (i in seq_along(strategies)) {
        row(event, strategies[i], action, target, values[i], condition)
      }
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
  # The time of the move from `from` to `to_state` drawn again when a
  # characteristic whose hazard ratio for it is `th` is gained (L47, D390),
  # each person keeping their luck. Each strategy's hazard of the move has
  # the shape g(s): its hazard ratio hr while its effect lasts (D years from
  # the start), moving evenly to 1 over B years where it fades away (11.31),
  # and 1 after (a constant hr where its effect does not end). The move
  # happens when its rate times g, added up from when it was drawn, reaches
  # the person's number; what is left at the gain, J, is the rate times the
  # integral of g from now to the time it waits at. With the rate times th,
  # it happens where the integral of g from now reaches J / th, by
  # draw_move()'s inverse at a rate of 1; a constant g gives time + (T -
  # time) / th. No new random number is drawn.
  redraw_move <- function(event, from, to_state, th) {
    to <- enter[[to_state]]
    pending <- .pex_wizard_text(to)
    due <- paste0("get_event(", pending, ")")
    cond <- paste0(state_item, " == ", .pex_wizard_text(from), " && has_event(", pending,
                   ", exclude_inf = TRUE)")
    hr <- unname(name[id("hr", strategies, from, to_state)])
    piece <- !is.na(hr) & strategies %in% piecewise
    constant <- paste0("time + (", due, " - time) / ", th)
    if (!any(piece)) return(row(event, "", "schedule", to, constant, cond))
    for (i in seq_along(strategies)) {
      s <- strategies[i]
      if (!piece[i]) {
        row(event, s, "schedule", to, constant, cond)
        next
      }
      D <- ye[[s]]
      left <- paste0("max(0, ", D, " - time)")
      during <- paste0(hr[i], " * max(0, min(", due, ", ", D, ") - min(time, ", D, "))")
      at_hr <- paste0("ifelse(", hr[i], " > 0, min(", hazard, " / ", hr[i], ", ", left, "), ",
                      left, ")")
      if (!(s %in% fade_moves)) {
        after <- paste0("max(0, ", due, " - max(time, ", D, "))")
        row(event, s, "set", hazard, paste0("(", during, " + ", after, ") / ", th), cond)
        row(event, s, "schedule", to, paste0("time + ", at_hr, " + max(0, ", hazard, " - ",
                                             hr[i], " * ", left, ")"), cond)
        next
      }
      set_share(event, s)
      B <- yf[[s]]
      fade <- paste0("max(0, ", B, ")")
      a1 <- paste0("min(max(time, ", D, "), ", D, " + ", fade, ")")
      b1 <- paste0("min(max(", due, ", ", D, "), ", D, " + ", fade, ")")
      fading <- paste0("ifelse(", fade, " > 0, (", b1, " - ", a1, ") * (1 + (", hr[i], " - 1) * (",
                       D, " + ", fade, " - (", a1, " + ", b1, ") / 2) / ", fade, "), 0)")
      after <- paste0("max(0, ", due, " - max(time, ", D, " + ", fade, "))")
      row(event, s, "set", hazard, paste0("(", during, " + ", fading, " + ", after, ") / ", th),
          cond)
      used <- paste0(hazard, " - ", hr[i], " * ", left)
      rate_now <- paste0("(1 + (", hr[i], " - 1) * ", share_item, ")")
      row(event, s, "set", fade_item, paste0("min(max(", used, ", 0), ", share_item, " * ",
                                             fade, " * (1 + (", hr[i], " - 1) * ", share_item,
                                             " / 2))"), cond)
      row(event, s, "schedule", to, paste0(
        "time + ", at_hr, " + ifelse(", fade_item, " > 0, 2 * ", fade_item, " / (", rate_now,
        " + sqrt(", rate_now, "^2 + 2 * (1 - ", hr[i], ") * ", fade_item, " / ", B,
        ")), 0) + max(0, ", used, " - ", fade_item, ")"), cond)
    }
  }
  # The time of death from other causes drawn again when a characteristic
  # whose hazard ratio for it is `th` is gained (L47, D390), each person
  # keeping their luck: by Gompertz's law, whose hazard at time s is c *
  # exp(k s), the time T' with exp(k (T' - time)) - 1 = (exp(k (T - time)) -
  # 1) / th; by the life table, the time from the age now that uses up the
  # table's cumulative hazard up to T divided by th (hpiecewise(), and
  # qpiecewise() with the hazard ratio th).
  redraw_other <- function(event, th) {
    due <- "get_event(\"other_death\")"
    expr <- if (p$gompertz) {
      k <- paste0("(log(2) / ", doubling, ")")
      paste0("time + log(1 + (exp(", k, " * (", due, " - time)) - 1) / ", th, ") / ", k)
    } else {
      x <- .pex_wizard_table_parts(p$life_table)
      paste0("time + qpiecewise(times = ", x$times, ", rates = ", x$rates, ", from = age + time, ",
             "hr = ", th, ", hazard = hpiecewise(age + time, age + ", due, ", ", x$times, ", ",
             x$rates, "))")
    }
    row(event, "", "schedule", "other_death", expr,
        "has_event(\"other_death\", exclude_inf = TRUE)")
  }
  # A move given by a fitted curve (L42, round 8; L48) is drawn by qcurve()
  # from the person's own curve: its location parameter times exp() of the
  # coefficients times the person's values (plus them, for a meanlog, a mu or
  # a spline's gamma0), the age when the curve starts and whether they have
  # each characteristic now, or as `values` sets them; a spline's knots
  # written as numbers, and its cure fraction. Its arguments:
  curve_call <- function(from, to_state, values = character(0)) {
    k <- which(fc$from == from & fc$to == to_state)
    dist <- fc$dist[k]
    f <- .pex_wizard_curve_families[[dist]]
    spline <- dist %in% .pex_curve_splines
    pars <- if (spline) {
      vapply(seq_along(.pex_wizard_numbers(fc$gamma[k])),
             \(j) name[[id("cg", from, to_state, j)]], "")
    } else {
      vapply(seq_along(f$pars), \(j) name[[id(c("ca", "cb", "c3", "c4")[j], from, to_state)]], "")
    }
    r <- which(fcc$from == from & fcc$to == to_state)
    if (length(r)) {
      x <- vapply(fcc$covariate[r], function(cov) {
        if (cov == "age") return(paste0("(age + ", entered, ")"))
        if (cov %in% names(values)) values[[cov]] else
          if (cov %in% gained) with_now[[cov]] else has[[cov]]
      }, "", USE.NAMES = FALSE)
      lp <- paste(paste(name[id("cc", from, to_state, fcc$covariate[r])], "*", x),
                  collapse = " + ")
      j <- f$location
      pars[j] <- if (f$additive) paste0(pars[j], " + ", lp) else paste0(pars[j], " * exp(", lp, ")")
    }
    out <- if (spline) {
      paste0("dist = ", .pex_wizard_text(dist), ", a = c(", paste(pars, collapse = ", "),
             "), b = c(", paste(sprintf("%.15g", .pex_wizard_numbers(fc$knots[k])),
                                collapse = ", "), ")")
    } else {
      paste0("dist = ", .pex_wizard_text(dist), ", a = ", pars[1L], ", b = ",
             if (length(pars) >= 2L) pars[2L] else "1",
             if (length(pars) >= 3L) paste0(", c = ", pars[3L]),
             if (length(pars) >= 4L) paste0(", d = ", pars[4L]))
    }
    if (fc$cure[k] > 0) {
      out <- paste0(out, ", cure = ", name[[id("cu", from, to_state)]],
                    if (!fc$mixture[k]) ", mixture = FALSE")
    }
    out
  }
  # Strategy s's hazard ratio hr of a curve's move from the time now, as
  # qcurve()'s hr, keep and fade: for its years left and then fading away
  # (D167, 11.31) where its effect ends; "" where it has none. At the start
  # (`after` empty), time is 0.
  curve_ratio <- function(event, s, hr, after = "time + ") {
    if (is.na(hr)) return("")
    if (!(s %in% piecewise)) return(paste0(", hr = ", hr))
    keep <- paste0(", keep = max(0, ", ye[[s]], if (nzchar(after)) " - time", ")")
    if (!(s %in% fade_moves)) return(paste0(", hr = ", hr, keep))
    set_share(event, s)
    paste0(", hr = 1 + (", hr, " - 1) * ", share_item, keep, ", fade = max(0, ", share_item,
           " * ", yf[[s]], ")")
  }
  draw_curve <- function(event, from, to_state, after) {
    to <- enter[[to_state]]
    args <- curve_call(from, to_state)
    hr <- unname(name[id("hr", strategies, from, to_state)])
    if (all(is.na(hr))) {
      return(each(event, "schedule", to, paste0(after, "qcurve(runif(1), ", args, ")")))
    }
    for (i in seq_along(strategies)) {
      row(event, strategies[i], "schedule", to,
          paste0(after, "qcurve(runif(1), ", args,
                 curve_ratio(event, strategies[i], hr[i], after), ")"))
    }
  }
  # The time of a curve's move drawn again when the characteristic t, one of
  # its covariates, is gained (L47, D390), each person keeping their luck: the
  # cumulative hazard left of the curve without t from now to the time it
  # waits at (hcurve()), used up by the curve with t from now (qcurve()), both
  # on the curve's clock. No new random number is drawn.
  redraw_curve <- function(event, from, to_state, t) {
    to <- enter[[to_state]]
    pending <- .pex_wizard_text(to)
    cond <- paste0(state_item, " == ", .pex_wizard_text(from), " && has_event(", pending,
                   ", exclude_inf = TRUE)")
    old <- curve_call(from, to_state, stats::setNames("0", t))
    new <- curve_call(from, to_state, stats::setNames("1", t))
    hr <- unname(name[id("hr", strategies, from, to_state)])
    redraw <- function(ratio) {
      paste0("time + qcurve(", new, ", from = time - ", entered, ratio, ", hazard = hcurve(time - ",
             entered, ", get_event(", pending, ") - ", entered, ", ", old, ratio, "))")
    }
    if (all(is.na(hr))) return(row(event, "", "schedule", to, redraw(""), cond))
    for (i in seq_along(strategies)) {
      row(event, strategies[i], "schedule", to, redraw(curve_ratio(event, strategies[i], hr[i])),
          cond)
    }
  }
  # The moves out of a state that are drawn on arriving there, or at the
  # start: those with a first-year rate where it is followed in time (D165),
  # and those given by fitted curves (L42).
  on_arrival <- function(from) {
    r <- if (from %in% followed) rate_first else rate
    which(mv$from == from & (!is.na(r) | curved))
  }
  schedule_moves <- function(event, from, after) {
    r <- if (from %in% followed) rate_first else rate
    if (!is.null(entered) && nzchar(after)) row(event, "", "set", entered, "time")
    for (k in on_arrival(from)) {
      if (curved[k]) draw_curve(event, from, mv$to[k], after) else
        draw_move(event, k, r[k], after)
    }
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
  # A characteristic gained at a yearly rate (L47, D390), at the time drawn
  # for the person, for those who do not have it at the start.
  for (t in by_year) row("", "", "schedule", gain_ev[[t]], gain_time[[t]], paste(has[[t]], "== 0"))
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
    for (k in which(mv$from == y & !curved)) {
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
    # A characteristic gained at this event (L47, D390), the first time it
    # happens to the person.
    for (t in names(gain_event)[gain_event == e]) {
      row(event, "", "schedule", gain_ev[[t]], "time",
          paste0(with_now[[t]], " == 0 && ", n, " == 1"))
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
  # Gaining a characteristic (L47, D390): the person has it, their ratios are
  # set again, and each time they wait for that it changes is drawn again
  # from the new risk, each keeping their luck.
  now <- function(tr) vapply(tr, \(x) if (x %in% gained) with_now[[x]] else has[[x]], "")
  for (t in gained) {
    event <- gain_ev[[t]]
    row(event, "", "set", with_now[[t]], "1")
    for (m in changing_hr) {
      r <- which(te_move == m)
      if (t %in% te$trait[r]) {
        row(event, "", "set", hr_person[[m]],
            paste(paste0(name[id("th", te$trait[r], te$from[r], te$to[r])], "^", now(te$trait[r])),
                  collapse = " * "))
      }
    }
    for (e in changing_rr) {
      r <- which(tee$event == e)
      if (t %in% tee$trait[r]) {
        row(event, "", "set", rr_person[[e]],
            paste(paste0(name[id("tr", tee$trait[r], e)], "^", now(tee$trait[r])),
                  collapse = " * "))
      }
    }
    for (k in which(te$trait == t)) {
      redraw_move(event, te$from[k], te$to[k], name[[id("th", t, te$from[k], te$to[k])]])
    }
    for (k in which(fcc$covariate == t)) redraw_curve(event, fcc$from[k], fcc$to[k], t)
    if (other && t %in% names(tother)) redraw_other(event, name[[id("to", t)]])
    for (k in which(tee$trait == t)) {
      e <- tee$event[k]
      rr <- name[[id("tr", t, e)]]
      pending <- .pex_wizard_text(ev_name[[e]])
      row(event, "", "set", ev_rate[[e]], paste(ev_rate[[e]], "*", rr))
      row(event, "", "schedule", ev_name[[e]],
          paste0("time + (get_event(", pending, ") - time) / ", rr),
          paste0("has_event(", pending, ", exclude_inf = TRUE)"))
    }
  }
  # A place people wait for (L47, D398): moving to its state takes one of the
  # places, and with none free the person stays where they are, in the queue,
  # their other moves, deaths and events still due; the move comes again when
  # a place is given back. Leaving the state, or the queue (a move elsewhere,
  # death), gives the place back or leaves the queue, first. The years waited
  # count when the place is given, when the person leaves the queue, or at
  # the end of the time horizon for those still waiting.
  if (!is.null(queue)) {
    take <- enter[[queue$state]]
    in_state <- paste0(state_item, " == ", .pex_wizard_text(queue$state))
    ev_of <- vapply(rows, `[`, "", 1L)
    for (k in which(ev_of == take)) {
      cond <- rows[[k]][6L]
      rows[[k]][6L] <- paste0(got, " == 1", if (nzchar(cond)) paste0(" && (", cond, ")"))
    }
    # A person waiting is in the queue already: the moves to the state drawn
    # again while they wait (a year after arriving, a characteristic gained,
    # an effect that ends) are not drawn, as asking again would put them in
    # the queue twice; the place given back brings the move.
    for (k in which(nzchar(ev_of) & ev_of != take)) {
      if (rows[[k]][3L] == "schedule" && rows[[k]][4L] == take) {
        cond <- rows[[k]][6L]
        rows[[k]][6L] <- paste0(queued, " == 0", if (nzchar(cond)) paste0(" && (", cond, ")"))
      }
    }
    seized <- list(
      c(take, "", "set", got, paste0("as.numeric(seize(", res, "))"), ""),
      c(take, "", "set", queued, paste0("1 - ", got), ""),
      c(take, "", "set", waited, paste0("ifelse(had_to_queue(", res, ") == 1, queue_time(", res,
                                         "), 0)"), paste(got, "== 1")))
    so_far <- c("", "", "set", waited, paste0("queue_time(", res, ")"), paste(queued, "== 1"))
    given <- function(event) {
      list(replace(so_far, 1L, event),
           c(event, "", "set", queued, paste0("ifelse(leave_queue(", res, "), 0, ", queued, ")"),
             paste(queued, "== 1")),
           c(event, "", "release", res, take, in_state))
    }
    out <- list()
    seen <- character(0)
    leave <- c(setdiff(unname(enter[reached]), take), if (other) "other_death")
    for (k in seq_along(rows)) {
      e <- rows[[k]][1L]
      if (!(e %in% seen)) {
        if (identical(e, take)) out <- c(out, seized)
        if (e %in% leave) out <- c(out, given(e))
        if (identical(e, "horizon_end")) out <- c(out, list(replace(so_far, 1L, e)))
        seen <- c(seen, e)
      }
      out[[length(out) + 1L]] <- rows[[k]]
    }
    rows <- out
  }
  cell <- function(j) vapply(rows, \(r) r[j], character(1))
  reactions <- data.frame(event = cell(1L), strategy = cell(2L), action = cell(3L),
                          target = cell(4L), expression = cell(5L), condition = cell(6L))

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
      if (length(gained)) {
        paste0(". People can gain ", .pex_wizard_and(gained), " during the simulation (step 5): ",
               "the times of the moves, deaths and events they wait for are then drawn again ",
               "from the new risks, each person keeping their luck")
      },
      if (nrow(fc)) {
        paste0(". The move", if (nrow(fc) > 1L) "s", " ",
               .pex_wizard_and(paste("from", fc$from, "to", fc$to)), " follow",
               if (nrow(fc) == 1L) "s", " fitted curves (step 4), each person's own",
               if (nrow(fcc)) " at their covariates", ", drawn exactly (qcurve()) from the time ",
               "the person arrives in the state, with each strategy's hazard ratio; the curves' ",
               "parameters have no ranges, as a fit's uncertainty is joint: the Fit page adds ",
               "a fit's parameters with their correlations in their place")
      },
      if (!is.null(queue)) {
        paste0(". People moving to ", queue$state, " each need one of ", num(a$queue$units), " ",
               queue$name, ": with none free they wait in turn where they are, their other ",
               "moves still due, and the patients of a strategy share the ", queue$name,
               " on one clock, each event with random numbers of its own")
      },
      if (!is.null(p$lasting)) paste0(". S", substring(p$lasting, 2L)),
      ". Each answer is a parameter (5) whose description holds its question; the ",
      "calculations (5) turn the yearly numbers into rates, the items (6) hold each person's ",
      "values and the reactions (7) what each event changes. ",
      .pex_wizard_ranges_note(a$ranges)),
    settings = pex_settings(discount_costs = a$discount / 100,
                            discount_effects = a$discount / 100, wtp = a$wtp,
                            currency = p$currency, comparator = p$first, patients = a$patients,
                            state_item = state_item, constrained = !is.null(queue),
                            event_streams = !is.null(queue)),
    analysis_settings = pex_analysis_settings(wtp_max = .pex_curves_max(a$wtp)),
    strategies = strategies,
    parameters = p$pars[c("name", "description", "value", "dist", "min", "max", "dsa_low",
                          "dsa_high")],
    calculations = calculations,
    items = items,
    events = events,
    reactions = reactions,
    resources = if (!is.null(queue)) {
      data.frame(name = res, description = paste0(queue$name, ", each for one person in ",
                                                  queue$state, " (step 4)"),
                 kind = "units", expression = queue$units)
    },
    outcomes = data.frame(
      variable = c("utility", "care", if (treatment) "treatment", if (once) "one_off",
                   if (lost) "one_off_qaly", event_item, unname(ev_n),
                   if (!is.null(queue)) waited),
      kind = c("qaly", "cost", if (treatment) "cost", if (once) "cost", if (lost) "qaly",
               if (costly) "cost", rep("other", length(happening) + !is.null(queue))),
      accrual = c(rep("ongoing", 2L + treatment),
                  rep("instant", once + lost + costly + length(happening) + !is.null(queue))),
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
                             recycle0 = TRUE),
                      if (!is.null(queue)) {
                        paste0("Years waited for ", queue$name, " per person, counted when a ",
                               "place is given, when a person leaves the queue, or at the end")
                      })))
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

# A move's formula as its own chance, as if it were the only way out of its
# state: the first of competing_prob()'s chances, and rescale_competing()
# alone, as the builder writes its moves (D186).
.pex_wizard_own_chance <- function(e) {
  if (!is.call(e)) return(e)
  if (identical(e[[1L]], as.name("competing_prob"))) return(.pex_wizard_own_chance(e[[2L]]))
  if (length(e) > 1L) {
    for (j in 2:length(e)) e[[j]] <- .pex_wizard_own_chance(e[[j]])
  }
  if (identical(e[[1L]], as.name("rescale_competing")) && is.null(e$alone)) e$alone <- TRUE
  e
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
# being 1, and its coefficients in fitted curves 0, L42), and one that
# everybody has, for whom the numbers of steps 3 and
# 4, those of the people with none of the characteristics, hold for nobody.
.pex_wizard_trait_prompts <- function(a) {
  prompts <- character(0)
  for (t in a$traits) {
    share <- a$trait_shares[[t]]
    ratios <- c(a$trait_effects$hr[a$trait_effects$trait == t],
                a$trait_other[names(a$trait_other) == t],
                a$trait_event_effects$rr[a$trait_event_effects$trait == t],
                exp(a$curve_coefs$coefficient[a$curve_coefs$covariate == t]))
    gains <- (t %in% names(a$trait_gains) && isTRUE(a$trait_gains[[t]] > 0)) ||
      (t %in% names(a$trait_gain_events) && nzchar(a$trait_gain_events[[t]]))
    prompts <- c(prompts, if (share == 0 && !gains) {
      paste0("Step 5. Nobody has the characteristic ", t, " (0 of 100), so it changes nothing: ",
             "check the number, or remove it from step 3.")
    } else if (all(ratios == 1)) {
      paste0("Step 5. The characteristic ", t, " changes no risk, as its hazard ratios and rate ",
             "ratios are all 1 (a blank box is 1): give them, or remove it from step 3.")
    } else if (share == 100) {
      paste0("Step 5. Everyone has the characteristic ", t, " (100 of 100), so the numbers of ",
             "steps 3 and 4, which are those of the people with none of the characteristics, ",
             "hold for nobody", if (gains) ", and nobody gains it", ": check that this is what ",
             "you meant.")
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
