# The live workbook of a patient-level simulation (D384, stage 6): the random
# numbers of PExEasy's run, recorded so that the workbook's macro can replay
# them, the sheets of the macro's inputs and results, and the macro's code
# made from the model's formulas.

# While a recording or a replay is active (.pex_sim_state$rec), the
# translation of the simulation's formulas wraps each draw.
.pex_sim_state <- new.env(parent = emptyenv())

# The arguments of each function of formulas that draws random numbers: the
# engine's own (.pex_warden(), which the web version has once it has installed
# its engine), or R's.
.pex_sim_formals <- function(fname) {
  own <- get0(fname, envir = .pex_warden(), mode = "function", inherits = FALSE)
  if (!is.null(own)) return(formals(own))
  if (fname == "mvrnorm") return(formals(function(n = 1, mu, Sigma, tol = 1e-06,
                                                  empirical = FALSE, EISPACK = FALSE) NULL))
  formals(get(fname, envir = asNamespace(if (fname %in% c("sample", "sample.int")) "base" else
    "stats")))
}

# `e` with each draw wrapped in a function with the draw's own arguments, so
# that they are evaluated as the draw evaluates them: recording, the draw is
# made and logged with its arguments; replaying, the next recorded value is
# returned.
.pex_draws_logged <- function(e) {
  if (!is.call(e)) return(e)
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_draws_logged(e[[j]])
  }
  fn <- e[[1L]]
  fname <- if (is.symbol(fn)) as.character(fn) else if (is.call(fn) && length(fn) == 3L &&
                                                         identical(fn[[1L]], as.name("::"))) {
    as.character(fn[[3L]])
  } else {
    ""
  }
  if (fname == "random_stream") return(as.call(c(list(quote(.pex_sim_stream)), as.list(e)[-1L])))
  if (!fname %in% c(.pex_des_random_funs, names(.pex_des_seeded))) return(e)
  args <- .pex_sim_formals(fname)
  named <- setdiff(names(args), "...")
  pass <- lapply(names(args), as.name)
  names(pass) <- ifelse(names(args) == "...", "", names(args))
  # Each argument's value once the draw has run: a missing one without a
  # default is NULL.
  values <- lapply(named, function(a) {
    v <- as.name(a)
    if (identical(args[[a]], quote(expr = ))) bquote(if (!missing(.(v))) .(v)) else v
  })
  names(values) <- named
  if ("..." %in% names(args)) values <- c(values, list(quote(...)))
  logged <- as.call(c(list(as.name("list")), values))
  # sample() and sample.int() with probabilities draw from uniforms (R's
  # ProbSampleReplace(), ProbSampleNoReplace() and Walker's method), which the
  # recording gets by drawing them again from the state before the draw.
  if (fname %in% c("sample", "sample.int")) {
    n <- if (fname == "sample") quote(if (length(x) == 1L && is.numeric(x) && x >= 1) x else
      length(x)) else quote(n)
    logged <- bquote(c(.(logged), list(.u = if (!is.null(prob)) {
      if (is.null(.before)) stop("the random numbers' state before a draw is missing", call. = FALSE)
      .after <- get(".Random.seed", envir = globalenv())
      assign(".Random.seed", .before, envir = globalenv())
      .u <- .pex_sim_prob_u(length(.value), .(n), prob, replace)
      assign(".Random.seed", .after, envir = globalenv())
      .u
    })))
  }
  # R's state before a draw whose number of uniforms depends on its
  # parameters, from which the macro draws it again as R does when an input
  # changes them, and before any other draw that took no uniform (R's
  # shortcuts, such as a standard deviation of 0), which other parameters can
  # make take some (D396).
  always <- fname %in% .pex_sim_before_funs
  logged <- bquote(c(.(logged), local({
    .nodraw <- identical(.before, get0(".Random.seed", envir = globalenv()))
    list(.state = if (.(always) || .nodraw) .before, .nodraw = .nodraw)
  })))
  body <- bquote({
    if (identical(.pex_sim_state$rec$mode, "replay")) {
      .(as.call(c(list(as.name("list")), values)))
      return(.pex_sim_draw(.(fname), NULL, parent.frame()))
    }
    .before <- get0(".Random.seed", envir = globalenv())
    .value <- .(as.call(c(list(fn), pass)))
    .pex_sim_draw(.(fname), .(logged), parent.frame(), .value)
  })
  as.call(c(list(call("(", call("function", as.pairlist(args), body))), as.list(e)[-1L]))
}

# WARDEN's random_stream() with its numbers recorded (or replayed) where it is
# made, and again where draw_n() makes it again once they run out (with the
# patient and strategy of the formula that called draw_n()).
.pex_sim_stream <- function(stream_size = 100, strict = FALSE) {
  where <- parent.frame()
  replay <- identical(.pex_sim_state$rec$mode, "replay")
  s <- get("random_stream", envir = .pex_warden(), mode = "function")(stream_size, strict)
  s$stream <- if (replay) .pex_sim_draw("random_stream", NULL, where) else
    .pex_sim_draw("random_stream", list(stream_size = stream_size), where, s$stream)
  s$generate_stream <- function(size = s$stream_size) {
    at <- parent.frame(2L)
    s$stream <- if (replay) .pex_sim_draw("random_stream", NULL, at) else
      .pex_sim_draw("random_stream", list(stream_size = size), at, stats::runif(size))
  }
  s
}

# A draw made through the recording or the replay, with its run, patient and
# strategy as WARDEN names them where the draw is made (`where`).
.pex_sim_draw <- function(fname, args, where, value) {
  rec <- .pex_sim_state$rec
  key <- list(run = get0("simulation", envir = where, ifnotfound = NA),
              patient = get0("pat_i", envir = where, ifnotfound = NA),
              strategy = as.character(get0("arm", envir = where, ifnotfound = NA)))
  if (identical(rec$mode, "replay")) {
    k <- rec$next_row
    row <- rec$rows[[k]]
    if (is.null(row) || !identical(row$fname, fname) || !identical(row$key, key)) {
      stop("The replay of the recorded draws went out of step at draw ", k, ".", call. = FALSE)
    }
    rec$next_row <- k + 1L
    return(row$value)
  }
  rec$rows[[length(rec$rows) + 1L]] <- list(fname = fname, key = key, args = args,
                                            value = value, part = .pex_sim_part())
  if (isTRUE(rec$streams)) .pex_sim_stream_state(rec, key)
  value
}

# The functions of formulas whose draws take a number of uniforms that depends
# on their parameters (R's rejection algorithms, and R_unif_index() in
# sample()), whose state before each draw the recording keeps (D396).
.pex_sim_before_funs <- c("rgamma", "rbeta", "rpois", "rbinom", "rnbinom", "sample",
                          "sample.int", "rgamma_mse", "rbeta_mse", "draw_tte")
.pex_sim_before_names <- c("rgamma", "rbeta", "rpois", "rbinom", "rnbinom", "sample.int",
                           "rgamma_mse", "rbeta_mse", "draw_tte gamma", "draw_tte beta")

# The part of a patient's draws a draw belongs to, each drawn by R from a
# stream of its own (D103): 1 the patient's items, 2 the strategy's items, 3
# its events (the start and the reactions; with each event's own random
# numbers, D397, the reactions to the k-th event are part 3 + k); 0 the run's
# items.
.pex_sim_part <- function() {
  ctx <- dynGet(".warden_ctx", ifnotfound = NULL)
  stage <- if (is.environment(ctx)) ctx$last$stage
  if (!is.character(stage) || length(stage) != 1L) return(0L)
  if (identical(stage, "Error in engine:event reaction")) {
    parts <- .pex_sim_state$rec$event_parts
    k <- if (!is.null(parts)) parts[as.character(ctx$last$event)]
    return(if (length(k) == 1L && !is.na(k)) unname(k) else 3L)
  }
  switch(stage, "Error in setup:common_pt_inputs" = 1L, "Error in setup:unique_pt_inputs" = 2L,
         "Error in setup:initiate_evt" = 3L, 0L)
}

# Where each patient's random numbers go on past those recorded (stage 9a):
# the draws of a patient's events come in order from the stream of its
# events, so R's L'Ecuyer-CMRG state after its last one (with inversion for
# normal values and rejection for sample(), R's defaults) is where R would
# draw what an input adds, which the macro draws as R does.
.pex_sim_event_stages <- c("Error in setup:initiate_evt", "Error in engine:event reaction")
# Whether a state of R's generator (.Random.seed) is L'Ecuyer-CMRG's with
# inversion for normal values and rejection for sample(), as the macro draws:
# its first element 10407, plus 100,000 times the kind of binomial draws that
# R 4.7 adds (rbinom()'s BTPE algorithm fixed, 110407 by default).
.pex_sim_lecuyer <- function(seed) length(seed) == 7L && isTRUE(seed[1L] %% 100000L == 10407L)
.pex_sim_stream_state <- function(rec, key) {
  ctx <- dynGet(".warden_ctx", ifnotfound = NULL)
  if (!is.environment(ctx) || !isTRUE(ctx$last$stage %in% .pex_sim_event_stages)) {
    return(invisible())
  }
  seed <- get0(".Random.seed", envir = globalenv())
  if (.pex_sim_lecuyer(seed)) {
    # Kept for each part of the events (D397): the patient, its strategy and
    # the part, apart.
    assign(paste(key$patient, key$strategy, .pex_sim_part(), sep = "\037"), seed[-1L],
           envir = rec$cont)
  }
  invisible()
}

# The base case of a simulation with each draw recorded (`replay` NULL), or
# replayed from a recording: the engine's output and the draws, in order.
.pex_sim_record <- function(model, replay = NULL) {
  rec <- new.env(parent = emptyenv())
  rec$rows <- if (is.null(replay)) list() else replay
  rec$mode <- if (is.null(replay)) "record" else "replay"
  rec$next_row <- 1L
  # Each patient's stream past its draws (patients who share resources too,
  # whose engine keeps each one's stream between its events; D396).
  rec$streams <- is.null(replay)
  rec$cont <- new.env(parent = emptyenv())
  # Each event's own random numbers (D397): the part of each event's reactions.
  rec$event_parts <- if (isTRUE(model$settings$event_streams)) {
    stats::setNames(3L + seq_along(model$events$name), model$events$name)
  }
  .pex_sim_state$rec <- rec
  on.exit(rm("rec", envir = .pex_sim_state))
  prep <- .pex_prepare(model)
  out <- .pex_des_engine(prep, rbind(.pex_base_values(model)), "base case", keep_patients = TRUE)
  if (identical(rec$mode, "replay") && rec$next_row != length(replay) + 1L) {
    stop("The replay used ", rec$next_row - 1L, " of the ", length(replay), " recorded draws.",
         call. = FALSE)
  }
  streams <- as.list(rec$cont, sorted = TRUE)
  # Where each part of each patient's events starts, for the parts that drew
  # nothing in PExEasy's run, which a changed run can make draw (D396, D397).
  if (isTRUE(rec$streams)) {
    starts <- .pex_sim_part_starts(model, prep$seed, prep$patients)
    streams <- c(streams, starts[setdiff(names(starts), names(streams))])
  }
  list(out = out, draws = rec$rows, streams = streams)
}

# The state of R's generator where each part of each patient's events starts:
# patient i's stream is the i-th after set.seed(seed) (L'Ecuyer-CMRG, D103),
# its events draw from its first substream and, with each event's own random
# numbers, the reactions to the k-th event from its substream 1 + (the
# strategies) + k (D397); keyed as the recording keys the streams.
.pex_sim_part_starts <- function(model, seed, npats) {
  kind <- RNGkind()
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    RNGkind(kind[1L], kind[2L], kind[3L])
    if (had) assign(".Random.seed", old, envir = globalenv()) else
      if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
        rm(".Random.seed", envir = globalenv())
      }
  })
  RNGkind("L'Ecuyer-CMRG")
  set.seed(seed)
  s <- get(".Random.seed", envir = globalenv())
  strategies <- model$strategies$name
  n_events <- if (isTRUE(model$settings$event_streams)) nrow(model$events) else 0L
  # The web version's sources name no package but its own (D113).
  next_stream <- getExportedValue("parallel", "nextRNGStream")
  next_sub <- getExportedValue("parallel", "nextRNGSubStream")
  out <- list()
  for (i in seq_len(npats)) {
    s <- next_stream(s)
    e <- next_sub(s)
    parts <- list(e)
    if (n_events > 0L) {
      sub <- e
      for (j in seq_along(strategies)) sub <- next_sub(sub)
      for (k in seq_len(n_events)) {
        sub <- next_sub(sub)
        parts[[k + 1L]] <- sub
      }
    }
    for (st in strategies) {
      for (j in seq_along(parts)) {
        out[[paste(i, st, 2L + j, sep = "\037")]] <- parts[[j]][-1L]
      }
    }
  }
  out
}

# Random numbers ---------------------------------------------------------------------------

# Each draw's effective parameters and kind of standard value (D384, stage 6):
# u, a uniform (for discrete draws the middle of the value's step of the
# distribution function); z, a standard normal value; h, a cumulative hazard
# (a standard exponential value); l, a standard logistic value; g, the value
# of the distribution function, for draws that R does not make by inversion;
# w, the place k + u in 0 to n of a draw by Walker's method (sample() with
# probabilities, below).
# A changed parameter gives the value from the standard value by the
# distribution's inverse, which for u, z, h and l is the value R draws.
.pex_sim_kinds <- list(
  runif = "u", rnorm = "z", rlnorm = "z", rexp = "h", rweibull = "h", rweibullPH = "h",
  rgompertz = "h", rllogis = "h", rlogis = "l", rbinom = "u", rpois = "u", rgamma = "g",
  random_stream = "u", rcond_gompertz = "h", rnbinom = "u", `draw_tte poisgamma` = "r",
  `sample.int prob` = "u", rbeta_mse = "g", rgamma_mse = "g",
  rbeta = "g", sample.int = "u", `draw_tte exp` = "h", `draw_tte weibull` = "h",
  `draw_tte weibullPH` = "h", `draw_tte llogis` = "h", `draw_tte gompertz` = "h",
  `draw_tte lnorm` = "z", `draw_tte norm` = "z", `draw_tte gamma` = "g", `draw_tte beta` = "g")

# The name of a recorded draw (draw_tte() with its distribution) and its
# parameters: a list of the function's name, kind and up to three parameter
# vectors.
.pex_sim_params <- function(fname, a) {
  bt <- function(default) if (is.null(a$beta_tx)) default else a$beta_tx
  out <- switch(fname,
    runif = list(a$min, a$max), random_stream = list(0, 1), rnorm = list(a$mean, a$sd),
    rlnorm = list(a$meanlog, a$sdlog),
    rexp = list(a$rate), rweibull = list(a$shape, a$scale), rweibullPH = list(a$shape, a$scale),
    rgompertz = list(a$shape, a$rate), rllogis = list(a$shape, a$scale),
    # WARDEN's Gompertz draw after a lower bound: a Gompertz draw by inversion
    # with the rate times exp(shape * lower bound).
    rcond_gompertz = list(a$shape, a$rate * exp(a$shape * a$lower_bound)),
    rlogis = list(a$location, a$scale), rbinom = list(a$size, a$prob), rpois = list(a$lambda),
    # With mu, R draws by rnbinom_mu(), whose mean the macro needs as given.
    rnbinom = c(list(a$size, if (is.null(a$mu)) a$prob else a$size / (a$size + a$mu)),
                if (!is.null(a$mu)) list(a$mu)),
    rgamma = list(a$shape, a$scale),
    # WARDEN's beta and gamma draws from a mean and standard error.
    rbeta_mse = , rgamma_mse = list(a$mean_v, a$se),
    rbeta = list(a$shape1, a$shape2), sample.int = list(a$n, a$size, as.numeric(a$replace)),
    `sample.int prob` = list(a$n, a$size %||% a$n, as.numeric(isTRUE(a$replace))),
    draw_tte = switch(a$dist,
      exp = list(exp(a$coef1 + log(bt(1)))),
      weibull = , weibullPH = , llogis = list(exp(a$coef1), exp(a$coef2 + log(bt(1)))),
      gompertz = list(a$coef1, exp(a$coef2 + log(bt(1)))),
      lnorm = list(a$coef1 - log(bt(1)), exp(a$coef2)), norm = list(a$coef1 - bt(0), a$coef2),
      gamma = list(exp(a$coef1), exp(a$coef2 + log(bt(1)))),
      # Event times of a Poisson-gamma process, replayed as recorded.
      poisgamma = list(a$coef1, a$coef2, a$obs_time %||% 1),
      beta = list(a$coef1, a$coef2)))
  name <- if (fname == "draw_tte") paste("draw_tte", a$dist) else fname
  # A seeded draw's seed as its third parameter (none of them has a third),
  # so that the macro draws again from the seed's stream when it changes
  # (D396); the seed of event times of a Poisson-gamma process is their
  # standard value.
  if (!is.null(a$seed) && name != "draw_tte poisgamma" && length(out) <= 2L) {
    out <- c(out, rep(list(NA_real_), 2L - length(out)), list(a$seed))
  }
  list(name = name, kind = if (name %in% names(.pex_sim_kinds)) .pex_sim_kinds[[name]], p = out)
}

