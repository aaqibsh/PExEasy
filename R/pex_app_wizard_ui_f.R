# The step-by-step builder: the review, the answers and its pages --------------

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
           "; average cost ", .pex_money(row$cost_undisc, set$currency), ".")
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
  move_at <- function(s, from, to, time_in_state, own = FALSE) {
    k <- which(applies(tr, s) & tr$from == from & tr$to == to)
    if (length(k) == 0L) return(0)
    e <- tr$expression[k[1L]]
    if (own) e <- deparse1(.pex_wizard_own_chance(.pex_parse(e, "Review")))
    value(e, set$cycle_length, time_in_state)
  }
  # The larger of a move's sizes in the first year in its state and after it,
  # as its own chance: a strategy that makes one move rarer leaves more
  # people to take the moves that compete with it, but does not make them
  # more common.
  move <- function(s, from, to) {
    max(move_at(s, from, to, 0, own = TRUE), move_at(s, from, to, 1, own = TRUE))
  }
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
    # of its own, of kind "other", in the order of the events, and then the
    # years waited for a place (D398).
    oc <- results$model$outcomes
    other_vars <- oc$variable[oc$kind == "other"]
    n_var <- stats::setNames(other_vars[seq_along(happening)], happening)
    queue <- nzchar(a$queue$state %||% "")
    count <- function(s, e) {
      out <- results$outcomes
      out$value_undisc[out$strategy == s & out$variable == n_var[[e]]]
    }
    waited <- function(s) {
      out <- results$outcomes
      out$value_undisc[out$strategy == s & out$variable == other_vars[length(other_vars)]]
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
             ")", .pex_wizard_events_fact(s, happening, count),
             if (queue) {
               paste0("; ", one(365.25 / 7 * waited(s)), " weeks waiting for ", a$queue$name,
                      " per person")
             },
             "; average cost ",
             .pex_money(row$cost_undisc, trimws(a$currency)), ".")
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
  # People who share places wait for each other, so fewer of them would wait
  # less (L47, D398): all of them run.
  if (nzchar(a$queue$state %||% "")) return(as.integer(a$patients))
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

# The dialogue ---------------------------------------------------------------------

# The answers of the dialogue, read through `get(id)`: boxes left blank are left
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
  # Moves given by fitted curves (L42), in a simulation: those whose curve is
  # chosen.
  move_curves <- if (sim) {
    pairs <- expand.grid(to = states, from = living, stringsAsFactors = FALSE)
    pairs <- pairs[pairs$from != pairs$to, c("from", "to")]
    dist <- vapply(seq_len(nrow(pairs)), function(i) {
      v <- text(get(.pex_wizard_id("wz_cd", pairs$from[i], pairs$to[i])))
      if (is.na(v)) "" else v
    }, "")
    pairs <- pairs[nzchar(dist), , drop = FALSE]
    dist <- dist[nzchar(dist)]
    spline <- dist %in% .pex_curve_splines
    raw <- function(prefix, i) get(.pex_wizard_id(prefix, pairs$from[i], pairs$to[i]))
    cell <- function(prefix) {
      vapply(seq_len(nrow(pairs)), function(i) {
        if (spline[i]) NA_real_ else box(.pex_wizard_id(prefix, pairs$from[i], pairs$to[i]))
      }, 0)
    }
    # The third and fourth parameters, written one after the other.
    more <- lapply(seq_len(nrow(pairs)), \(i) .pex_wizard_numbers(raw("wz_c34", i)))
    nth <- \(j) vapply(more, \(x) if (length(x) >= j) x[[j]] else NA_real_, 0)
    numbers <- \(prefix) vapply(seq_len(nrow(pairs)), function(i) {
      if (!spline[i]) return("")
      x <- .pex_wizard_numbers(raw(prefix, i))
      paste(vapply(x, \(v) format(v, digits = 15), ""), collapse = ", ")
    }, "")
    cure <- vapply(seq_len(nrow(pairs)), \(i) box(.pex_wizard_id("wz_cf", pairs$from[i],
                                                               pairs$to[i])), 0)
    cure[is.na(cure) & !is.nan(cure)] <- 0
    data.frame(from = pairs$from, to = pairs$to, dist = dist, a = cell("wz_ca"),
               b = cell("wz_cb"), c = nth(1L), d = nth(2L), cure = cure,
               mixture = vapply(seq_len(nrow(pairs)), \(i) {
                 !identical(text(raw("wz_ck", i)), "non_mixture")
               }, TRUE),
               gamma = numbers("wz_ca"), knots = numbers("wz_cb"))
  }
  up <- .pex_wizard_up(list(states = states, moves = moves, first_year = first_year,
                            move_curves = move_curves))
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
    # Moves given by fitted curves (L42), and their covariates' coefficients.
    move_curves = move_curves,
    curve_coefs = if (sim) {
      pairs <- expand.grid(to = states, from = living, stringsAsFactors = FALSE)
      pairs <- pairs[pairs$from != pairs$to, c("from", "to")]
      covariates <- c(if (!is.null(age)) "age", traits)
      grid <- data.frame(from = rep(pairs$from, each = length(covariates)),
                         to = rep(pairs$to, each = length(covariates)),
                         covariate = rep(covariates, times = nrow(pairs)))
      grid$coefficient <- vapply(seq_len(nrow(grid)), function(i) {
        box(.pex_wizard_id("wz_cc", grid$from[i], grid$to[i], grid$covariate[i]))
      }, 0)
      grid[!is.na(grid$coefficient), , drop = FALSE]
    },
    # A place people wait for (L47, D398).
    queue = if (sim) {
      list(state = text(get("wz_queue_state")), name = text(get("wz_queue_name")),
           units = number(get("wz_queue_units")))
    },
    moves = moves,
    first_year = first_year,
    event_rates = event_rates,
    effects = effects,
    event_effects = filled(data.frame(strategy = rep(others, times = length(happening)),
                                      event = rep(happening, each = length(others))),
                           "wz_rr", "rr"),
    traits = traits,
    trait_shares = named("wz_ts", traits),
    trait_gains = named("wz_tg", traits),
    trait_gain_events = {
      at <- vapply(traits, \(t) {
        v <- text(get(.pex_wizard_id("wz_tge", t)))
        if (is.na(v) || !(v %in% happening)) "" else v
      }, character(1))
      if (any(nzchar(at))) at[nzchar(at)]
    },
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