# The standard values of the values `x` drawn by `name` with parameters `p`
# (vectors as long as x), as .pex_sim_kinds describes them.
.pex_sim_standard <- function(name, x, p) {
  base <- sub("^draw_tte ", "", name)
  p1 <- p[[1L]]
  p2 <- if (length(p) > 1L) p[[2L]]
  switch(base,
    runif = ifelse(p2 > p1, (x - p1) / (p2 - p1), 0.5),
    random_stream = x,
    rnorm = , norm = ifelse(p2 > 0, (x - p1) / p2, 0),
    rlnorm = , lnorm = ifelse(p2 > 0, (log(x) - p1) / p2, 0),
    rexp = , exp = x * p1,
    rweibull = , weibull = (x / p2)^p1,
    rweibullPH = , weibullPH = p2 * x^p1,
    rgompertz = , gompertz = , rcond_gompertz = ifelse(p1 == 0, p2 * x, p2 / p1 * expm1(p1 * x)),
    rllogis = , llogis = log1p((x / p2)^p1),
    rlogis = (x - p1) / p2,
    rbinom = (stats::pbinom(x - 1, p1, p2) + stats::pbinom(x, p1, p2)) / 2,
    rpois = (stats::ppois(x - 1, p1) + stats::ppois(x, p1)) / 2,
    rnbinom = (stats::pnbinom(x - 1, p1, p2) + stats::pnbinom(x, p1, p2)) / 2,
    poisgamma = rep(NA_real_, length(x)),
    rgamma = stats::pgamma(x, p1, scale = p2),
    gamma = stats::pgamma(x, p1, p2),
    rbeta_mse = {
      shape1 <- ((1 - p1) / p2^2 - 1 / p1) * p1^2
      ifelse(p2 == 0, 0.5, stats::pbeta(x, shape1, shape1 * (1 / p1 - 1)))
    },
    rgamma_mse = ifelse(p2 == 0 | p1 == 0, 0.5, stats::pgamma(x, p1^2 / p2^2, scale = p2^2 / p1)),
    rbeta = , beta = stats::pbeta(x, p1, p2))
}

# The uniforms of a draw of sample.int(n, size, replace): R's draw without
# replacement takes, for each value, a place among those left (as a partial
# Fisher-Yates shuffle), and the uniform is the middle of that place's share.
.pex_sim_sample_u <- function(n, size, replace, value) {
  # With replacement, and R's draw by hashing of a few values from more than
  # 1e7, each value is one uniform's place.
  if (replace || size < 2L || (n > 1e7 && size <= n / 2)) return((value - 0.5) / n)
  left <- seq_len(n) - 1L
  at <- left
  m <- n
  u <- numeric(size)
  for (i in seq_len(size)) {
    j <- at[value[i]]
    u[i] <- (j + 0.5) / m
    last <- left[m]
    left[j + 1L] <- last
    at[last + 1L] <- j
    m <- m - 1L
  }
  u
}

# Whether R draws n values with these probabilities by Walker's alias method:
# with replacement from more than 200 likely values (R's do_sample()).
.pex_sim_walker <- function(n, prob, replace) {
  p <- as.numeric(prob)
  isTRUE(replace) && sum(n * (p / sum(p[p > 0])) > 0.1) > 200
}

# The random numbers of m values drawn from 1 to n with probabilities, drawn
# again from the state before the draw: a uniform for each value, or for
# Walker's method each value's place k + u, from R_unif_index(n) (bits of
# uniforms, rejected beyond n) and a uniform, as R's walker_ProbSampleReplace()
# draws them by default (in the sampling "Rounding", a uniform times n).
.pex_sim_prob_u <- function(m, n, prob, replace) {
  if (!.pex_sim_walker(n, prob, replace)) return(stats::runif(m))
  if (identical(RNGkind()[3L], "Rounding")) return(stats::runif(m) * n)
  bits <- ceiling(log2(n))
  vapply(seq_len(m), function(i) {
    repeat {
      v <- 0
      for (b in seq(0, bits, by = 16)) v <- 65536 * v + floor(stats::runif(1L) * 65536)
      v <- v %% 2^bits
      if (v < n) break
    }
    v + stats::runif(1L)
  }, 1)
}

# The sheet of the recorded draws: a row for each value drawn, in the order
# of the run, with the draw's patient (NA in the run's items), strategy (NA
# in the items of the run and of patients), number in its patient and
# strategy, function, count, parameters, value, standard value and kind.
.pex_sim_rows <- function(draws) {
  # A draw of event times (draw_tte()'s "poisgamma") gives a list of one
  # patient's times, and a row of no values where there are none.
  times <- function(d) identical(d$fname, "draw_tte") && identical(d$args$dist, "poisgamma")
  for (j in seq_along(draws)) {
    if (times(draws[[j]])) {
      v <- draws[[j]]$value
      if (!is.list(v) || length(v) != 1L) {
        stop("pex_write_xlsx(live = TRUE): the simulation draws event times of a Poisson-gamma ",
             "process for more than one at once, which the workbook's macro does not make yet.",
             call. = FALSE)
      }
      draws[[j]]$value <- as.numeric(v[[1L]])
    }
  }
  n_rows <- sum(vapply(draws, \(d) max(length(d$value), as.integer(times(d))), 1L))
  # Plain vectors, filled in place (a data frame's columns would be copied at
  # each assignment).
  patient <- draw <- count <- rep(NA_integer_, n_rows)
  strategy <- fn <- kind <- rep(NA_character_, n_rows)
  p1 <- p2 <- p3 <- value <- standard <- rep(NA_real_, n_rows)
  part <- rep(0L, n_rows)
  before_row <- integer(0)
  before_state <- list()
  r <- 0L
  group <- ""
  k <- 0L
  for (d in draws) {
    # sample() can draw text, whose places below are the values kept.
    x <- if (is.character(d$value)) rep(NA_real_, length(d$value)) else as.numeric(d$value)
    m <- length(x)
    none <- m == 0L && times(d)
    if (none) {
      x <- NA_real_
      m <- 1L
    }
    if (m == 0L) next
    key <- paste(d$key$patient, d$key$strategy)
    k <- if (identical(key, group)) k + 1L else 1L
    group <- key
    a <- d$args
    if (d$fname == "sample") {
      one <- length(a$x) == 1L && is.numeric(a$x) && a$x >= 1
      n <- if (one) floor(a$x) else length(a$x)
      if (!one) {
        if (anyDuplicated(a$x)) {
          stop("pex_write_xlsx(live = TRUE): the simulation draws with sample() from values ",
               "that repeat, which the workbook's macro does not make yet.", call. = FALSE)
        }
        x <- match(d$value, a$x)
      }
      d$fname <- "sample.int"
      a <- list(n = n, size = a$size %||% n, replace = isTRUE(a$replace), prob = a$prob, .u = a$.u,
                .state = a$.state, .nodraw = a$.nodraw)
    }
    # With probabilities: the uniforms R drew, from which the macro draws as
    # R does (R's own algorithms, Walker's alias method included), with the
    # probabilities of the moment.
    if (d$fname == "sample.int" && !is.null(a$prob)) d$fname <- "sample.int prob"
    pp <- .pex_sim_params(d$fname, a)
    if (is.null(pp$kind)) {
      stop("pex_write_xlsx(live = TRUE): the simulation draws with ", pp$name, "(), which the ",
           "workbook's macro does not make yet.", call. = FALSE)
    }
    p <- lapply(pp$p, \(v) rep_len(as.numeric(v), m))
    std <- if (pp$name == "sample.int prob") {
      a$.u
    } else if (pp$name == "sample.int") {
      .pex_sim_sample_u(p[[1L]][1L], m, isTRUE(p[[3L]][1L] == 1), x)
    } else if (pp$name == "draw_tte poisgamma") {
      rep(if (is.null(a$seed)) NA_real_ else as.numeric(a$seed)[1L], m)
    } else {
      .pex_sim_standard(pp$name, x, p)
    }
    rows <- r + seq_len(m)
    patient[rows] <- d$key$patient
    strategy[rows] <- d$key$strategy
    draw[rows] <- k
    fn[rows] <- pp$name
    count[rows] <- if (none) 0L else m
    p1[rows] <- p[[1L]]
    if (length(p) > 1L) p2[rows] <- p[[2L]]
    if (length(p) > 2L) p3[rows] <- p[[3L]]
    value[rows] <- x
    standard[rows] <- std
    kind[rows] <- if (pp$name == "sample.int prob" &&
                      .pex_sim_walker(p[[1L]][1L], a$prob, a$replace)) "w" else pp$kind
    part[rows] <- d$part %||% 0L
    # R's state before the draw, without a seed (a seed's state the macro
    # makes itself).
    st <- a$.state
    if ((pp$name %in% .pex_sim_before_names || isTRUE(a$.nodraw)) && is.null(a$seed) &&
        .pex_sim_lecuyer(st)) {
      before_row <- c(before_row, r + 1L)
      before_state[[length(before_state) + 1L]] <- .pex_sim_unsigned(st[-1L])
    }
    r <- r + m
  }
  out <- data.frame(patient = patient, strategy = strategy, draw = draw, fn = fn, count = count,
                    p1 = p1, p2 = p2, p3 = p3, value = value, standard = standard, kind = kind,
                    part = part, stringsAsFactors = FALSE)
  # Each patient and strategy's rows together, and in them each part's, in
  # their order (patients on one clock draw in turn; each event can have a
  # part of its own, D397): the macro reads each part's rows as a block.
  key <- paste(patient, strategy)
  ord <- order(match(key, key), part, seq_len(n_rows))
  out <- out[ord, , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "before") <- list(row = match(before_row, ord), state = before_state)
  out
}

# R's L'Ecuyer-CMRG state as unsigned whole numbers, as the macro steps them.
.pex_sim_unsigned <- function(v) {
  v <- as.numeric(v)
  v[is.na(v)] <- 2^31
  v[v < 0] <- v[v < 0] + 2^32
  v
}

# The macro's code made from the model's formulas --------------------------------------

# A number of a formula in VBA: always with a decimal point or an exponent, so
# that VBA computes with doubles (R's Inf the macro's PEX_INF, NA its Null).
.pex_vb_num <- function(x) {
  if (is.na(x)) return(if (is.nan(x)) stop("NaN has no macro translation") else "Null")
  if (is.logical(x)) return(if (x) "1.0" else "0.0")
  if (is.infinite(x)) return(if (x > 0) "PEX_INF" else "(-PEX_INF)")
  txt <- format(x, digits = 15)
  if (as.numeric(txt) != x) txt <- format(x, digits = 17)
  txt <- toupper(trimws(txt))
  if (!grepl("[.E]", txt)) txt <- paste0(txt, ".0")
  if (x < 0) paste0("(", txt, ")") else txt
}

# Text as a string in a spreadsheet's formula: in quotes, a quote doubled (a
# formula has no lines to end, and the workbook's XML holds any character).
.pex_xl_str <- function(x) paste0("\"", gsub("\"", "\"\"", x, fixed = TRUE), "\"")

# Text as a macro's string expression: printable ASCII in quotes, a quote
# doubled, and every other character as ChrW() of its UTF-16 code units, so
# that no text of a model can end the literal or the line and add code, and
# text other than ASCII reaches the macro whole whatever its code page (D417).
.pex_vb_str <- function(x) {
  vapply(enc2utf8(as.character(x)), function(s) {
    cp <- utf8ToInt(s)
    if (anyNA(cp)) stop("text that is not valid UTF-8 has no macro translation")
    if (length(cp) == 0L) return("\"\"")
    runs <- rle(cp >= 32L & cp <= 126L)
    ends <- cumsum(runs$lengths)
    parts <- vapply(seq_along(ends), function(k) {
      u <- cp[(ends[k] - runs$lengths[k] + 1L):ends[k]]
      if (runs$values[k]) {
        return(paste0("\"", gsub("\"", "\"\"", intToUtf8(u), fixed = TRUE), "\""))
      }
      units <- unlist(lapply(u, \(v) if (v > 65535L) {
        c(55296L + (v - 65536L) %/% 1024L, 56320L + (v - 65536L) %% 1024L)
      } else v))
      paste0("ChrW(", units, ")", collapse = " & ")
    }, "")
    paste(parts, collapse = " & ")
  }, "", USE.NAMES = FALSE)
}

# The functions of formulas with a macro function of their name: their R
# arguments, the macro function, and the arguments passed as TRUE or FALSE.
.pex_vb_dist <- function() {
  tails <- alist(lower.tail = TRUE, log.p = FALSE)
  fun <- function(args) as.function(c(args, tails, list(NULL)))
  list(
    pexp = list(fun(alist(q = , rate = 1)), "PexPexp"),
    qexp = list(fun(alist(p = , rate = 1)), "PexQexp"),
    pweibull = list(fun(alist(q = , shape = , scale = 1)), "PexPweibull"),
    qweibull = list(fun(alist(p = , shape = , scale = 1)), "PexQweibull"),
    pnorm = list(fun(alist(q = , mean = 0, sd = 1)), "PexPnorm"),
    qnorm = list(fun(alist(p = , mean = 0, sd = 1)), "PexQnorm"),
    plnorm = list(fun(alist(q = , meanlog = 0, sdlog = 1)), "PexPlnorm"),
    qlnorm = list(fun(alist(p = , meanlog = 0, sdlog = 1)), "PexQlnorm"),
    plogis = list(fun(alist(q = , location = 0, scale = 1)), "PexPlogis"),
    qlogis = list(fun(alist(p = , location = 0, scale = 1)), "PexQlogis"),
    punif = list(fun(alist(q = , min = 0, max = 1)), "PexPunif"),
    qunif = list(fun(alist(p = , min = 0, max = 1)), "PexQunif"),
    pgompertz = list(fun(alist(q = , shape = , rate = 1)), "PexPgompertz"),
    qgompertz = list(fun(alist(p = , shape = , rate = 1)), "PexQgompertz"),
    pllogis = list(fun(alist(q = , shape = 1, scale = 1)), "PexPllogis"),
    qllogis = list(fun(alist(p = , shape = 1, scale = 1)), "PexQllogis"),
    pweibullPH = list(fun(alist(q = , shape = , scale = 1)), "PexPweibull"),
    qweibullPH = list(fun(alist(p = , shape = , scale = 1)), "PexQweibull"),
    qpois = list(fun(alist(p = , lambda = )), "PexQpoisR"),
    prob_to_rate = list(function(prob, time = 1) NULL, "PexProbToRate"),
    rate_to_prob = list(function(rate, time = 1) NULL, "PexRateToProb"),
    rescale_prob = list(function(prob, from = 1, to = 1) NULL, "PexRescaleProb"),
    median_to_rate = list(function(median) NULL, "PexMedianToRate"),
    prob_to_odds = list(function(prob) NULL, "PexProbToOdds"),
    odds_to_prob = list(function(odds) NULL, "PexOddsToProb"),
    apply_hr = list(function(prob, hr) NULL, "PexApplyHr"),
    apply_rr = list(function(prob, rr) NULL, "PexApplyRr"),
    luck_adj = list(function(prevsurv, cursurv, luck, condq = TRUE) NULL, "PexLuckAdj"),
    qcond_exp = list(function(rnd, rate) NULL, "PexQcondExp"),
    qcond_weibull = list(function(rnd, shape, scale, lower_bound = 0) NULL, "PexQcondWeibull"),
    qcond_weibullPH = list(function(rnd, shape, scale, lower_bound = 0) NULL,
                           "PexQcondWeibullPH"),
    qcond_llogis = list(function(rnd, shape, scale, lower_bound = 0) NULL, "PexQcondLlogis"),
    qcond_gompertz = list(function(rnd, shape, rate, lower_bound = 0) NULL, "PexQcondGompertz"),
    level_at = list(function(x0, rate, t, law = "linear", top = NA) NULL, "PexLevelAt"),
    time_to_level = list(function(x0, rate, level, law = "linear", top = NA) NULL,
                         "PexTimeToLevel"),
    mean_level = list(function(x0, rate, t, law = "linear", top = NA) NULL, "PexMeanLevel"))
}

# The draws the macro makes, with their R arguments and the parameters it
# compares with those of PExEasy's run.
.pex_vb_draw_specs <- list(
  runif = list(function(n, min = 0, max = 1) NULL, c("min", "max")),
  rnorm = list(function(n, mean = 0, sd = 1) NULL, c("mean", "sd")),
  rlnorm = list(function(n, meanlog = 0, sdlog = 1) NULL, c("meanlog", "sdlog")),
  rexp = list(function(n, rate = 1) NULL, "rate"),
  rweibull = list(function(n, shape, scale = 1) NULL, c("shape", "scale")),
  rweibullPH = list(function(n, shape, scale = 1) NULL, c("shape", "scale")),
  rgompertz = list(function(n, shape = 1, rate = 1) NULL, c("shape", "rate")),
  rllogis = list(function(n, shape = 1, scale = 1) NULL, c("shape", "scale")),
  rlogis = list(function(n, location = 0, scale = 1) NULL, c("location", "scale")),
  rbinom = list(function(n, size, prob) NULL, c("size", "prob")),
  rnbinom = list(function(n, size, prob = NULL, mu = NULL) NULL, c("size", "prob")),
  rpois = list(function(n, lambda) NULL, "lambda"),
  rgamma = list(function(n, shape, rate = 1, scale = 1 / rate) NULL, c("shape", "scale")),
  rbeta = list(function(n, shape1, shape2, ncp = 0) NULL, c("shape1", "shape2")),
  rbeta_mse = list(function(n = 1, mean_v, se, seed = NULL) NULL, c("mean_v", "se")),
  rgamma_mse = list(function(n = 1, mean_v, se, seed = NULL) NULL, c("mean_v", "se")))

# The translation of a formula `e` into VBA in the context `cx`: a list of
# the statements that come first (`pre`), the value (`val`) and its shape,
# "s" for one value or "v" for a vector. Draws and R's lazy if, ifelse, &&
# and || become statements, in R's order, so that the macro draws as R does.
.pex_vb_expr <- function(e, cx) {
  out <- function(val, shape = "s", pre = character()) list(pre = pre, val = val, shape = shape)
  if (is.null(e)) return(out("Empty"))
  if (is.numeric(e) || is.logical(e)) {
    if (length(e) != 1L) stop("a vector written out has no macro translation")
    return(out(.pex_vb_num(e)))
  }
  if (is.character(e)) return(out(.pex_vb_str(e)))
  if (is.symbol(e)) return(.pex_vb_symbol(as.character(e), cx))
  fn <- e[[1L]]
  if (!is.symbol(fn)) stop("a function made by a formula has no macro translation")
  f <- as.character(fn)
  args <- as.list(e)[-1L]
  if (f %in% names(.pex_vb_res_funs) && length(cx$res) > 0L) {
    return(.pex_vb_resource(f, args, cx))
  }
  if (f %in% .pex_des_group_funs) return(.pex_vb_group(f, args, cx))
  # A decision (survey F08): its default, as in pex_run().
  if (f == "decide") {
    a <- as.list(match.call(function(state, options, default = 1) NULL, e))[-1L]
    return(if (is.null(a$default)) out("1.0") else .pex_vb_expr(a$default, cx))
  }
  # A model's table (survey C38), read from the sheet Live tables.
  if (f %in% c("lookup", "lookup_linear") && length(cx$tables) > 0L) {
    x <- .pex_vb_expr(args[[2L]], cx)
    by <- if (length(args) >= 3L) .pex_vb_expr(args[[3L]], cx) else out("Empty")
    if (x$shape != "s" || by$shape != "s") {
      stop(f, "() of several values has no macro translation yet")
    }
    return(out(paste0("PexLookup(", cx$tables[[as.character(args[[1L]])]], ", ", x$val, ", ",
                      by$val, ", ", if (f == "lookup_linear") "True" else "False", ")"),
               pre = c(x$pre, by$pre)))
  }
  sub <- function(x) .pex_vb_expr(x, cx)
  ind <- function(lines) if (length(lines)) paste0("    ", lines) else character()
  scalar_only <- function(parts) {
    if (any(vapply(parts, \(p) p$shape == "v", TRUE))) {
      stop(f, "() of several values has no macro translation yet")
    }
  }
  if (f == "(") {
    a <- sub(args[[1L]])
    r <- out(paste0("(", a$val, ")"), a$shape, a$pre)
    r$rows1 <- a$rows1
    return(r)
  }
  # A matrix of one row in arithmetic: its values in order, as R gives them.
  flat <- function(x) {
    if (x$shape != "m" || !isTRUE(x$rows1)) return(x)
    out(paste0("PexRowVector(", x$val, ")"), "v", x$pre)
  }
  ops <- c("+", "-", "*", "/", "^", "%%", "%/%", "==", "!=", "<", ">", "<=", ">=", "&", "|")
  if (f %in% ops && length(args) == 2L) {
    # strategy == "name" compares the strategy's number.
    if (f %in% c("==", "!=") && is.character(args[[2L]]) && identical(args[[1L]], quote(strategy))) {
      k <- match(args[[2L]], cx$strategies)
      return(out(paste0("(-(gStrategy ", if (f == "==") "=" else "<>", " ", k, "))")))
    }
    a <- flat(sub(args[[1L]]))
    b <- flat(sub(args[[2L]]))
    pre <- c(a$pre, b$pre)
    if (a$shape == "m" || b$shape == "m") stop("arithmetic on a matrix has no macro translation yet")
    if (a$shape == "v" || b$shape == "v") {
      return(out(paste0("PexArith(\"", f, "\", ", a$val, ", ", b$val, ")"), "v", pre))
    }
    val <- switch(f,
      `+` = , `-` = , `*` = paste0("(", a$val, " ", f, " ", b$val, ")"),
      `/` = paste0("PexDiv(", a$val, ", ", b$val, ")"),
      `^` = paste0("PexPow(", a$val, ", ", b$val, ")"),
      `%%` = paste0("PexMod(", a$val, ", ", b$val, ")"),
      `%/%` = paste0("PexIntDiv(", a$val, ", ", b$val, ")"),
      `&` = paste0("(-((", a$val, " <> 0) And (", b$val, " <> 0)))"),
      `|` = paste0("(-((", a$val, " <> 0) Or (", b$val, " <> 0)))"),
      paste0("(-(", a$val, " ", c(`==` = "=", `!=` = "<>", `<` = "<", `>` = ">", `<=` = "<=",
                                   `>=` = ">=")[[f]], " ", b$val, "))"))
    return(out(val, "s", pre))
  }
  if (f %in% c("-", "+", "!") && length(args) == 1L) {
    a <- flat(sub(args[[1L]]))
    if (a$shape == "m") stop("arithmetic on a matrix has no macro translation yet")
    if (a$shape == "v") return(out(paste0("PexMap(\"", f, "\", ", a$val, ")"), "v", a$pre))
    val <- switch(f, `-` = paste0("(-", a$val, ")"), `+` = a$val,
                  `!` = paste0("(-(", a$val, " = 0))"))
    return(out(val, "s", a$pre))
  }
  if (f %in% c("&&", "||")) {
    t <- .pex_vb_tmp(cx)
    a <- sub(args[[1L]])
    b <- sub(args[[2L]])
    first <- if (f == "&&") "If PexIsTrue(" else "If Not PexIsTrue("
    pre <- c(a$pre, paste0(t, " = ", a$val), paste0(first, t, ") Then"),
             ind(c(b$pre, paste0(t, " = -CDbl(PexIsTrue(", b$val, "))"))),
             "Else", ind(paste0(t, " = ", if (f == "&&") "0.0" else "1.0")), "End If")
    return(out(t, "s", pre))
  }
  if (f == "if" || (f == "ifelse" && length(args) == 3L)) {
    if (f == "ifelse") args <- as.list(match.call(function(test, yes, no) NULL, e))[-1L]
    test <- sub(args[[1L]])
    yes <- sub(args[[2L]])
    no <- if (length(args) > 2L) sub(args[[3L]]) else out("Empty")
    if (f == "ifelse" && test$shape == "v") {
      return(out(paste0("PexIfElse(", test$val, ", ", yes$val, ", ", no$val, ")"), "v",
                 c(test$pre, yes$pre, no$pre)))
    }
    t <- .pex_vb_tmp(cx)
    if (yes$shape == "m" || no$shape == "m") {
      # NA on the other branch: no matrix there, as in R.
      na <- \(x) is.atomic(x) && length(x) == 1L && is.na(x)
      ok <- yes$shape == no$shape || length(args) > 2L &&
        (yes$shape == "m" && na(args[[3L]]) || no$shape == "m" && na(args[[2L]]))
      if (!ok || f == "ifelse") {
        stop("an if that gives a matrix on one branch only has no macro translation yet")
      }
    }
    shape <- if (yes$shape == "m" || no$shape == "m") "m" else
      if (yes$shape == "v" || no$shape == "v") "v" else "s"
    pre <- c(test$pre,
             if (f == "ifelse") c(paste0(t, " = ", test$val), paste0("If IsNull(", t, ") Then"),
                                  ind(paste0(t, " = Null")),
                                  paste0("ElseIf PexIsTrue(", t, ") Then")) else
               paste0("If PexIsTrue(", test$val, ") Then"),
             ind(c(yes$pre, paste0(t, " = ", yes$val))), "Else",
             ind(c(no$pre, paste0(t, " = ", no$val))), "End If")
    r <- out(t, shape, pre)
    r$rows1 <- isTRUE(yes$rows1) && isTRUE(no$rows1)
    return(r)
  }
  if (f %in% names(cx$dist)) return(.pex_vb_call(f, e, cx))
  if (f %in% c("qtimecov", "adj_val")) return(.pex_vb_timed(f, e, cx))
  # A value of the patient data: the variable's column, the patient's row.
  if (f == "patient_value") {
    k <- match(args[[1L]], cx$patient_vars)
    if (length(args) != 1L || is.na(k)) {
      stop("patient_value() takes the name of a variable of the patient data")
    }
    return(out(paste0("PexPatientValue(", k, ")")))
  }
  # A random stream's next number (a draw, so in R's order) and last number.
  if (f %in% c("draw_n", "random_n")) {
    nm <- as.character(args[[1L]])
    t <- .pex_vb_tmp(cx)
    return(out(t, "s", paste0(t, " = ", if (f == "draw_n") {
      paste0("PexStreamDraw(", cx$streams[[nm]], ")")
    } else {
      paste0("PexStreamLast(", cx$streams[[nm]], ", ", .pex_vb_str(nm), ")")
    })))
  }
  if (f %in% c(names(.pex_vb_draw_specs), "draw_tte", "sample.int", "sample", "rcond_gompertz")) {
    return(.pex_vb_draw(f, e, cx))
  }
  # A draw the macro does not make, which the base case did not make either
  # (else the workbook is refused): a stop where an input makes it reach one.
  if (f %in% c(.pex_des_random_funs, names(.pex_des_seeded))) {
    return(out("Empty", "s", paste0("PexStop \"", f, "() is a draw the macro does not make; ",
                                    "write the workbook again from PExEasy\"")))
  }
  # Matrices: two-dimensional arrays (shape "m"); a vector times a matrix, or
  # a matrix row or column, is a vector, and a vector times a vector one value.
  if (f == "matrix") {
    m <- as.list(match.call(function(data = NA, nrow, ncol, byrow = FALSE, dimnames = NULL) NULL,
                            e))[-1L]
    if (!is.null(m$dimnames)) stop("matrix() with dimnames has no macro translation yet")
    p <- lapply(list(m$data %||% NA, m$nrow, m$ncol, m$byrow %||% FALSE),
                \(x) if (is.null(x)) out("Empty") else sub(x))
    if (any(vapply(p, \(x) x$shape == "m", TRUE))) {
      stop("matrix() of a matrix has no macro translation yet")
    }
    r <- out(paste0("PexMatrix(", paste(vapply(p, `[[`, "", "val"), collapse = ", "), ")"), "m",
             unlist(lapply(p, `[[`, "pre"), use.names = FALSE))
    # One row, known here: nrow = 1, or ncol the count of c()'s numbers and
    # single values.
    single <- \(x) is.numeric(x) && length(x) == 1L ||
      is.name(x) && .pex_vb_symbol(as.character(x), cx)$shape == "s"
    data <- m$data
    r$rows1 <- identical(m$nrow, 1) ||
      is.call(m$nrow) && identical(m$nrow[[1L]], as.name("length")) && length(m$nrow) == 2L &&
        single(m$nrow[[2L]]) ||
      is.null(m$nrow) && is.numeric(m$ncol) &&
      is.call(data) && identical(data[[1L]], as.name("c")) && length(data) - 1L == m$ncol &&
      all(vapply(as.list(data)[-1L], single, TRUE))
    return(r)
  }
  if (f == "[" && length(args) == 3L) {
    x <- sub(args[[1L]])
    if (x$shape != "m") stop("x[i, j] of a value that is not a matrix has no macro translation")
    ij <- lapply(args[2:3], \(a) if (identical(a, quote(expr = ))) out("Empty", "v") else sub(a))
    if (any(vapply(ij, \(a) a$shape == "m", TRUE))) {
      stop("x[i, j] by a matrix has no macro translation")
    }
    shapes <- vapply(ij, `[[`, "", "shape")
    return(out(paste0("PexAt2(", x$val, ", ", ij[[1L]]$val, ", ", ij[[2L]]$val, ")"),
               if (all(shapes == "s")) "s" else if (any(shapes == "s")) "v" else "m",
               c(x$pre, ij[[1L]]$pre, ij[[2L]]$pre)))
  }
  if (f == "%*%") {
    # A matrix of one row on the left is the vector of its values (R's 1 x k).
    a <- flat(sub(args[[1L]]))
    b <- sub(args[[2L]])
    # One number is a vector of one value.
    sa <- if (a$shape == "m") "m" else "v"
    sb <- if (b$shape == "m") "m" else "v"
    shape <- if (sa == "m" && sb == "m") "m" else if (sa == "v" && sb == "v") "s" else "v"
    return(out(paste0("PexMatMul(", a$val, ", ", b$val, ", ", .pex_vb_str(sa), ", ",
                      .pex_vb_str(sb), ")"), shape, c(a$pre, b$pre)))
  }
  # t() of a vector: a matrix of one row, as in R.
  if (f == "t" && length(args) == 1L) {
    x <- sub(args[[1L]])
    if (x$shape != "m") {
      r <- out(paste0("PexMatrix(", x$val, ", 1, Empty, False)"), "m", x$pre)
      r$rows1 <- TRUE
      return(r)
    }
  }
  if (f == "findInterval") {
    m <- as.list(match.call(function(x, vec, rightmost.closed = FALSE, all.inside = FALSE,
                                     left.open = FALSE) NULL, e))[-1L]
    p <- lapply(list(m$x, m$vec, m$rightmost.closed %||% FALSE, m$all.inside %||% FALSE,
                     m$left.open %||% FALSE), sub)
    if (p[[1L]]$shape == "m" || p[[2L]]$shape == "m") {
      stop("findInterval() of a matrix has no macro translation")
    }
    return(out(paste0("PexFindInterval(", paste(vapply(p, `[[`, "", "val"), collapse = ", "), ")"),
               p[[1L]]$shape, unlist(lapply(p, `[[`, "pre"), use.names = FALSE)))
  }
  # qpiecewise() and hpiecewise() of one value each (D237, D390), as the
  # builder's simulations call them; an argument left out is Empty, but hr.
  if (f %in% c("qpiecewise", "hpiecewise")) {
    def <- if (f == "qpiecewise") function(u, times, rates, from, hr = 1, hazard) NULL else
      function(from, to, times, rates, hr = 1) NULL
    m <- as.list(match.call(def, e))[-1L]
    named <- names(formals(def))
    p <- lapply(named, \(a) if (!is.null(m[[a]])) sub(m[[a]]) else if (a == "hr") sub(1) else
      out("Empty"))
    shapes <- vapply(p, `[[`, "", "shape")
    if (any(shapes == "m") || any(shapes[!named %in% c("times", "rates")] != "s")) {
      stop(f, "() of several values at once has no macro translation")
    }
    return(out(paste0(if (f == "qpiecewise") "PexQpiecewise(" else "PexHpiecewise(",
                      paste(vapply(p, `[[`, "", "val"), collapse = ", "), ")"), "s",
               unlist(lapply(p, `[[`, "pre"), use.names = FALSE)))
  }
  # qcurve() and hcurve() of one value each (L42, round 8; L48, round 8d),
  # a spline's gammas and knots as vectors; an argument left out takes R's
  # default, but u and hazard, which are Empty.
  if (f %in% c("qcurve", "hcurve")) {
    def <- if (f == "qcurve") {
      function(u, dist, a, b = 1, from = 0, hr = 1, keep = Inf, fade = 0, hazard, c = 0, d = 1,
               cure = 0, mixture = TRUE) NULL
    } else {
      function(from, to, dist, a, b = 1, hr = 1, keep = Inf, fade = 0, c = 0, d = 1, cure = 0,
               mixture = TRUE) NULL
    }
    m <- as.list(match.call(def, e))[-1L]
    named <- names(formals(def))
    defaults <- formals(def)
    p <- lapply(named, function(a) {
      if (!is.null(m[[a]])) return(sub(m[[a]]))
      if (a %in% c("u", "hazard")) out("Empty") else sub(defaults[[a]])
    })
    shapes <- vapply(p, `[[`, "", "shape")
    if (any(shapes == "m") || any(shapes[!named %in% c("a", "b")] != "s")) {
      stop(f, "() of several values at once has no macro translation")
    }
    return(out(paste0(if (f == "qcurve") "PexQcurve(" else "PexHcurve(",
                      paste(vapply(p, `[[`, "", "val"), collapse = ", "), ")"), "s",
               unlist(lapply(p, `[[`, "pre"), use.names = FALSE)))
  }
  # Calls whose arguments are translated in order.
  parts <- lapply(args, sub)
  if (any(vapply(parts, \(p) p$shape == "m", TRUE)) && !f %in% c("t", "nrow", "ncol")) {
    stop(f, "() of a matrix has no macro translation yet")
  }
  pre <- unlist(lapply(parts, `[[`, "pre"), use.names = FALSE)
  vals <- vapply(parts, `[[`, "", "val")
  any_v <- any(vapply(parts, \(p) p$shape == "v", TRUE))
  array_of <- function(v) paste0("Array(", paste(v, collapse = ", "), ")")
  one <- function(template) {
    if (length(parts) != 1L || !is.null(names(args)) && any(nzchar(names(args)))) {
      stop(f, "() takes one value in the macro")
    }
    if (any_v) return(out(paste0("PexMap(\"", f, "\", ", vals, ")"), "v", pre))
    out(sprintf(template, vals), "s", pre)
  }
  switch(f,
    abs = return(one("Abs(%s)")), sqrt = return(one("PexSqrt(%s)")),
    exp = return(one("PexExp(%s)")), log1p = return(one("PexLog1p(%s)")),
    expm1 = return(one("PexExpm1(%s)")), floor = return(one("Int(%s)")),
    ceiling = return(one("(-Int(-(%s)))")), trunc = , as.integer = return(one("Fix(%s)")),
    sign = return(one("Sgn(%s)")), is.na = return(one("(-IsNull(%s))")),
    as.numeric = , as.double = return(out(paste0("PexAsNumber(", vals[1L], ")"),
                                          parts[[1L]]$shape, pre)),
    log = {
      if (length(parts) == 1L && (is.null(names(args)) || !nzchar(names(args)[1L]))) {
        return(one("PexLog(%s)"))
      }
      m <- as.list(match.call(function(x, base = exp(1)) NULL, e))[-1L]
      x <- sub(m$x)
      b <- sub(m$base %||% exp(1))
      scalar_only(list(x, b))
      return(out(paste0("PexDiv(PexLog(", x$val, "), PexLog(", b$val, "))"), "s",
                 c(x$pre, b$pre)))
    },
    log10 = return(one("PexDiv(PexLog(%s), 2.30258509299405)")),
    log2 = return(one("PexDiv(PexLog(%s), 0.693147180559945)")),
    round = {
      m <- as.list(match.call(function(x, digits = 0) NULL, e))[-1L]
      x <- sub(m$x)
      d <- sub(m$digits %||% 0)
      scalar_only(list(x, d))
      return(out(paste0("PexRound(", x$val, ", ", d$val, ")"), "s", c(x$pre, d$pre)))
    },
    c = return(out(paste0("PexC(", array_of(vals), ")"),
                   if (length(parts) > 1L || any_v) "v" else "s", pre)),
    length = return(out(paste0("PexLengthOf(", vals[1L], ")"), "s", pre)),
    unlist = return(parts[[1L]]),
    paste = , paste0 = {
      nms <- names(args) %||% rep("", length(args))
      if (any(nms == "collapse") || any(!nms %in% c("", "sep")) || any_v) {
        stop(f, "() of several values, or with collapse, has no macro translation yet")
      }
      sep <- if (f == "paste0") "\"\"" else if (any(nms == "sep")) vals[nms == "sep"] else "\" \""
      return(out(paste0("PexPaste(", array_of(vals[nms == ""]), ", ", sep, ")"), "s", pre))
    },
    t = , nrow = , ncol = {
      if (length(parts) != 1L || parts[[1L]]$shape != "m") stop(f, "() takes a matrix in the macro")
      return(out(paste0(c(t = "PexTranspose(", nrow = "PexNRow(", ncol = "PexNCol(")[[f]], vals[1L],
                        ")"), if (f == "t") "m" else "s", pre))
    },
    sum = , prod = , max = , min = , mean = {
      if (!is.null(names(args)) && any(nzchar(names(args)))) {
        stop(f, "() with named arguments (such as na.rm) has no macro translation yet")
      }
      return(out(paste0("PexReduce(\"", f, "\", ", array_of(vals), ")"), "s", pre))
    },
    which.min = , which.max = {
      if (length(parts) != 1L) stop(f, "() takes one value in the macro")
      return(out(paste0("PexWhichMin(", array_of(vals), ", ",
                        if (f == "which.max") "True" else "False", ")"), "s", pre))
    },
    pmax = , pmin = return(out(paste0("PexParallel(\"", f, "\", ", array_of(vals), ")"),
                              if (any_v) "v" else "s", pre)),
    `:` = return(out(paste0("PexColon(", vals[1L], ", ", vals[2L], ")"), "v", pre)),
    `[` = {
      if (length(parts) != 2L) stop("x[i, j] has no macro translation")
      # x[-i]: the other values, several of them.
      i <- args[[2L]]
      neg <- is.call(i) && identical(i[[1L]], as.name("-")) && length(i) == 2L
      return(out(paste0("PexAt(", vals[1L], ", ", vals[2L], ")"),
                 if (neg) "v" else parts[[2L]]$shape, pre))
    },
    `%in%` = return(out(paste0("PexIn(", vals[1L], ", ", vals[2L], ")"), parts[[1L]]$shape,
                        pre)),
    seq_len = return(out(paste0("PexSeq(1.0, ", vals[1L], ", Empty, ", vals[1L], ")"), "v",
                         pre)),
    seq = , rep = {
      def <- if (f == "seq") function(from = 1, to = 1, by, length.out) NULL else
        function(x, times, each) NULL
      m <- as.list(match.call(def, e))[-1L]
      named <- names(formals(def))
      parts <- lapply(named, \(a) if (is.null(m[[a]])) {
        if (f == "seq" && a %in% c("from", "to")) sub(1) else out("Empty")
      } else sub(m[[a]]))
      vals <- vapply(parts, `[[`, "", "val")
      pre <- unlist(lapply(parts, `[[`, "pre"), use.names = FALSE)
      return(out(paste0(if (f == "seq") "PexSeq(" else "PexRep(", paste(vals, collapse = ", "),
                        ")"), "v", pre))
    },
    get_event = , has_event = {
      ev <- args[[1L]]
      if (!is.character(ev) || !ev %in% names(cx$events)) {
        stop(f, "() takes the name of an event, in quotes")
      }
      if (f == "get_event") {
        got <- paste0("PexGetEvent(", cx$events[[ev]], ")")
        return(out(if (isTRUE(cx$arrives)) paste0("(", got, " - gArrival)") else got))
      }
      m <- as.list(match.call(function(event_name, exclude_inf = FALSE) NULL, e))[-1L]
      x <- sub(m$exclude_inf %||% FALSE)
      return(out(paste0("PexHasEvent(", cx$events[[ev]], ", ", x$val, ")"), "s", x$pre))
    },
    # On the patient's clock with arrivals, as the other times (D389).
    next_event_time = return(out(if (isTRUE(cx$arrives)) "(PexNextEventTime() - gArrival)" else
                                   "PexNextEventTime()")))
  stop(f, "() has no macro translation yet")
}