# A text box for numbers written one after another, such as a spline's
# gammas (L48), with the text it held, or the number sent to it.
.pex_wizard_text_box <- function(id, value, label) {
  v <- if (is.null(value) || length(value) != 1L || is.na(value)) "" else as.character(value)
  shiny::tags$input(id = id, type = "text", class = "form-control pex-wz-number", value = v,
                    "aria-label" = label)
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
  shiny::tagList(moves, first_year,
                 if (identical(a$type, "des")) .pex_wizard_move_curves_ui(a, get),
                 .pex_wizard_events_ui(a, get))
}

# The boxes of step 4 that a curve fitted on the Fit page fills for the move
# from `from` to `to` (L42, round 8; L48, round 8d): its distribution; its
# parameters in years (a fit in months, weeks or days converted by f, the
# units in a year: a scale divided by f, a rate and a Gompertz shape times
# it, a Weibull PH scale times f to the power of the shape, a meanlog or mu
# less log f, a spline's knots less log f with gamma0 plus gamma1 log f); a
# cure model's share cured, from its link; the coefficients of the
# covariates that are the age or a characteristic of step 3 (by name, in any
# case), blank for the others of step 3; and the move's yearly numbers
# blank. Or `error`.
.pex_wizard_fit_boxes <- function(x, from, to, age, traits) {
  if (!inherits(x, "pex_survival_fit")) {
    return(list(error = "Fit a curve on the Fit page, and choose it under Add to the model, first."))
  }
  cv <- x$curve
  fam <- .pex_wizard_curve_families
  dist <- cv$distribution
  if (!(dist %in% names(fam)) || isTRUE(cv$relative) || !is.null(cv$standardized)) {
    return(list(error = paste0(
      "The Fit page's curve is ", cv$label, ", which the builder does not take: choose a ",
      "curve without background hazards or standardisation, of a distribution of the list.")))
  }
  values <- stats::setNames(x$parameters$value, x$parameters$name)
  spline <- dist %in% .pex_curve_splines
  pars <- if (spline) {
    grep(paste0("^", cv$name, "_gamma[0-9]+$"), names(values), value = TRUE)
  } else {
    paste(cv$name, fam[[dist]]$pars, sep = "_")
  }
  # A cure model's cure fraction, on the scale of its link.
  link <- if (!is.null(cv$cure)) {
    c(logistic = "logit", probit = "probit", loglog = "loglog")[[cv$link %||% "logistic"]]
  }
  theta <- if (!is.null(link)) paste0(cv$name, "_", link, "_theta")
  covs <- setdiff(names(values), c(pars, theta))
  if (!is.null(theta) && any(startsWith(covs, paste0(theta, "_")))) {
    return(list(error = paste("The Fit page's cure model has covariates on its cure fraction,",
                              "which the builder does not take.")))
  }
  cov_names <- substring(covs, nchar(cv$name) + 2L)
  # A cure model's covariates of its curve are named after its location
  # parameter (y_scale_age).
  loc <- if (!spline && !is.na(fam[[dist]]$location)) fam[[dist]]$pars[fam[[dist]]$location]
  if (!is.null(cv$cure) && !is.null(loc)) {
    on_loc <- startsWith(cov_names, paste0(loc, "_"))
    cov_names[on_loc] <- substring(cov_names[on_loc], nchar(loc) + 2L)
  }
  if (!spline && any(startsWith(cov_names, paste0(fam[[dist]]$pars, "_")))) {
    return(list(error = paste("The Fit page's curve has covariates on its shape as well, which",
                              "the builder does not take.")))
  }
  covariates <- c(if (!.pex_wizard_none(age)) "age", traits)
  key <- tolower(c(if (!.pex_wizard_none(age)) "age", .pex_wizard_key(traits, "characteristic")))
  hit <- match(tolower(cov_names), key)
  hit[is.na(hit)] <- match(tolower(cov_names[is.na(hit)]), tolower(covariates))
  if (anyNA(hit)) {
    return(list(error = paste0(
      "The covariate ", cov_names[is.na(hit)][1L], " of the Fit page's curve is neither the age ",
      "nor a characteristic of step 3: add a characteristic of that name (whether a person ",
      "has it), or fit the curve without it.")))
  }
  f <- c(years = 1, months = 12, weeks = 365.25 / 7, days = 365.25)[[cv$unit]]
  v <- unname(values[pars])
  if (spline) {
    knots <- cv$knots - log(f)
    v[1L] <- v[1L] + v[2L] * log(f)
  } else {
    switch(dist,
           exponential = , gamma = v[length(v)] <- v[length(v)] * f,
           weibull = , loglogistic = v[2L] <- v[2L] / f,
           weibull_ph = v[2L] <- v[2L] * f^v[1L],
           gompertz = v <- v * f,
           lognormal = , gengamma = , genf = v[1L] <- v[1L] - log(f),
           polyweibull = v[c(2L, 4L)] <- v[c(2L, 4L)] / f)
  }
  write <- \(x) paste(vapply(x, \(v) format(v, digits = 15), ""), collapse = ", ")
  id <- .pex_wizard_id
  out <- list()
  out[[id("wz_cd", from, to)]] <- dist
  out[[id("wz_ca", from, to)]] <- if (spline) write(v) else v[1L]
  out[[id("wz_cb", from, to)]] <- if (spline) write(knots) else if (length(v) >= 2L) v[2L] else ""
  out[[id("wz_c34", from, to)]] <- if (!spline && length(v) > 2L) write(v[-(1:2)]) else ""
  out[[id("wz_cf", from, to)]] <- if (is.null(theta)) "" else {
    th <- values[[theta]]
    switch(link, logit = stats::plogis(th), probit = stats::pnorm(th), loglog = exp(-exp(th)))
  }
  out[[id("wz_ck", from, to)]] <- if (identical(cv$cure, "non_mixture")) "non_mixture" else "mixture"
  coef <- stats::setNames(as.list(rep("", length(covariates))), covariates)
  coef[covariates[hit]] <- as.list(unname(values[covs]))
  for (k in seq_along(covariates)) out[[id("wz_cc", from, to, covariates[k])]] <- coef[[k]]
  out[[id("wz_mv", from, to)]] <- ""
  out[[id("wz_fy", from, to)]] <- ""
  list(values = out, note = paste0(
    "The move from ", from, " to ", to, " now follows the Fit page's ", cv$label, " curve",
    if (!is.null(cv$cure)) paste0(" (a ", sub("_", "-", cv$cure), " cure model)"),
    if (f != 1) paste0(", converted from ", cv$unit, " to years"), ".",
    if (f == 1 && is.null(cv$cure)) {
      paste0(" After Create, name the fit ", .pex_wizard_key(from, "state"), "_",
             .pex_wizard_key(to, "state"), " on the Fit page and add its parameters to the ",
             "model to bring their joint uncertainty in.")
    }))
}