# A function of .pex_vb_dist(): its arguments in R's order, with their
# defaults.
.pex_vb_call <- function(f, e, cx) {
  out <- function(val, shape = "s", pre = character()) list(pre = pre, val = val, shape = shape)
  sub <- function(x) .pex_vb_expr(x, cx)
  spec <- cx$dist[[f]]
  m <- as.list(match.call(spec[[1L]], e))[-1L]
  fm <- formals(spec[[1L]])
  parts <- lapply(names(fm), function(a) {
    v <- m[[a]]
    if (is.null(v)) {
      if (identical(fm[[a]], quote(expr = ))) stop(f, "() needs its argument ", a)
      v <- fm[[a]]
    }
    if (a %in% c("law")) {
      if (!is.character(v)) stop(f, "(): law must be written in quotes")
      return(out(.pex_vb_str(v)))
    }
    sub(v)
  })
  shapes <- vapply(parts, `[[`, "", "shape")
  if (any(shapes == "m")) stop(f, "() of a matrix has no macro translation yet")
  vals <- vapply(parts, `[[`, "", "val")
  pre <- unlist(lapply(parts, `[[`, "pre"), use.names = FALSE)
  call_of <- function(v) {
    if (f %in% c("pweibullPH", "qweibullPH")) {
      v[3L] <- paste0("PexPow(", v[3L], ", PexDiv(-1.0, ", v[2L], "))")
    }
    paste0(spec[[2L]], "(", paste(v, collapse = ", "), ")")
  }
  if (all(shapes == "s")) return(out(call_of(vals), "s", pre))
  # Several values: a function of the macro that takes them in turn, each
  # argument recycled as R recycles it.
  nm <- cx$dist_v[[f]]
  if (is.null(nm)) {
    nm <- paste0("PexDistV", length(cx$dist_v) + 1L)
    cx$dist_v[[f]] <- nm
    a <- paste0("a", seq_along(vals))
    cx$dist_v_code <- c(
      cx$dist_v_code,
      paste0("Private Function ", nm, "(", paste0("ByVal ", a, " As Variant", collapse = ", "),
             ") As Variant"),
      "    Dim k As Long, n As Long, res() As Variant", "    n = 0",
      paste0("    If PexLength(", a, ") > n Then n = PexLength(", a, ")"),
      paste0("    If ", paste0("(PexLength(", a, ") = 0)", collapse = " Or "), " Then"),
      paste0("        ", nm, " = PexNone()"), "        Exit Function", "    End If",
      "    ReDim res(1 To n)", "    For k = 1 To n",
      paste0("        res(k) = ", call_of(paste0("PexNth(", a, ", k)"))), "    Next k",
      paste0("    ", nm, " = res"), "End Function", "")
  }
  out(paste0(nm, "(", paste(vals, collapse = ", "), ")"), "v", pre)
}

# qtimecov() and adj_val(): each formula of time (of `at`) becomes a function
# of the macro, PexTimed<k>(at), which PexTimedValue(k, at) calls.
.pex_vb_timed <- function(f, e, cx) {
  out <- function(val, pre = character()) list(pre = pre, val = val, shape = "s")
  sub <- function(x) .pex_vb_expr(x, cx)
  a <- as.list(match.call(.pex_des_timed[[f]], e))[-1L]
  of_time <- function(x) {
    saved <- list(n_tmp = cx$n_tmp, local = cx$local)
    cx$n_tmp <- 0L
    cx$local <- c(cx$local, at = "at")
    r <- .pex_vb_expr(x, cx)
    n_tmp <- cx$n_tmp
    cx$n_tmp <- saved$n_tmp
    cx$local <- saved$local
    if (r$shape != "s") {
      stop(f, "() of a formula of time of several values has no macro translation yet")
    }
    if (any(grepl("PexDraw|PexSample|PexStream", r$pre))) {
      stop(f, "() of a formula of time that draws has no macro translation")
    }
    k <- length(cx$timed) + 1L
    cx$timed[[k]] <- c(paste0("Private Function PexTimed", k, "(ByVal at As Double) As Variant"),
                       if (n_tmp > 0L) paste0("    Dim ", paste0("t", seq_len(n_tmp), " As Variant",
                                                                  collapse = ", ")),
                       paste0("    ", c(r$pre, paste0("PexTimed", k, " = ", r$val))),
                       "End Function", "")
    k
  }
  if (f == "qtimecov") {
    dist <- a$dist %||% "exp"
    if (!is.character(dist) ||
        !dist %in% c("exp", "weibull", "weibullPH", "llogis", "gompertz", "lnorm", "norm")) {
      stop("qtimecov() with the distribution ", deparse(dist), " has no macro translation yet")
    }
    luck <- sub(a$luck)
    ka <- of_time(a$a)
    kb <- if (is.null(a$b)) 0L else of_time(a$b)
    p <- lapply(list(a$dt %||% 0.1, a$max_time %||% 100, a$start_time %||% 0), sub)
    return(out(paste0("PexQTimecov(", luck$val, ", ", ka, ", ", kb, ", ", .pex_vb_str(dist), ", ",
                      paste(vapply(p, `[[`, "", "val"), collapse = ", "), ")"),
               c(luck$pre, unlist(lapply(p, `[[`, "pre"), use.names = FALSE))))
  }
  p <- lapply(list(a$from, a$to, a$by), sub)
  k <- of_time(a$value)
  disc <- if (!is.null(a$discount)) sub(a$discount)
  out(paste0("PexAdjVal(", paste(vapply(p, `[[`, "", "val"), collapse = ", "), ", ", k, ", ",
             disc$val %||% "0.0", ", ", if (is.null(disc)) "False" else "True", ")"),
      c(unlist(lapply(p, `[[`, "pre"), use.names = FALSE), disc$pre))
}

# The lines that read the model's tables from the sheet Live tables (survey
# C38): each table's rows of keys and values, and for a table with a second
# key each value's rows and the cell of the value.
.pex_vb_load_tables <- function(tables, sheet) {
  groups <- lapply(tables, \(t) if (is.null(t$groups)) list(t) else t$groups)
  if (length(tables) == 0L) return("PexTabStart 0, 0, 0")
  rows <- unlist(lapply(groups, \(g) lapply(g, \(x) x$rows)))
  c(paste0("PexTabStart ", length(tables), ", ", sum(lengths(groups)), ", ", length(rows)),
    unlist(lapply(seq_along(tables), function(t) {
      vapply(groups[[t]], function(g) {
        r <- range(g$rows)
        paste0("PexTabGroup ", t, ", ", .pex_vb_str(names(tables)[t]), ", ", .pex_vb_str(sheet),
               ", ", .pex_vb_str(paste0("B", r[1L], ":C", r[2L])), ", ",
               .pex_vb_str(if (is.null(tables[[t]]$groups)) "" else paste0("A", r[1L])))
      }, "")
    })))
}

# A temporary of the Sub being made.
# The functions of a resource (D90) and the kind of resource each takes.
.pex_vb_res_funs <- c(seize = "units", n_free = "units", n_using = "units",
                      utilization = "units", queue_size = "units", had_to_queue = "units",
                      queue_time = "units", leave_queue = "units", shared_value = "shared",
                      shared_add = "shared", book_session = "sessions", stock_level = "stock",
                      stock_add = "stock", stock_flow = "stock", time_to_stock = "stock")

# A function of a resource: the name of a resource of its kind, then the
# macro's function of the resource's number (stage 7).
.pex_vb_resource <- function(f, args, cx) {
  out <- function(val, pre = character()) list(pre = pre, val = val, shape = "s")
  kind <- .pex_vb_res_funs[[f]]
  nm <- if (length(args) >= 1L && is.symbol(args[[1L]])) as.character(args[[1L]]) else ""
  if (!nm %in% names(cx$res) || !identical(cx$res_kind[[nm]], kind)) {
    stop(f, "() takes the name of a resource of ",
         switch(kind, units = "units", shared = "the kind 'shared'", stock = "the kind 'stock'",
                "group sessions"))
  }
  k <- cx$res[[nm]]
  second <- function(default) {
    if (length(args) >= 2L) .pex_vb_expr(args[[2L]], cx) else out(default)
  }
  switch(f,
    seize = {
      prio <- second("1.0")
      out(paste0("PexSeize(", k, ", ", prio$val, ", ", .pex_vb_str(nm), ")"), prio$pre)
    },
    shared_add = {
      d <- second("1.0")
      out(paste0("PexSharedAdd(", k, ", ", d$val, ")"), d$pre)
    },
    shared_value = out(paste0("gSV(", k, ")")),
    # A stock with a flow (survey C41), on the analysis's clock.
    stock_level = out(paste0("PexStockLevel(", k, ")")),
    stock_add = {
      d <- second("0.0")
      out(paste0("PexStockAdd(", k, ", ", d$val, ")"), d$pre)
    },
    time_to_stock = {
      d <- second("0.0")
      out(paste0("PexStockTime(", k, ", ", d$val, ")"), d$pre)
    },
    stock_flow = {
      a <- second("0.0")
      b <- .pex_vb_expr(args[[3L]], cx)
      out(paste0("PexStockFlow(", k, ", ", a$val, ", ", b$val, ")"), c(a$pre, b$pre))
    },
    # A session is booked on the analysis's clock, which the patients share,
    # and its time given on the patient's (item 222).
    book_session = out(if (isTRUE(cx$arrives)) paste0("(PexBook(", k, ") - gArrival)") else
      paste0("PexBook(", k, ")")),
    out(paste0(c(n_free = "PexNFree(", n_using = "PexNUsing(", utilization = "PexUtil(",
                 queue_size = "PexQSize(", had_to_queue = "PexHadQueue(",
                 queue_time = "PexQTime(", leave_queue = "PexLeave(")[[f]], k, ")")))
}

# The functions of linked patients (item 252) as the macro's: of the other
# patients of the group still in the simulation, as PExEasy's
# .pex_group_value() reads them, their value kept with their items (an item
# or, with changes at set times, a parameter or calculation), their time or
# previous time on the analysis's clock (PExEasy reads the engine's names),
# their arrival or their number; any other name is the same for every
# patient.
.pex_vb_group <- function(f, args, cx) {
  if (f == "group_count") return(list(pre = character(), val = "PexGroupCount()", shape = "s"))
  nm <- as.character(args[[1L]])
  call_of <- function(slot, v = "Empty") {
    paste0("PexGroupOf(", .pex_vb_str(sub("^group_", "", f)), ", ", slot, ", ",
           .pex_vb_str(nm), ", ", v, ")")
  }
  own <- c(time = -1L, previous_time = -2L, arrival = -3L, patient = -4L)
  slot <- match(nm, cx$state_names)
  if (!is.na(slot)) return(list(pre = character(), val = call_of(slot), shape = "s"))
  if (nm %in% names(own)) return(list(pre = character(), val = call_of(own[[nm]]), shape = "s"))
  v <- .pex_vb_symbol(nm, cx)
  list(pre = v$pre, val = call_of(0L, v$val), shape = "s")
}

.pex_vb_tmp <- function(cx) {
  cx$n_tmp <- cx$n_tmp + 1L
  paste0("t", cx$n_tmp)
}

.pex_vb_symbol <- function(nm, cx) {
  out <- function(val, shape = "s") list(pre = character(), val = val, shape = shape)
  builtin <- c(time = "gTime", previous_time = "gPrevTime", patient = "CDbl(gPatient)",
               patients = "CDbl(PEX_N_PATIENTS)", run = "1.0", discount_costs = "gDrc",
               discount_effects = "gDrq", psa = "0.0", pi = "3.14159265358979",
               strategy = "PexStrategyName(gStrategy)")
  # A patient who arrives over time reads the time since the arrival (D330).
  if (isTRUE(cx$arrives)) {
    builtin[["time"]] <- "(gTime - gArrival)"
    builtin[["previous_time"]] <- "PexMax2(gPrevTime - gArrival, 0.0)"
    builtin[["arrival"]] <- "gArrival"
  }
  if (nm %in% names(cx$local)) return(out(cx$local[[nm]]))
  if (nm %in% names(cx$var)) {
    r <- out(cx$var[[nm]], if (nm %in% names(cx$shape)) cx$shape[[nm]] else "s")
    r$rows1 <- nm %in% cx$rows1
    return(r)
  }
  # An event's name, which the start's rows read as the time scheduled so far
  # (infinite before its row).
  if (nm %in% names(cx$events)) return(out(paste0("gEvTime(", cx$events[[nm]], ")")))
  if (nm %in% names(builtin)) return(out(builtin[[nm]]))
  stop("the name ", .pex_q(nm), " has no value in the macro")
}

# A draw: its arguments in the order R evaluates them, then the draw into a
# temporary, so that draws keep R's order.
.pex_vb_draw <- function(f, e, cx) {
  sub <- function(x) .pex_vb_expr(x, cx)
  defaults <- function(def, m) {
    fm <- formals(def)
    lapply(stats::setNames(names(fm), names(fm)), function(a) {
      if (!is.null(m[[a]])) return(m[[a]])
      if (identical(fm[[a]], quote(expr = ))) stop(f, "() needs its argument ", a)
      fm[[a]]
    })
  }
  t <- .pex_vb_tmp(cx)
  if (f %in% c("sample.int", "sample")) {
    def <- if (f == "sample") function(x, size, replace = FALSE, prob = NULL) NULL else
      function(n, size, replace = FALSE, prob = NULL) NULL
    m <- as.list(match.call(def, e))[-1L]
    x <- sub(m[[1L]])
    size <- if (is.null(m$size)) list(pre = character(), val = "Empty") else sub(m$size)
    repl <- sub(m$replace %||% FALSE)
    pre <- c(x$pre, size$pre, repl$pre)
    if (any(vapply(list(x, size, repl), \(a) identical(a$shape, "m"), TRUE))) {
      stop(f, "() of a matrix has no macro translation yet")
    }
    # With probabilities: R's algorithm, from the uniforms PExEasy's run drew.
    if (!is.null(m$prob)) {
      pr <- sub(m$prob)
      if (pr$shape == "m") stop(f, "() with a matrix of probabilities has no macro translation yet")
      pre <- c(pre, pr$pre)
      one <- if (size$val == "Empty") NULL else size$val
      draw <- function(n) paste0("PexSampleProb(", n, ", ", one %||% n, ", ", repl$val, ", ",
                                 pr$val, ")")
      pre <- c(pre, if (f == "sample") {
        c(paste0("If PexLength(", x$val, ") = 1 Then"), paste0("    ", t, " = ", draw(x$val)),
          "Else", paste0("    ", t, " = PexAt(", x$val, ", ",
                         draw(paste0("PexLength(", x$val, ")")), ")"), "End If")
      } else {
        paste0(t, " = ", draw(x$val))
      })
      return(list(pre = pre, val = t, shape = if (identical(m$size, 1)) "s" else "v"))
    }
    if (f == "sample") {
      pre <- c(pre, paste0("If PexLength(", x$val, ") = 1 Then"),
               paste0("    ", t, " = PexSampleInt(", x$val, ", ",
                      if (size$val == "Empty") x$val else size$val, ", ", repl$val, ")"),
               "Else",
               paste0("    ", t, " = PexAt(", x$val, ", PexSampleInt(PexLength(", x$val, "), ",
                      if (size$val == "Empty") paste0("PexLength(", x$val, ")") else size$val,
                      ", ", repl$val, "))"), "End If")
    } else {
      pre <- c(pre, paste0(t, " = PexSampleInt(", x$val, ", ",
                           if (size$val == "Empty") x$val else size$val, ", ", repl$val, ")"))
    }
    return(list(pre = pre, val = t, shape = "v"))
  }
  if (f == "rcond_gompertz") {
    # Its seed first, then n, shape, rate and the lower bound, as R evaluates them.
    m <- defaults(function(n = 1, shape, rate, lower_bound = 0, seed = NULL) NULL,
                  as.list(match.call(function(n = 1, shape, rate, lower_bound = 0, seed = NULL) NULL,
                                     e))[-1L])
    seed <- if (!is.null(m$seed)) sub(m$seed)
    p <- lapply(m[c("n", "shape", "rate", "lower_bound")], sub)
    if (any(vapply(p[-1L], \(x) x$shape == "v", TRUE))) {
      stop("rcond_gompertz() with several shapes, rates or lower bounds has no macro translation yet")
    }
    pre <- c(seed$pre, if (!is.null(seed)) paste0("PexSeed ", seed$val),
             unlist(lapply(p, `[[`, "pre"), use.names = FALSE),
             sprintf("%s = PexDraw(\"rcond_gompertz\", \"h\", %s, %s, (%s * PexExp(%s * %s)), %s)",
                     t, p$n$val, p$shape$val, p$rate$val, p$shape$val, p$lower_bound$val,
                     if (is.null(seed)) "0.0" else seed$val))
    return(list(pre = pre, val = t, shape = if (identical(m$n, 1)) "s" else "v"))
  }
  if (f == "draw_tte") {
    def <- function(n_chosen, dist, coef1 = NULL, coef2 = NULL, coef3 = NULL, beta_tx = NULL,
                    seed = NULL, ...) NULL
    m <- as.list(match.call(def, e))[-1L]
    dist <- m$dist
    if (identical(dist, "poisgamma")) {
      if (!identical(m$n_chosen, 1)) {
        stop("draw_tte() of the event times of more than one has no macro translation yet")
      }
      if (any(c("t_reps", "return_ind_rate", "return_df") %in% names(m))) {
        stop("draw_tte(\"poisgamma\") with t_reps, return_ind_rate or return_df has no macro ",
             "translation yet")
      }
      seed <- if (!is.null(m$seed)) sub(m$seed)
      p <- lapply(list(m$coef1, m$coef2, m$obs_time %||% 1), sub)
      pre <- c(seed$pre, unlist(lapply(p, `[[`, "pre"), use.names = FALSE),
               sprintf("%s = PexDrawTimes(\"draw_tte poisgamma\", %s, %s, %s, %s)", t,
                       p[[1L]]$val, p[[2L]]$val, p[[3L]]$val,
                       if (is.null(seed)) "Null" else seed$val))
      return(list(pre = pre, val = t, shape = "v"))
    }
    kinds <- c(exp = "h", weibull = "h", weibullPH = "h", llogis = "h", gompertz = "h",
               lnorm = "z", norm = "z", gamma = "g", beta = "g")
    if (!is.character(dist) || !dist %in% names(kinds)) {
      stop("draw_tte() with the distribution ", deparse(dist), " has no macro translation yet")
    }
    # draw_tte() evaluates its seed first; the macro needs it only for draws in it.
    seed <- if (!is.null(m$seed)) sub(m$seed)
    c1 <- sub(m$coef1 %||% 0)
    c2 <- sub(m$coef2 %||% 0)
    bt <- sub(m$beta_tx %||% if (dist == "norm") 0 else 1)
    n <- sub(m$n_chosen)
    pars <- switch(dist,
      exp = c(sprintf("PexExp(%s + PexLog(%s))", c1$val, bt$val), "0.0"),
      weibull = , weibullPH = , llogis = , gamma = c(sprintf("PexExp(%s)", c1$val),
                                                     sprintf("PexExp(%s + PexLog(%s))", c2$val,
                                                             bt$val)),
      gompertz = c(c1$val, sprintf("PexExp(%s + PexLog(%s))", c2$val, bt$val)),
      lnorm = c(sprintf("(%s - PexLog(%s))", c1$val, bt$val), sprintf("PexExp(%s)", c2$val)),
      norm = c(sprintf("(%s - %s)", c1$val, bt$val), c2$val),
      beta = c(c1$val, c2$val))
    pre <- c(if (length(seed$pre)) seed$pre, if (!is.null(seed)) paste0("PexSeed ", seed$val),
             c1$pre, c2$pre, bt$pre, n$pre,
             sprintf("%s = PexDraw(\"draw_tte %s\", \"%s\", %s, %s, %s, %s)", t, dist,
                     kinds[[dist]], n$val, pars[1L], pars[2L],
                     if (is.null(seed)) "0.0" else seed$val))
    return(list(pre = pre, val = t, shape = if (identical(m$n_chosen, 1)) "s" else "v"))
  }
  spec <- .pex_vb_draw_specs[[f]]
  m <- defaults(spec[[1L]], as.list(match.call(spec[[1L]], e))[-1L])
  if (f == "rbeta" && !identical(m$ncp, 0)) stop("rbeta() with ncp has no macro translation yet")
  n <- sub(m$n)
  if (f == "rnbinom") {
    size <- sub(m$size)
    if (is.null(m$mu)) {
      p <- list(size, sub(m$prob))
    } else {
      mu <- sub(m$mu)
      p <- list(size, list(pre = mu$pre, val = paste0("PexDiv(", size$val, ", (", size$val, " + ",
                                                       mu$val, "))")),
                list(pre = NULL, val = mu$val))
    }
  } else if (f == "rgamma") {
    shape <- sub(m$shape)
    # R's scale, as R's rgamma() computes it from the rate.
    if (is.null(as.list(match.call(spec[[1L]], e))$scale)) {
      rate <- sub(m$rate)
      p <- list(shape, list(pre = rate$pre, val = paste0("PexDiv(1.0, ", rate$val, ")")))
    } else {
      p <- list(shape, sub(m$scale))
    }
  } else {
    p <- lapply(spec[[2L]], \(a) sub(m[[a]]))
  }
  vals <- c(vapply(p, `[[`, "", "val"), rep("0.0", 3L - length(p)))
  # WARDEN's seeded draws set the seed first (R's set.seed()); the seed is
  # their third parameter.
  seed <- if (!is.null(m$seed)) sub(m$seed)
  if (!is.null(seed)) vals[3L] <- seed$val
  pre <- c(seed$pre, if (!is.null(seed)) paste0("PexSeed ", seed$val), n$pre,
           unlist(lapply(p, `[[`, "pre"), use.names = FALSE),
           sprintf("%s = PexDraw(\"%s\", \"%s\", %s, %s, %s, %s)", t, f, .pex_sim_kinds[[f]], n$val,
                   vals[1L], vals[2L], vals[3L]))
  list(pre = pre, val = t, shape = if (identical(m$n, 1)) "s" else "v")
}