# Step 4 of a simulation, in a section that opens on a click (open when it
# holds a curve): the moves given by fitted curves in place of yearly
# numbers (L42), each with its distribution, its two parameters and the
# coefficients of the age when the curve starts and of each characteristic
# of step 3, as the fit reports them.
.pex_wizard_move_curves_ui <- function(a, get) {
  living <- .pex_wizard_living(a)
  pairs <- expand.grid(to = a$states, from = living, stringsAsFactors = FALSE)
  pairs <- pairs[pairs$from != pairs$to, c("from", "to")]
  covariates <- c(if (!.pex_wizard_none(a$age)) "age", a$traits)
  fam <- .pex_wizard_curve_families
  choices <- c("Yearly number" = "",
               stats::setNames(names(fam), vapply(fam, function(f) {
                 if (f$pars[1L] == "gammas") return(paste0(f$label, " (gammas; knots on log time)"))
                 p <- f$pars
                 paste0(f$label, " (", paste(p[seq_len(min(2L, length(p)))], collapse = ", "),
                        if (length(p) > 2L) paste0("; ", paste(p[-(1:2)], collapse = ", ")), ")")
               }, "")))
  cols <- c("Curve", "First parameter", "Second parameter", "Third and fourth", "Cured share",
            "Cure", ifelse(covariates == "age", "Age (per year)", covariates))
  shiny::tags$details(
    open = if (nrow(a$move_curves)) NA,
    shiny::tags$summary("Moves given by fitted curves, with each person's covariates (optional)"),
    shiny::div(class = "pex-inline",
               shiny::selectInput("wz_fill_move", "Move to fill from the Fit page's curve",
                                  stats::setNames(paste(pairs$from, pairs$to, sep = "\t"),
                                                  paste(pairs$from, "to", pairs$to)),
                                  width = "16rem"),
               shiny::actionButton("wz_fill", "Fill from the Fit page",
                                   class = "btn-outline-secondary btn-sm")),
    .pex_wizard_table(
      paste("A move can follow a fitted curve in place of its yearly number: its distribution",
            "and parameters in years from when the person arrives in the state (or the start),",
            "in the order the list shows (a spline's gammas and its knots each as numbers",
            "separated by commas); a share of people cured, who never make the move, if the fit",
            "is a cure model; and the coefficients of the covariates on its location parameter",
            "(the scale, rate, meanlog, mu or a spline's gamma0) as the fit reports them, such",
            "as flexsurv's estimates: each person's curve is then their own, at their age when",
            "it starts and with the characteristics they have. A blank coefficient is 0. Leave",
            "the move's yearly number blank."),
      paste(pairs$from, "to", pairs$to), cols,
      function(i, j) {
        from <- pairs$from[i]
        to <- pairs$to[i]
        if (j == 1L) {
          id <- .pex_wizard_id("wz_cd", from, to)
          chosen <- get(id)
          return(shiny::selectInput(
            id, shiny::span(class = "visually-hidden",
                            paste("The fitted curve of the move from", from, "to", to)),
            choices, if (is.character(chosen) && length(chosen) == 1L && chosen %in% names(fam))
              chosen else "", width = "100%"))
        }
        if (j <= 4L) {
          id <- .pex_wizard_id(c("wz_ca", "wz_cb", "wz_c34")[j - 1L], from, to)
          return(.pex_wizard_text_box(id, get(id), paste(
            c("The first", "The second", "The third and fourth")[j - 1L],
            "parameters of the fitted curve of the move from", from, "to", to)))
        }
        if (j == 5L) {
          id <- .pex_wizard_id("wz_cf", from, to)
          return(.pex_wizard_number(id, .pex_wizard_value(get(id)), paste(
            "The share of people cured, who never move from", from, "to", to)))
        }
        if (j == 6L) {
          id <- .pex_wizard_id("wz_ck", from, to)
          chosen <- get(id)
          return(shiny::selectInput(
            id, shiny::span(class = "visually-hidden",
                            paste("The kind of cure model of the move from", from, "to", to)),
            c("Mixture" = "mixture", "Non-mixture" = "non_mixture"),
            if (identical(chosen, "non_mixture")) "non_mixture" else "mixture",
            width = "100%"))
        }
        cov <- covariates[j - 6L]
        id <- .pex_wizard_id("wz_cc", from, to, cov)
        .pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
          "The coefficient of ", if (cov == "age") "the age, per year," else
            paste("having the characteristic", cov), " in the fitted curve of the move from ",
          from, " to ", to))
      }))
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
    # Characteristics that people gain during the simulation (L47, D390).
    .pex_wizard_table(
      paste("Do people gain a characteristic during the simulation, in any state? From when a",
            "person gains it, its ratios hold for them, and the times of the moves, deaths and",
            "events they wait for are drawn again from the new risks, each person keeping their",
            "luck. A blank box is never."),
      traits, c("Of 100 without it, gain it in a year", if (length(happening)) "Gain it at"),
      function(i, j) {
        if (j == 1L) {
          id <- .pex_wizard_id("wz_tg", traits[i])
          return(.pex_wizard_number(id, .pex_wizard_value(get(id)), paste0(
            "Of 100 people without the characteristic ", traits[i], ", how many gain it in a ",
            "year?")))
        }
        id <- .pex_wizard_id("wz_tge", traits[i])
        chosen <- get(id)
        shiny::selectInput(
          id, shiny::span(class = "visually-hidden",
                          paste("The event at which people gain the characteristic", traits[i])),
          c("No event" = "", stats::setNames(happening, paste("Each", happening))),
          if (is.character(chosen) && length(chosen) == 1L && chosen %in% happening) chosen else "",
          width = "100%")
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

# The dialogue, its boxes holding the answers that `get(id)` gives, if any.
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
  # The states people can wait for a place in (L47, D398).
  waits <- setdiff(living, start)
  qstate <- text("wz_queue_state", "")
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
                              "people have it at the start, whether they gain it during the",
                              "simulation, and how it changes each risk. A limit on how many can",
                              "be treated at once is added after Create on the simulation's own",
                              "pages (resources)."),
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
             shiny::uiOutput("wz_moves"),
             # A place people wait for (L47, D398).
             sim_only(
               intro("A place people wait for, if any: a state whose people each need one of a",
                     "number of places, such as beds. With none free, people wait in turn",
                     "where they are, and can still move elsewhere or die while they wait."),
               shiny::div(class = "pex-inline",
                          shiny::selectInput("wz_queue_state", "State that needs a place",
                                             c("None" = "", stats::setNames(waits, waits)),
                                             selected = if (qstate %in% waits) qstate else "",
                                             width = "16rem"),
                          shiny::textInput("wz_queue_name", "The places, such as Beds",
                                           text("wz_queue_name", ""), width = "12rem"),
                          .pex_wizard_field("wz_queue_units", number("wz_queue_units", NULL),
                                            "How many places")))),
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