# The model's part of the macro: its names, constants and procedures, which
# the fixed engine (.pex_vba_sim_engine) calls. `layout` gives the cells the
# macro reads and writes.
.pex_vb_model <- function(model, layout) {
  comp <- .pex_des_compile(model)
  it <- model$items
  rx <- model$reactions
  oc <- model$outcomes
  events <- model$events$name
  strategies <- model$strategies$name
  taken <- character()
  namer <- function(name, prefix) {
    base <- substr(paste0(prefix, gsub("[^A-Za-z0-9_]", "_", name)), 1L, 120L)
    out <- base
    k <- 1L
    while (tolower(out) %in% taken) {
      k <- k + 1L
      out <- paste0(base, "_", k)
    }
    taken <<- c(taken, tolower(out))
    out
  }
  par <- model$parameters$name
  calc <- model$calculations$name
  cx <- new.env(parent = emptyenv())
  cx$var <- c(stats::setNames(vapply(par, namer, "", "p_"), par),
              stats::setNames(vapply(calc, namer, "", "c_"), calc),
              stats::setNames(vapply(it$name, namer, "", "v_"), it$name))
  cx$events <- stats::setNames(vapply(events, namer, "", "EV_"), events)
  cx$strategies <- strategies
  # The resources (D90) by number and kind, and patients on one clock when
  # the model is constrained (stage 7).
  rs <- model$resources
  nr <- NROW(rs)
  cx$res <- stats::setNames(seq_len(nr), rs$name[seq_len(nr)])
  cx$res_kind <- stats::setNames(rs$kind[seq_len(nr)], rs$name[seq_len(nr)])
  # The model's tables (survey C38) by number, in the order of Live tables.
  tl <- layout$tables
  cx$tables <- stats::setNames(seq_along(tl), names(tl))
  shared <- isTRUE(model$settings$constrained)
  cx$dist <- .pex_vb_dist()
  cx$shape <- stats::setNames(rep("s", nrow(it)), it$name)
  cx$rows1 <- character()
  # Random streams: numbers the macro keeps by stream (PexStreamNew).
  streams <- .pex_des_streams(it)
  cx$streams <- stats::setNames(seq_along(streams), streams)
  cx$patient_vars <- layout$patient_data$vars
  cx$timed <- list()
  cx$dist_v <- list()
  cx$dist_v_code <- character()
  cx$n_tmp <- 0L
  # Patients who arrive over time (D330): the engine's clock is the analysis's,
  # and formulas read the time since the patient's arrival.
  arrives <- !is.null(comp$arrival_expr)
  cx$arrives <- arrives
  starts <- function(nm) endsWith(nm, .pex_cycle_endings[["start"]])
  # Changes at set times (item 258), in the order of their times as the engine
  # makes them, by an event of their own, last in the order of events. A
  # changed parameter is the patient's, with the calculations computed again
  # from it, so the parameters and calculations are saved with the items.
  tc <- model$timed_changes
  timed <- NROW(tc) > 0L
  ch_ord <- if (timed) order(tc$time, seq_len(nrow(tc))) else integer()
  # Linked patients (item 252): the names of the values each patient keeps
  # (its items, then, with changes at set times, the parameters and
  # calculations), which the group functions read of the other patients, and
  # the place of the item of the groups (0: none).
  cx$state_names <- c(it$name, if (timed) c(par, calc))
  group_item <- model$settings$group_item %||% NA
  group_slot <- if (is.na(group_item)) 0L else match(group_item, it$name)
  where_item <- function(k) paste0("Item ", .pex_q(it$name[k]))
  where_row <- function(k) {
    paste0("Reaction ", k, " (", if (nzchar(rx$event[k])) rx$event[k] else "start", ", ",
           rx$action[k], " ", rx$target[k], ")")
  }
  tr <- function(e, where) {
    tryCatch(.pex_vb_expr(e, cx), error = function(err) {
      stop("pex_write_xlsx(live = TRUE): ", where, ": ", conditionMessage(err), call. = FALSE)
    })
  }
  # The shapes of the items: a vector where any of its formulas gives one.
  sets <- which(rx$action == "set")
  for (pass in 1:5) {
    before <- list(cx$shape, cx$rows1)
    for (k in setdiff(seq_len(nrow(it)), match(streams, it$name))) {
      exprs <- c(list(comp$item_expr[[k]]), comp$react_expr[sets[rx$target[sets] == it$name[k]]])
      res <- lapply(exprs, \(e) tr(e, where_item(k)))
      shapes <- vapply(res, `[[`, "", "shape")
      # A number or NA as the first value, before a reaction makes a matrix.
      lit <- vapply(exprs, \(e) is.atomic(e) && length(e) == 1L && (is.numeric(e) || is.na(e)),
                    TRUE)
      if (any(shapes == "m")) shapes[lit] <- "m"
      # A matrix with one row in every formula (a row of covariates).
      rows1 <- vapply(res, \(r) isTRUE(r$rows1), TRUE) | lit
      cx$rows1 <- if (all(rows1) && !all(lit)) {
        union(cx$rows1, it$name[k])
      } else {
        setdiff(cx$rows1, it$name[k])
      }
      if (any(shapes == "m") && !all(shapes == "m")) {
        stop("pex_write_xlsx(live = TRUE): ", where_item(k), ": a value that is a matrix in one ",
             "formula and not in another has no macro translation yet.", call. = FALSE)
      }
      cx$shape[[it$name[k]]] <- if (any(shapes == "m")) "m" else if (any(shapes == "v")) "v" else "s"
    }
    if (identical(before, list(cx$shape, cx$rows1))) break
  }
  cx$n_tmp <- 0L
  cx$timed <- list()
  cx$dist_v <- list()
  cx$dist_v_code <- character()
  ind <- function(lines) if (length(lines)) paste0("    ", lines) else character()
  comment <- function(txt) paste0("' ", gsub("[\r\n]+", " ", txt))
  procedure <- function(head, body, foot = "End Sub") {
    # The body first: its translation counts the temporaries.
    force(body)
    temps <- if (cx$n_tmp > 0L) {
      groups <- split(paste0("t", seq_len(cx$n_tmp), " As Variant"),
                      (seq_len(cx$n_tmp) - 1L) %/% 8L)
      paste0("Dim ", vapply(groups, paste, "", collapse = ", "))
    }
    cx$n_tmp <- 0L
    c(head, ind(c(temps, body)), foot, "")
  }
  items_of <- function(level) {
    unlist(lapply(which(it$level == level), function(k) {
      if (it$name[k] %in% streams) {
        n <- tr(comp$item_expr[[k]][[2L]], where_item(k))
        return(c(comment(paste(it$name[k], "=", it$expression[k])), n$pre,
                 paste0("PexStreamNew ", cx$streams[[it$name[k]]], ", ", n$val),
                 paste0(cx$var[[it$name[k]]], " = ", .pex_vb_num(cx$streams[[it$name[k]]]))))
      }
      r <- tr(comp$item_expr[[k]], where_item(k))
      c(comment(paste(it$name[k], "=", it$expression[k])), r$pre,
        paste0(cx$var[[it$name[k]]], " = ",
               if (arrives && starts(it$name[k])) paste0("gArrival + (", r$val, ")") else r$val))
    }))
  }
  row_code <- function(k, at_start) {
    act <- rx$action[k]
    target <- rx$target[k]
    value <- function(head, clock = FALSE) {
      r <- tr(comp$react_expr[[k]], where_row(k))
      c(r$pre, paste0(head, if (clock) paste0("gArrival + (", r$val, ")") else r$val))
    }
    # A time a reaction gives an event, since the patient's arrival, on the
    # analysis's clock.
    event_time <- function(head) {
      r <- tr(comp$react_expr[[k]], where_row(k))
      c(r$pre, paste0(head, if (arrives) paste0("PexOnClock(", r$val, ", ", event_of(), ")")
                            else r$val))
    }
    event_of <- function() {
      if (!target %in% events) stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": ",
                                    .pex_q(target), " is not an event.", call. = FALSE)
      cx$events[[target]]
    }
    body <- switch(act,
      set = {
        if (!target %in% it$name) {
          stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": the macro sets only items.",
               call. = FALSE)
        }
        # Counted backward, a reaction that sets an ongoing outcome marks it, as
        # WARDEN's write flags do.
        ko <- match(target, oc$variable)
        c(value(paste0(cx$var[[target]], " = "), clock = arrives && starts(target)),
          if (backward && !is.na(ko) && oc$accrual[ko] == "ongoing" && !at_start) {
            paste0("gWrote(", ko, ") = True")
          })
      },
      schedule = if (at_start) value(paste0("PexStartTime ", event_of(), ", ")) else
        event_time(paste0("PexSchedule ", event_of(), ", ")),
      change_time = event_time(paste0("PexChangeTime ", event_of(), ", ")),
      remove = paste0("PexRemove ", event_of()),
      set_random_n = value(paste0("PexStreamSetLast ", cx$streams[[target]], ", ",
                                  .pex_vb_str(target), ", ")),
      end = "gEnd = True",
      release = {
        if (!target %in% names(cx$res) || cx$res_kind[[target]] != "units") {
          stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": ", .pex_q(target),
               " is not a resource of units.", call. = FALSE)
        }
        resume <- trimws(rx$expression[k])
        if (nzchar(resume) && !resume %in% events) {
          stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": ", .pex_q(resume),
               " is not an event.", call. = FALSE)
        }
        paste0("PexRelease ", cx$res[[target]], ", ",
               if (nzchar(resume)) cx$events[[resume]] else "0")
      },
      # A batch that starts when full (survey C31).
      join = {
        if (!target %in% names(cx$res) || cx$res_kind[[target]] != "batches") {
          stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": ", .pex_q(target),
               " is not a resource of batches.", call. = FALSE)
        }
        start <- trimws(rx$expression[k])
        if (!start %in% events) {
          stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": ", .pex_q(start),
               " is not an event.", call. = FALSE)
        }
        paste0("PexJoin ", cx$res[[target]], ", ", cx$events[[start]])
      },
      # The event for the other patients of the group, after the delay (none:
      # at once).
      signal = if (is.null(comp$react_expr[[k]])) paste0("PexSignal ", event_of(), ", 0.0") else
        value(paste0("PexSignal ", event_of(), ", ")),
      stop("pex_write_xlsx(live = TRUE): ", where_row(k), ": the action ", .pex_q(act),
           " has no macro translation yet.", call. = FALSE))
    if (!is.null(comp$cond_expr[[k]])) {
      cnd <- tr(comp$cond_expr[[k]], where_row(k))
      body <- c(cnd$pre, paste0("If PexIsTrue(", cnd$val, ") Then"), ind(body), "End If")
    }
    if (nzchar(rx$strategy[k])) {
      body <- c(paste0("If gStrategy = ", match(rx$strategy[k], strategies), " Then"), ind(body),
                "End If")
    }
    txt <- paste(act, target, if (nzchar(rx$expression[k])) paste("=", rx$expression[k]),
                 if (nzchar(rx$condition[k])) paste("if", rx$condition[k]),
                 if (nzchar(rx$strategy[k])) paste("in", rx$strategy[k]))
    c(comment(trimws(txt)), body)
  }
  cases <- function(name, values, type = "String") {
    c(paste0("Private Function ", name, "(ByVal k As Long) As ", type), "    Select Case k",
      paste0("        Case ", seq_along(values), ": ", name, " = ", values), "    End Select",
      "End Function", "")
  }
  kept <- it$name[it$output]
  backward <- identical(model$settings$accumulate, "backward")
  oc_items <- setdiff(oc$variable, it$name)
  if (length(oc_items) > 0L) {
    stop("pex_write_xlsx(live = TRUE): the outcome ", .pex_q(oc_items[1L]), " is not an item, ",
         "which the macro needs.", call. = FALSE)
  }
  weights <- stats::setNames(rep(1, nrow(oc)), oc$variable)
  cw <- .pex_cat_weights(model)
  weights[oc$variable[oc$kind == "cost"]] <- cw
  setting_cell <- function(cell) paste0("Worksheets(\"", cell[[1L]], "\").Range(\"", cell[[2L]],
                                        "\").Value")
  # The clock's units per year, written as .pex_unit_per_year computes them.
  clock <- c(years = "1.0", months = "12.0", weeks = "(365.25 / 7.0)",
             days = "365.25")[[model$settings$time_unit %||% "years"]]
  # A yearly rate per unit of the clock, the rate itself in years, as
  # .pex_clock_rate() gives it.
  per_clock <- function(cell) {
    if (clock == "1.0") cell else paste0("(1 + ", cell, ") ^ (1 / gClock) - 1")
  }
  read_inputs <- c(
    unlist(lapply(par, function(nm) paste0(cx$var[[nm]], " = ",
                                           setting_cell(layout$par_cells[[nm]])))),
    unlist(lapply(calc, function(nm) paste0(cx$var[[nm]], " = ",
                                            setting_cell(layout$calc_cells[[nm]])))),
    "' The discount rates per year, as the engine takes them per unit of its clock.",
    paste0("gClock = ", clock),
    paste0("gDrc = ", per_clock(setting_cell(layout$rate_c))),
    paste0("gDrq = ", per_clock(setting_cell(layout$rate_e))),
    # Rates that change after some years (D413), read from their cells.
    paste0("gDrN = ", length(layout$disc_after)),
    if (length(layout$disc_after)) c(
      paste0("ReDim gDrB(1 To ", length(layout$disc_after), ")"),
      paste0("ReDim gDrcA(1 To ", length(layout$disc_after), ")"),
      paste0("ReDim gDrqA(1 To ", length(layout$disc_after), ")"),
      unlist(lapply(seq_along(layout$disc_after), function(k) {
        d <- layout$disc_after[[k]]
        c(paste0("gDrB(", k, ") = ", setting_cell(d$at), " * gClock"),
          paste0("gDrcA(", k, ") = ", per_clock(setting_cell(d$costs))),
          paste0("gDrqA(", k, ") = ", per_clock(setting_cell(d$effects))))
      }))))
  n_out <- nrow(oc)
  info <- c(paste0("ReDim gOutKind(1 To ", n_out + 1L, ")"),
            paste0("ReDim gOutAccrual(1 To ", n_out + 1L, ")"),
            paste0("ReDim gOutWeight(1 To ", n_out + 1L, ")"),
            if (n_out > 0L) paste0(
              "gOutKind(", seq_len(n_out), ") = ", c(cost = 1L, qaly = 2L, other = 3L)[oc$kind],
              ": gOutAccrual(", seq_len(n_out), ") = ",
              c(ongoing = 0L, instant = 1L, cycle = 2L)[oc$accrual], ": gOutWeight(", seq_len(n_out),
              ") = ", vapply(weights, .pex_vb_num, "")))
  n_it <- nrow(it)
  # The values a patient keeps between strategies (and, on one clock, between
  # its events): its items, and the parameters and calculations a change at
  # a set time can change; on one clock also its random streams.
  state <- unname(c(cx$var[it$name], if (timed) cx$var[c(par, calc)]))
  pt_streams <- streams[it$level[match(streams, it$name)] != "run"]
  n_state <- length(state) + length(pt_streams)
  decl <- c(
    paste0("Private Const PEX_N_PATIENTS As Long = ", as.integer(model$settings$patients)),
    paste0("Private Const PEX_N_STRATEGIES As Long = ", length(strategies)),
    paste0("Private Const PEX_N_EVENTS As Long = ", length(events) + timed),
    paste0("Private Const PEX_N_MODEL_EVENTS As Long = ", length(events)),
    paste0("Private Const PEX_CHANGE_EV As Long = ", if (timed) length(events) + 1L else 0L),
    paste0("Private Const PEX_N_CHANGES As Long = ", length(ch_ord)),
    paste0("Private Const PEX_N_OUTCOMES As Long = ", n_out),
    paste0("Private Const PEX_N_KEPT As Long = ", length(kept)),
    paste0("Private Const PEX_N_STREAMS As Long = ", length(streams)),
    paste0("Private Const PEX_SHARED As Boolean = ", if (shared) "True" else "False"),
    paste0("Private Const PEX_N_RES As Long = ", nr),
    paste0("Private Const PEX_N_STATE As Long = ", n_state),
    paste0("Private Const PEX_GROUP_SLOT As Long = ", group_slot),
    paste0("Private Const PEX_N_PD_VARS As Long = ", length(layout$patient_data$vars)),
    paste0("Private Const PEX_N_PD_ROWS As Long = ", layout$patient_data$rows),
    paste0("Private Const PEX_PD_SHEET As String = ",
           .pex_vb_str(layout$patient_data$sheet %||% "")),
    paste0("Private Const PEX_PD_RANGE As String = ",
           .pex_vb_str(layout$patient_data$range %||% "")),
    paste0("Private Const PEX_BACKWARD As Boolean = ",
           if (identical(model$settings$accumulate, "backward")) "True" else "False"),
    paste0("Private Const PEX_N_DRAWS As Long = ", layout$n_draws),
    paste0("Private Const PEX_N_CONT As Long = ", layout$n_streams %||% 0L),
    paste0("Private Const PEX_N_BEFORE As Long = ", layout$n_before %||% 0L),
    paste0("Private Const PEX_N_PARTS As Long = ", layout$n_parts %||% 3L),
    paste0("Private Const PEX_EVENT_STREAMS As Boolean = ",
           if ((layout$n_parts %||% 3L) > 3L) "True" else "False"),
    paste0("Private Const PEX_DRAW_SHEET As String = ", .pex_vb_str(layout$draw_sheet)),
    paste0("Private Const PEX_DRAW_ROW As Long = ", layout$draw_row),
    paste0("Private Const PEX_SIM_SHEET As String = ", .pex_vb_str(layout$sim_sheet)),
    paste0("Private Const PEX_STATUS_ROW As Long = ", layout$status_row),
    paste0("Private Const PEX_MEAN_ROW As Long = ", layout$mean_row),
    paste0("Private Const PEX_PATIENT_ROW As Long = ", layout$patient_row),
    paste0("Private Const ", cx$events, " As Long = ", seq_along(events)),
    "", "' The model's parameters (p_), calculations (c_) and items (v_).",
    paste0("Private ", cx$var, " As Variant"),
    "Private gSaveRun() As Variant", "Private gSavePatient() As Variant", "")
  save <- function(name, store) {
    procedure(paste0("Private Sub ", name, "()"), c(
      paste0("ReDim ", store, "(1 To ", max(1L, length(state)), ")"),
      if (length(state) > 0L) paste0(store, "(", seq_along(state), ") = ", state)))
  }
  restore <- function(name, store) {
    procedure(paste0("Private Sub ", name, "()"),
              if (length(state) > 0L) paste0(state, " = ", store, "(", seq_along(state), ")"))
  }
  react <- function() {
    c("Select Case ev", unlist(lapply(seq_along(events), function(j) {
      rows <- which(rx$event == events[j])
      c(paste0("Case ", cx$events[[j]]), ind(c(unlist(lapply(rows, row_code, at_start = FALSE)),
                                               if (timed) "If Not gEnd Then PexChangeGuard")))
    })), if (timed) c("Case PEX_CHANGE_EV", "    PexChangeEvent"), "End Select")
  }
  # Each change's new value, set (TRUE for a parameter, after which the
  # calculations are computed again), and the calculations in their order.
  # Counted backward, a change at the change event marks an ongoing outcome
  # as written, as WARDEN's write flags see any assignment in a reaction.
  change_make <- function() {
    if (!timed) return("PexChangeMake = False")
    numbers <- unique(c(oc$variable, it$name[it$output]))
    ongoing <- oc$variable[oc$accrual == "ongoing"]
    c("PexChangeMake = False", "Select Case k", unlist(lapply(seq_along(ch_ord), function(j) {
      k <- ch_ord[j]
      target <- tc$input[k]
      r <- tr(comp$change_expr[[k]], paste0("Changes at set times, row ", k))
      what <- .pex_vb_str(paste0("the change of ", target, " at time ", format(tc$time[k])))
      set <- if (target %in% par) {
        c(paste0(cx$var[[target]], " = PexChangeParameter(", r$val, ", ", what, ")"),
          "PexChangeMake = True")
      } else if (target %in% numbers) {
        paste0(cx$var[[target]], " = PexChangeNumber(", r$val, ", ", what, ", ",
               .pex_vb_str(target), ")")
      } else {
        paste0(cx$var[[target]], " = ", r$val)
      }
      if (backward && target %in% ongoing) {
        set <- c(set, paste0("If atEvent Then gWrote(", match(target, oc$variable), ") = True"))
      }
      c(paste0("Case ", j), ind(c(comment(paste(target, "=", tc$value[k])), r$pre, set)))
    })), "End Select")
  }
  # A change's time, and its kind (1 a parameter, 2 an item), by its order.
  change_cases <- function(name, type, values) {
    c(paste0("Private Function ", name, "(ByVal k As Long) As ", type),
      if (length(values) > 0L) {
        c("    Select Case k", paste0("        Case ", seq_along(values), ": ", name, " = ", values),
          "    End Select")
      },
      "End Function", "")
  }
  recalc <- function() {
    if (!timed || length(calc) == 0L) return(NULL)
    ord <- .pex_calc_order(calc, lapply(comp$calc_expr, all.vars))$order
    unlist(lapply(ord, function(k) {
      r <- tr(comp$calc_expr[[k]], paste0("Calculation ", .pex_q(calc[k]),
                                          " (computed again after a change at a set time)"))
      c(r$pre, paste0(cx$var[[calc[k]]], " = ", r$val))
    }))
  }
  # The patients' rows of the patient data, drawn as PExEasy drew them
  # (replicate_profiles()'s sample.int(), after the run's items).
  ps <- model$settings
  pd_rows <- if (layout$patient_data$rows > 0L &&
                 !identical(ps$patient_rows %||% "in_order", "in_order")) {
    repl <- if (identical(ps$patient_rows, "with_replacement")) "1.0" else "0.0"
    w <- ps$patient_weight %||% NA
    n_rows <- paste0(layout$patient_data$rows, ".0")
    c("' The patients' rows of the patient data, drawn as PExEasy drew them.",
      paste0("gPdRows = ", if (is.na(w)) {
        paste0("PexSampleInt(", n_rows, ", CDbl(PEX_N_PATIENTS), ", repl, ")")
      } else {
        paste0("PexSampleProb(", n_rows, ", CDbl(PEX_N_PATIENTS), ", repl, ", PexPdColumn(",
               match(w, layout$patient_data$vars), "))")
      }))
  }
  # The patient's arrival time (D330), one number of years, 0 or more, first
  # among the patient's values (translated in its procedure, which declares
  # its temporaries).
  arrival <- function() {
    if (!arrives) return(NULL)
    r <- tr(comp$arrival_expr, "The arrival time (Settings)")
    c(comment(paste("arrival =", model$settings$arrival)), r$pre,
      paste0("gArrival = PexArrival(", r$val, ")"))
  }
  # The resources' units, shared values and places in each session, from
  # their formulas.
  resources <- unlist(lapply(seq_len(nr), function(k) {
    r <- tr(comp$resource_expr[[k]], paste0("Resource ", .pex_q(rs$name[k])))
    nm <- .pex_vb_str(rs$name[k])
    c(comment(paste(rs$name[k], "=", rs$expression[k])), r$pre,
      switch(rs$kind[k],
             units = c(paste0("gRSize0(", k, ") = PexUnits(", r$val, ", ", nm, ")"),
                       paste0("gRSize(", k, ") = gRSize0(", k, ")")),
             sessions = paste0("gSSeats(", k, ") = PexSeats(", r$val, ", ", nm, ")"),
             batches = paste0("gBSize(", k, ") = PexBatchSize(", r$val, ", ", nm, ")"),
             stock = paste0("gKLevel0(", k, ") = PexStockStart(", r$val, ", ", nm, ")"),
             paste0("gSV(", k, ") = ", r$val)))
  }))
  # What the model fixes for each resource: the event that ends a use of a
  # pre-emptive one, the event that one whose units change at set times gives
  # the next in line, the sessions' interval and first time, and the plan of
  # changes of units (its steps in the order of their times and resources).
  ends <- .pex_res_preempt_events(model)
  plan <- if (nr > 0L) .pex_res_plan(model)
  res_info <- c(
    unlist(lapply(names(ends), \(nm) paste0("gRPreEnd(", cx$res[[nm]], ") = ",
                                            cx$events[[ends[[nm]]]]))),
    unlist(lapply(names(plan$resume), \(nm) paste0("gRResume(", cx$res[[nm]], ") = ",
                                                   cx$events[[plan$resume[[nm]]]]))),
    unlist(lapply(which(rs$kind %in% "stock"), function(k) {
      flow <- .pex_res_stock(rs$schedule[k])
      paste0("gKIn0(", k, ") = ", .pex_vb_num(flow$inflow), ": gKOut0(", k, ") = ",
             .pex_vb_num(flow$outflow))
    })),
    unlist(lapply(which(rs$kind %in% "sessions"), function(k) {
      times <- .pex_res_sessions(rs$schedule[k])
      c(paste0("gSInt(", k, ") = ", .pex_vb_num(times$interval)),
        paste0("gSFirst(", k, ") = ", .pex_vb_num(times$first)))
    })),
    if (!is.null(plan)) {
      st <- plan$steps
      n_st <- nrow(st)
      c(paste0("gPlN = ", n_st), paste0("ReDim gPlT(1 To ", n_st, ")"),
        paste0("ReDim gPlR(1 To ", n_st, ")"), paste0("ReDim gPlU(1 To ", n_st, ")"),
        paste0("gPlT(", seq_len(n_st), ") = ", vapply(st$time, .pex_vb_num, ""), ": gPlR(",
               seq_len(n_st), ") = ", unname(cx$res[st$resource]), ": gPlU(", seq_len(n_st),
               ") = ", st$units),
        paste0("gPlNT = ", length(plan$times)),
        paste0("ReDim gPlTimes(1 To ", length(plan$times), ")"),
        paste0("gPlTimes(", seq_along(plan$times), ") = ",
               vapply(plan$times, .pex_vb_num, "")))
    })
  at_st <- length(state) + seq_along(pt_streams)
  procs <- c(
    procedure("Private Sub PexModelInfo()", info),
    procedure("Private Sub PexResources()", resources),
    procedure("Private Sub PexLoadTables()", .pex_vb_load_tables(tl, layout$tables_sheet)),
    procedure("Private Sub PexResInfo()", res_info),
    procedure("Private Function PexGroupLive() As Variant",
              paste0("PexGroupLive = ", if (group_slot > 0L) cx$var[[group_item]] else "Null"),
              "End Function"),
    procedure("Private Sub PexSaveItems(ByVal p As Long)", c(
      if (length(state) > 0L) paste0("gPt(p, ", seq_along(state), ") = ", state),
      if (length(pt_streams) > 0L) {
        paste0("gPt(p, ", at_st, ") = PexStreamGet(", cx$streams[pt_streams], ")")
      })),
    procedure("Private Sub PexLoadItems(ByVal p As Long)", c(
      if (length(state) > 0L) paste0(state, " = gPt(p, ", seq_along(state), ")"),
      if (length(pt_streams) > 0L) {
        paste0("PexStreamPut ", cx$streams[pt_streams], ", gPt(p, ", at_st, ")")
      })),
    procedure("Private Sub PexReadInputs()", read_inputs),
    procedure("Private Sub PexRunItems()", c(items_of("run"), pd_rows)),
    procedure("Private Sub PexPatientItems()",
              c(arrival(), if (timed) "PexChanges 1, gArrival", items_of("patient"))),
    procedure("Private Sub PexStrategyItems()", items_of("patient_strategy")),
    procedure("Private Sub PexStart()",
              c(unlist(lapply(which(!nzchar(rx$event)), row_code, at_start = TRUE)),
                if (arrives) c("' Every event's time moves to the analysis's clock.",
                               paste0("gEvTime(", cx$events, ") = gArrival + gEvTime(",
                                      cx$events, ")")))),
    procedure("Private Sub PexReact(ByVal ev As Long)", react()),
    procedure("Private Function PexChangeMake(ByVal k As Long, ByVal atEvent As Boolean) As Boolean",
              change_make(), "End Function"),
    procedure("Private Sub PexRecalc()", recalc()),
    change_cases("PexChangeAt", "Double", vapply(tc$time[ch_ord], .pex_vb_num, "")),
    change_cases("PexChangeKind", "Long", ifelse(tc$input[ch_ord] %in% par, 1L, 2L)),
    procedure("Private Sub PexResetInstant()",
              if (any(oc$accrual == "instant")) {
                paste0(cx$var[oc$variable[oc$accrual == "instant"]], " = 0.0")
              }),
    procedure("Private Sub PexOutcomes(ByVal j As Long)", c(
      if (n_out > 0L) paste0("gRowVal(", seq_len(n_out), ", j) = PexNumber(",
                             cx$var[oc$variable], ", ", .pex_vb_str(oc$variable), ")"),
      # An outcome counted per cycle: its cycles' length, start and most, its
      # items' or their defaults (1, 0 and no limit).
      unlist(lapply(which(oc$accrual == "cycle"), function(k) {
        part <- function(ending, default) {
          nm <- paste0(oc$variable[k], ending)
          if (nm %in% it$name) cx$var[[nm]] else default
        }
        c(paste0("gRowCl(", k, ", j) = PexNumber(", part("_cycle_l", "1.0"), ", ",
                 .pex_vb_str(paste0(oc$variable[k], "_cycle_l")), ")"),
          paste0("gRowCs(", k, ", j) = PexNumber(",
                 part("_cycle_starttime", if (arrives) "gArrival" else "0.0"), ", ",
                 .pex_vb_str(paste0(oc$variable[k], "_cycle_starttime")), ")"),
          paste0("gRowCm(", k, ", j) = ", part("_max_cycles", "Null")))
      })))),
    save("PexSaveRun", "gSaveRun"), restore("PexRestoreRun", "gSaveRun"),
    save("PexSavePatient", "gSavePatient"), restore("PexRestorePatient", "gSavePatient"),
    c("Private Function PexKept(ByVal k As Long) As Variant",
      if (length(kept) > 0L) c("    Select Case k",
                               paste0("        Case ", seq_along(kept), ": PexKept = ",
                                      cx$var[kept]), "    End Select"),
      "End Function", ""),
    cases("PexStrategyName", .pex_vb_str(strategies)),
    cases("PexEventName", .pex_vb_str(c(events, if (timed) "a change at a set time"))),
    c("Private Function PexStrategyIndex(ByVal name As String) As Long",
      "    Select Case name",
      paste0("        Case ", .pex_vb_str(strategies), ": PexStrategyIndex = ",
             seq_along(strategies)),
      "        Case Else: PexStrategyIndex = -1", "    End Select", "End Function", ""))
  # The formulas of time of qtimecov() and adj_val(), and their dispatcher.
  n_timed <- length(cx$timed)
  procs <- c(procs, unlist(cx$timed), cx$dist_v_code,
             "Private Function PexTimedValue(ByVal k As Long, ByVal at As Double) As Variant",
             if (n_timed > 0L) c("    Select Case k",
                                 paste0("        Case ", seq_len(n_timed),
                                        ": PexTimedValue = PexTimed", seq_len(n_timed), "(at)"),
                                 "    End Select"),
             "End Function", "")
  list(decl = decl, procs = procs)
}

# The live sheets of a simulation -------------------------------------------------------

# What the macro does not run yet: a message naming the first such feature
# of the simulation `model`, or NULL.
.pex_xl_sim_unsupported <- function(model) {
  s <- model$settings
  oc <- model$outcomes
  rx <- model$reactions
  rs <- model$resources
  shared <- isTRUE(s$constrained)
  checks <- c(
    `resources its patients do not share (constrained is off)` = NROW(rs) > 0L && !shared,
    `reactions of an action the macro does not know` =
      any(!rx$action %in% c("set", "set_random_n", "schedule", "change_time", "remove",
                            "release", "signal", "join", "end")))
  # (Tables are read from the sheet Live tables, by the calculations and by
  # the macro's lookups, survey C38.)
  if (any(checks)) {
    return(paste0("the simulation has ", names(checks)[checks][1L], ", which the workbook's ",
                  "macro does not run yet"))
  }
  NULL
}

# The sheets Random numbers and Simulation of the live workbook of the
# simulation `model`, after the parameters and calculations (`base`): gives
# the macro's code, the model's part after the fixed engine.
.pex_xl_sim <- function(model, prep, wb, base) {
  rec <- .pex_sim_record(model)
  draws <- .pex_sim_rows(rec$draws)
  n_draws <- nrow(draws)
  if (n_draws > 1000000L) {
    stop("pex_write_xlsx(live = TRUE): the simulation draws ", n_draws, " random numbers, ",
         "more than a sheet holds; write it with fewer patients.", call. = FALSE)
  }
  st <- .pex_xl_style
  sh <- .pex_xl_new(wb, "Random numbers", paste(
    "Live: every random number of PExEasy's run, in the order drawn, which the macro",
    "PEX_RunSimulation replays."))
  sh$widths <- c(9, 16, 7, 18, 8, 14, 14, 12, 18, 18, 7, 6)
  r <- .pex_xl_heading(sh, "Random numbers", c(
    paste("Every random number PExEasy's run drew, in order: the run's items first (no",
          "patient), then each patient's items (no strategy), then each strategy's draws."),
    paste("The macro uses the value drawn while a draw's parameters are those of this run;",
          "when an input changes them, it uses the standard value, the value's place in its",
          "distribution:"),
    paste("u a uniform (for counts the middle of the value's step), z a standard normal value,",
          "h a cumulative hazard, l a standard logistic value, g the distribution function."),
    paste("Part: the stream of R's generator the draw came from (1 the patient's items, 2 the",
          "strategy's items, 3 its events, 0 the run's items; with each event's own random",
          "numbers, 3 + k the reactions to the k-th event). A draw that R makes by rejection",
          "(gamma, beta, Poisson, binomial, sample()) whose parameters change is made again as",
          "R makes it, from R's state before it (columns V to AB), and its part goes on with",
          "R's stream.")))
  head_row <- r + 1L
  .pex_xl_put(sh, head_row, 1:12, style = st[["header"]], txt = c(
    "Patient", "Strategy", "Draw", "Function", "Values", "Parameter 1", "Parameter 2",
    "Parameter 3", "Value", "Standard value", "Kind", "Part"))
  draw_row <- head_row + 1L
  if (n_draws > 0L) {
    rows <- draw_row + seq_len(n_draws) - 1L
    .pex_xl_put(sh, rows, 1L, num = draws$patient)
    .pex_xl_put(sh, rows, 2L, txt = draws$strategy)
    .pex_xl_put(sh, rows, 3L, num = draws$draw)
    .pex_xl_put(sh, rows, 4L, txt = draws$fn)
    .pex_xl_put(sh, rows, 5L, num = draws$count)
    for (j in 1:3) .pex_xl_put(sh, rows, 5L + j, num = draws[[paste0("p", j)]])
    .pex_xl_put(sh, rows, 9L, num = draws$value)
    .pex_xl_put(sh, rows, 10L, num = draws$standard)
    .pex_xl_put(sh, rows, 11L, txt = draws$kind)
    .pex_xl_put(sh, rows, 12L, num = draws$part)
  }
  # Each patient's stream past its recorded draws (stage 9a): the generator's
  # six numbers, as unsigned whole numbers.
  streams <- rec$streams
  n_streams <- length(streams)
  if (n_streams > 0L) {
    .pex_xl_put(sh, head_row - 1L, 13L, style = st[["bold"]], txt = paste(
      "Where each patient's random numbers go on (R's L'Ecuyer-CMRG generator after the",
      "patient's last draw in its events), for draws that an input adds"))
    .pex_xl_put(sh, head_row, 13:21, style = st[["header"]],
                txt = c("Patient", "Strategy", paste("State", 1:6), "Part"))
    keys <- strsplit(names(streams), "\037", fixed = TRUE)
    srows <- draw_row + seq_len(n_streams) - 1L
    .pex_xl_put(sh, srows, 13L, num = as.numeric(vapply(keys, `[`, "", 1L)))
    .pex_xl_put(sh, srows, 14L, txt = vapply(keys, `[`, "", 2L))
    state <- do.call(rbind, lapply(streams, .pex_sim_unsigned))
    for (j in 1:6) .pex_xl_put(sh, srows, 14L + j, num = state[, j])
    .pex_xl_put(sh, srows, 21L, num = as.numeric(vapply(keys, `[`, "", 3L)))
  }
  # R's state before each draw by rejection (D396): the draw's row among
  # those above, and the generator's six numbers.
  before <- attr(draws, "before")
  n_before <- length(before$row)
  if (n_before > 0L) {
    .pex_xl_put(sh, head_row - 1L, 22L, style = st[["bold"]], txt = paste(
      "R's state before each draw that R makes by rejection, from which the macro draws it",
      "again when an input changes its parameters"))
    .pex_xl_put(sh, head_row, 22:28, style = st[["header"]],
                txt = c("Draw row", paste("State", 1:6)))
    brows <- draw_row + seq_len(n_before) - 1L
    .pex_xl_put(sh, brows, 22L, num = before$row)
    bstate <- do.call(rbind, before$state)
    for (j in 1:6) .pex_xl_put(sh, brows, 22L + j, num = bstate[, j])
  }
  if (n_streams > 0L || n_before > 0L) {
    sh$widths <- c(sh$widths, 9, 16, rep(12, 6), 3, 9, rep(12, 6))
  }
  # The patient data, a row for each patient in order and a column for each
  # variable, which patient_value() reads.
  pd <- model$patient_data
  pd_vars <- unique(pd$variable)
  pd_layout <- list(vars = pd_vars, rows = 0L)
  if (length(pd_vars) > 0L) {
    pds <- .pex_xl_new(wb, "Patient data", paste(
      "Live: the patients' values, which patient_value() reads, a row for each patient in",
      "order."))
    pds$widths <- c(10, rep(14, length(pd_vars)))
    drawn <- !identical(model$settings$patient_rows %||% "in_order", "in_order")
    w <- model$settings$patient_weight %||% NA
    r <- .pex_xl_heading(pds, "Patient data", c(
      "Each patient's value of each variable of the patient data, which the macro reads.",
      if (!drawn) "Patient i of the simulation takes row i." else paste0(
        "The simulation's patients are drawn from these rows, ",
        if (identical(model$settings$patient_rows, "with_replacement")) "with" else "without",
        " replacement", if (!is.na(w)) paste0(", each row's chance in proportion to ", w),
        ", as PExEasy drew them (the draw is on the sheet Random numbers).")))
    .pex_xl_put(pds, r + 1L, seq_len(1L + length(pd_vars)), style = st[["header"]],
                txt = c("Patient", pd_vars))
    ids <- sort(unique(pd$patient))
    prow <- r + 1L + seq_along(ids)
    .pex_xl_put(pds, prow, 1L, num = ids)
    for (j in seq_along(pd_vars)) {
      d <- pd[pd$variable == pd_vars[j], ]
      .pex_xl_put(pds, prow, 1L + j, num = d$value[match(ids, d$patient)])
    }
    pd_layout <- list(vars = pd_vars, rows = length(ids), sheet = pds$name,
                      range = paste0("B", prow[1L], ":", .pex_xlsx_columns(1L + length(pd_vars)),
                                     prow[length(prow)]))
  }
  # Simulation: the means, compared, and each patient's results.
  strategies <- model$strategies$name
  K <- length(strategies)
  pt <- rec$out$patients
  kept <- model$items$name[model$items$output]
  sim <- .pex_xl_new(wb, "Simulation", paste(
    "Live: the simulation's results, which the macro PEX_RunSimulation computes again from",
    "the inputs and the random numbers; until it runs, PExEasy's."))
  sim$widths <- c(18, 14, 12, 12, 16, 14, 14, rep(12, length(kept)))
  r <- .pex_xl_heading(sim, "Simulation", c(
    paste("Run the macro PEX_RunSimulation to simulate the patients again with the inputs of",
          "this workbook: in Excel, View > Macros (Alt+F8); in LibreOffice, Tools > Macros >",
          "Run Macro, VBAProject > PExEasySim."),
    paste("With the inputs as written it gives PExEasy's results; with others it makes every",
          "draw as R does, from each patient's streams of R's random numbers (R's own algorithms",
          "for draws by rejection), as PExEasy's run with the same seed does. The status line",
          "counts any value made again from its standard value or from the macro's own",
          "generator, which marks a run that differs from PExEasy's by chance."),
    paste("Results agree to the last digits of the arithmetic, which can differ between",
          "spreadsheets and computers: a formula that jumps at a value a patient's time reaches",
          "exactly (a spline's knot met by a step of adj_val(), a test such as time < 5) can,",
          "rarely, take the other side."),
    paste("The macro's code is on the sheet Macro code, as text to paste into a module where",
          "the workbook's macros do not load.")))
  status_row <- r + 1L
  .pex_xl_put(sim, status_row, 1L, txt = "Status", style = st[["bold"]])
  .pex_xl_put(sim, status_row, 2L, txt = paste(
    "PExEasy's results, as written; run PEX_RunSimulation to compute them in this workbook."))
  mean_head <- status_row + 2L
  labels <- c("Costs", "QALYs", "Life years", "Costs (undiscounted)", "QALYs (undiscounted)",
              "Life years (undiscounted)")
  .pex_xl_put(sim, mean_head, 1:7, txt = c("Mean of the patients", labels),
              style = st[["header"]])
  mean_row <- mean_head + 1L
  mrows <- mean_row + seq_len(K) - 1L
  cols <- c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")
  .pex_xl_put(sim, mrows, 1L, txt = strategies)
  for (j in seq_along(cols)) {
    m <- vapply(strategies, \(s) mean(pt[[cols[j]]][pt$strategy == s]), 1)
    .pex_xl_put(sim, mrows, 1L + j, num = m,
                style = if (j %in% c(1L, 4L)) st[["money"]] else st[["value"]])
  }
  # Live PSA's base case reads the means (stage 6d).
  base$res_sheet <- sim$name
  base$res_rows <- mrows
  base$res_totals <- cbind(cost = vapply(strategies, \(s) mean(pt$cost[pt$strategy == s]), 1),
                           qaly = vapply(strategies, \(s) mean(pt$qaly[pt$strategy == s]), 1))
  # Each strategy against the comparator, as formulas of the means.
  comp <- model$settings$comparator
  ci <- match(comp, strategies)
  cmp_head <- mean_row + K + 1L
  .pex_xl_put(sim, cmp_head, 1:5, style = st[["header"]], txt = c(
    paste("Compared with", comp), "Incremental costs", "Incremental QALYs", "ICER",
    "Net monetary benefit"))
  others <- setdiff(seq_len(K), ci)
  crows <- cmp_head + seq_along(others)
  ref <- function(k, col) paste0(.pex_xlsx_columns(col), mrows[k])
  dc <- vapply(others, \(k) mean(pt$cost[pt$strategy == strategies[k]]) -
                 mean(pt$cost[pt$strategy == comp]), 1)
  dq <- vapply(others, \(k) mean(pt$qaly[pt$strategy == strategies[k]]) -
                 mean(pt$qaly[pt$strategy == comp]), 1)
  .pex_xl_put(sim, crows, 1L, txt = strategies[others])
  .pex_xl_put(sim, crows, 2L, num = dc, formula = paste0(ref(others, 2L), "-", ref(ci, 2L)),
              style = st[["result_money"]])
  .pex_xl_put(sim, crows, 3L, num = dq, formula = paste0(ref(others, 3L), "-", ref(ci, 3L)),
              style = st[["result_value"]])
  icer <- ifelse(dq == 0, NA_real_, dc / dq)
  .pex_xl_put(sim, crows, 4L, num = icer, txt = ifelse(dq == 0, "", NA_character_),
              formula = paste0("IF(C", crows, "=0,\"\",B", crows, "/C", crows, ")"),
              style = st[["result_money"]])
  .pex_xl_put(sim, crows, 5L, num = model$settings$wtp * dq - dc,
              formula = paste0("pex_threshold*C", crows, "-B", crows),
              style = st[["result_money"]])
  pat_head <- cmp_head + length(others) + 2L
  .pex_xl_put(sim, pat_head, seq_len(8L + length(kept)), style = st[["header"]],
              txt = c("Strategy", "Patient", labels, kept))
  patient_row <- pat_head + 1L
  prow <- patient_row + seq_len(nrow(pt)) - 1L
  .pex_xl_put(sim, prow, 1L, txt = pt$strategy)
  .pex_xl_put(sim, prow, 2L, num = pt$patient)
  for (j in seq_along(cols)) .pex_xl_put(sim, prow, 2L + j, num = pt[[cols[j]]])
  for (j in seq_along(kept)) .pex_xl_put(sim, prow, 8L + j, num = as.numeric(pt[[kept[j]]]))
  # The cells the macro reads: each parameter's value used and calculation, and
  # the discount rates.
  cell <- function(sheet, row, col) list(sheet, paste0(.pex_xlsx_columns(col), row))
  name_cell <- function(nm) {
    ref <- wb$names$ref[wb$names$name == nm][1L]
    list(sub("^'?(.*?)'?!.*$", "\\1", ref), gsub("[$]", "", sub(".*!", "", ref)))
  }
  layout <- list(
    par_cells = lapply(stats::setNames(model$parameters$name, model$parameters$name),
                       \(nm) cell(base$sheet, base$rows[[nm]], 6L)),
    calc_cells = lapply(stats::setNames(model$calculations$name, model$calculations$name),
                        \(nm) cell(base$calc_sheet$name, base$calc_rows[[nm]], 3L)),
    rate_c = name_cell("pex_disc_costs"), rate_e = name_cell("pex_disc_effects"),
    disc_after = lapply(seq_along(prep$disc_steps$years$costs$breaks), function(k) {
      list(at = name_cell(paste0("pex_disc_after_", k)),
           costs = name_cell(paste0("pex_disc_costs_after_", k)),
           effects = name_cell(paste0("pex_disc_effects_after_", k)))
    }),
    n_draws = n_draws, n_streams = n_streams, n_before = n_before, draw_sheet = sh$name,
    draw_row = draw_row,
    n_parts = 3L + if (isTRUE(model$settings$event_streams)) nrow(model$events) else 0L,
    sim_sheet = sim$name,
    status_row = status_row, mean_row = mean_row, patient_row = patient_row,
    patient_data = pd_layout, tables = base$tables %||% list(),
    tables_sheet = base$tables_sheet %||% "")
  code <- .pex_vb_model(model, layout)
  c("Option Explicit", "", strsplit(.pex_vba_sim_head, "\n")[[1L]][-1L], "", code$decl,
    strsplit(.pex_vba_sim_engine, "\n")[[1L]][-1L], "",
    strsplit(.pex_vba_sim_shared, "\n")[[1L]][-1L], "", code$procs)
}