# The dialogue's server part. It returns its step, its message and its review
# for the tests. `engine`, on the website, gives its simulation engine
# (`info()`, .pex_web_engine_info()'s) and installs it (`ready()`, TRUE once
# installed; D181). `fitted()` gives the curve chosen on the Fit page, which
# fills a move's boxes of step 4 (L42).
.pex_wizard_server <- function(input, output, session, replace_model, engine = NULL,
                               fitted = NULL) {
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
  # The states people can wait for a place in: the living ones but the start
  # (L47, D398).
  # A curve fitted on the Fit page fills a move's boxes of step 4 (L42).
  shiny::observeEvent(input$wz_fill, {
    move <- strsplit(input$wz_fill_move %||% "", "\t", fixed = TRUE)[[1L]]
    if (length(move) != 2L) return()
    age <- suppressWarnings(as.numeric(input$wz_age %||% NA))
    res <- .pex_wizard_fit_boxes(if (is.function(fitted)) fitted(), move[1L], move[2L],
                                 if (length(age) == 1L) age else NA, .pex_lines(input$wz_traits))
    if (!is.null(res$error)) return(shiny::showNotification(res$error, type = "warning"))
    for (id in names(res$values)) session$sendInputMessage(id, list(value = res$values[[id]]))
    shiny::showNotification(res$note, type = "message")
  })
  shiny::observeEvent(list(input$wz_states, input$wz_start), {
    living <- .pex_lines(input$wz_states)
    waits <- setdiff(living[-length(living)], input$wz_start)
    chosen <- input$wz_queue_state
    shiny::updateSelectInput(session, "wz_queue_state",
                             choices = c("None" = "", stats::setNames(waits, waits)),
                             selected = if (isTRUE(chosen %in% waits)) chosen else "")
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
