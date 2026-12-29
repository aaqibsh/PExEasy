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
  body <- bquote({
    if (identical(.pex_sim_state$rec$mode, "replay")) {
      .(as.call(c(list(as.name("list")), values)))
      return(.pex_sim_draw(.(fname), NULL, parent.frame()))
    }
    .value <- .(as.call(c(list(fn), pass)))
    .pex_sim_draw(.(fname), .(as.call(c(list(as.name("list")), values))), parent.frame(),
                  .value)
  })
  as.call(c(list(call("(", call("function", as.pairlist(args), body))), as.list(e)[-1L]))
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
                                            value = value)
  value
}

# The base case of a simulation with each draw recorded (`replay` NULL), or
# replayed from a recording: the engine's output and the draws, in order.
.pex_sim_record <- function(model, replay = NULL) {
  rec <- new.env(parent = emptyenv())
  rec$rows <- if (is.null(replay)) list() else replay
  rec$mode <- if (is.null(replay)) "record" else "replay"
  rec$next_row <- 1L
  .pex_sim_state$rec <- rec
  on.exit(rm("rec", envir = .pex_sim_state))
  prep <- .pex_prepare(model)
  out <- .pex_des_engine(prep, rbind(.pex_base_values(model)), "base case", keep_patients = TRUE)
  if (identical(rec$mode, "replay") && rec$next_row != length(replay) + 1L) {
    stop("The replay used ", rec$next_row - 1L, " of the ", length(replay), " recorded draws.",
         call. = FALSE)
  }
  list(out = out, draws = rec$rows)
}

# Random numbers ---------------------------------------------------------------------------

# Each draw's effective parameters and kind of standard value (D384, stage 6):
# u, a uniform (for discrete draws the middle of the value's step of the
# distribution function); z, a standard normal value; h, a cumulative hazard
# (a standard exponential value); l, a standard logistic value; g, the value
# of the distribution function, for draws that R does not make by inversion.
# A changed parameter gives the value from the standard value by the
# distribution's inverse, which for u, z, h and l is the value R draws.
.pex_sim_kinds <- list(
  runif = "u", rnorm = "z", rlnorm = "z", rexp = "h", rweibull = "h", rweibullPH = "h",
  rgompertz = "h", rllogis = "h", rlogis = "l", rbinom = "u", rpois = "u", rgamma = "g",
  rbeta = "g", sample.int = "u", `draw_tte exp` = "h", `draw_tte weibull` = "h",
  `draw_tte weibullPH` = "h", `draw_tte llogis` = "h", `draw_tte gompertz` = "h",
  `draw_tte lnorm` = "z", `draw_tte norm` = "z", `draw_tte gamma` = "g", `draw_tte beta` = "g")

# The name of a recorded draw (draw_tte() with its distribution) and its
# parameters: a list of the function's name, kind and up to three parameter
# vectors.
.pex_sim_params <- function(fname, a) {
  bt <- function(default) if (is.null(a$beta_tx)) default else a$beta_tx
  out <- switch(fname,
    runif = list(a$min, a$max), rnorm = list(a$mean, a$sd), rlnorm = list(a$meanlog, a$sdlog),
    rexp = list(a$rate), rweibull = list(a$shape, a$scale), rweibullPH = list(a$shape, a$scale),
    rgompertz = list(a$shape, a$rate), rllogis = list(a$shape, a$scale),
    rlogis = list(a$location, a$scale), rbinom = list(a$size, a$prob), rpois = list(a$lambda),
    rgamma = list(a$shape, 1 / a$scale),
    rbeta = list(a$shape1, a$shape2), sample.int = list(a$n, a$size, as.numeric(a$replace)),
    draw_tte = switch(a$dist,
      exp = list(exp(a$coef1 + log(bt(1)))),
      weibull = , weibullPH = , llogis = list(exp(a$coef1), exp(a$coef2 + log(bt(1)))),
      gompertz = list(a$coef1, exp(a$coef2 + log(bt(1)))),
      lnorm = list(a$coef1 - log(bt(1)), exp(a$coef2)), norm = list(a$coef1 - bt(0), a$coef2),
      gamma = list(exp(a$coef1), exp(a$coef2 + log(bt(1)))),
      beta = list(a$coef1, a$coef2)))
  name <- if (fname == "draw_tte") paste("draw_tte", a$dist) else fname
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
    rnorm = , norm = ifelse(p2 > 0, (x - p1) / p2, 0),
    rlnorm = , lnorm = ifelse(p2 > 0, (log(x) - p1) / p2, 0),
    rexp = , exp = x * p1,
    rweibull = , weibull = (x / p2)^p1,
    rweibullPH = , weibullPH = p2 * x^p1,
    rgompertz = , gompertz = ifelse(p1 == 0, p2 * x, p2 / p1 * expm1(p1 * x)),
    rllogis = , llogis = log1p((x / p2)^p1),
    rlogis = (x - p1) / p2,
    rbinom = (stats::pbinom(x - 1, p1, p2) + stats::pbinom(x, p1, p2)) / 2,
    rpois = (stats::ppois(x - 1, p1) + stats::ppois(x, p1)) / 2,
    rgamma = , gamma = stats::pgamma(x, p1, p2),
    rbeta = , beta = stats::pbeta(x, p1, p2))
}

# The uniforms of a draw of sample.int(n, size, replace): R's draw without
# replacement takes, for each value, a place among those left (as a partial
# Fisher-Yates shuffle), and the uniform is the middle of that place's share.
.pex_sim_sample_u <- function(n, size, replace, value) {
  if (replace || size < 2L) return((value - 0.5) / n)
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

# The sheet of the recorded draws: a row for each value drawn, in the order
# of the run, with the draw's patient (NA in the run's items), strategy (NA
# in the items of the run and of patients), number in its patient and
# strategy, function, count, parameters, value, standard value and kind.
.pex_sim_rows <- function(draws) {
  n_rows <- sum(vapply(draws, \(d) length(d$value), 1L))
  na_int <- rep(NA_integer_, n_rows)
  na_txt <- rep(NA_character_, n_rows)
  na_num <- rep(NA_real_, n_rows)
  out <- data.frame(patient = na_int, strategy = na_txt, draw = na_int, fn = na_txt,
                    count = na_int, p1 = na_num, p2 = na_num, p3 = na_num, value = na_num,
                    standard = na_num, kind = na_txt, stringsAsFactors = FALSE)
  r <- 0L
  group <- ""
  k <- 0L
  for (d in draws) {
    # sample() can draw text, whose places below are the values kept.
    x <- if (is.character(d$value)) rep(NA_real_, length(d$value)) else as.numeric(d$value)
    m <- length(x)
    if (m == 0L) next
    key <- paste(d$key$patient, d$key$strategy)
    k <- if (identical(key, group)) k + 1L else 1L
    group <- key
    a <- d$args
    if (d$fname == "sample") {
      if (!is.null(a$prob)) {
        stop("pex_write_xlsx(live = TRUE): the simulation draws with sample() and ",
             "probabilities, which the workbook's macro does not make yet.", call. = FALSE)
      }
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
      a <- list(n = n, size = a$size %||% n, replace = isTRUE(a$replace))
    }
    pp <- .pex_sim_params(d$fname, a)
    if (is.null(pp$kind)) {
      stop("pex_write_xlsx(live = TRUE): the simulation draws with ", pp$name, "(), which the ",
           "workbook's macro does not make yet.", call. = FALSE)
    }
    p <- lapply(pp$p, \(v) rep_len(as.numeric(v), m))
    std <- if (pp$name == "sample.int") {
      .pex_sim_sample_u(p[[1L]][1L], m, isTRUE(p[[3L]][1L] == 1), x)
    } else {
      .pex_sim_standard(pp$name, x, p)
    }
    rows <- r + seq_len(m)
    out$patient[rows] <- d$key$patient
    out$strategy[rows] <- d$key$strategy
    out$draw[rows] <- k
    out$fn[rows] <- pp$name
    out$count[rows] <- m
    for (j in seq_along(p)) out[[paste0("p", j)]][rows] <- p[[j]]
    out$value[rows] <- x
    out$standard[rows] <- std
    out$kind[rows] <- pp$kind
    r <- r + m
  }
  out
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

.pex_vb_str <- function(x) paste0("\"", gsub("\"", "\"\"", x, fixed = TRUE), "\"")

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
  rpois = list(function(n, lambda) NULL, "lambda"),
  rgamma = list(function(n, shape, rate = 1, scale = 1 / rate) NULL, c("shape", "scale")),
  rbeta = list(function(n, shape1, shape2, ncp = 0) NULL, c("shape1", "shape2")))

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
  sub <- function(x) .pex_vb_expr(x, cx)
  ind <- function(lines) if (length(lines)) paste0("    ", lines) else character()
  scalar_only <- function(parts) {
    if (any(vapply(parts, \(p) p$shape == "v", TRUE))) {
      stop(f, "() of several values has no macro translation yet")
    }
  }
  if (f == "(") {
    a <- sub(args[[1L]])
    return(out(paste0("(", a$val, ")"), a$shape, a$pre))
  }
  ops <- c("+", "-", "*", "/", "^", "%%", "%/%", "==", "!=", "<", ">", "<=", ">=", "&", "|")
  if (f %in% ops && length(args) == 2L) {
    # strategy == "name" compares the strategy's number.
    if (f %in% c("==", "!=") && is.character(args[[2L]]) && identical(args[[1L]], quote(strategy))) {
      k <- match(args[[2L]], cx$strategies)
      return(out(paste0("(-(gStrategy ", if (f == "==") "=" else "<>", " ", k, "))")))
    }
    a <- sub(args[[1L]])
    b <- sub(args[[2L]])
    pre <- c(a$pre, b$pre)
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
    a <- sub(args[[1L]])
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
    shape <- if (yes$shape == "v" || no$shape == "v") "v" else "s"
    pre <- c(test$pre,
             if (f == "ifelse") c(paste0(t, " = ", test$val), paste0("If IsNull(", t, ") Then"),
                                  ind(paste0(t, " = Null")),
                                  paste0("ElseIf PexIsTrue(", t, ") Then")) else
               paste0("If PexIsTrue(", test$val, ") Then"),
             ind(c(yes$pre, paste0(t, " = ", yes$val))), "Else",
             ind(c(no$pre, paste0(t, " = ", no$val))), "End If")
    return(out(t, shape, pre))
  }
  if (f %in% names(cx$dist)) return(.pex_vb_call(f, e, cx))
  if (f %in% c(names(.pex_vb_draw_specs), "draw_tte", "sample.int", "sample")) {
    return(.pex_vb_draw(f, e, cx))
  }
  # Calls whose arguments are translated in order.
  parts <- lapply(args, sub)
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
    sum = , prod = , max = , min = , mean = {
      if (!is.null(names(args)) && any(nzchar(names(args)))) {
        stop(f, "() with named arguments (such as na.rm) has no macro translation yet")
      }
      return(out(paste0("PexReduce(\"", f, "\", ", array_of(vals), ")"), "s", pre))
    },
    pmax = , pmin = return(out(paste0("PexParallel(\"", f, "\", ", array_of(vals), ")"),
                              if (any_v) "v" else "s", pre)),
    `:` = return(out(paste0("PexColon(", vals[1L], ", ", vals[2L], ")"), "v", pre)),
    `[` = {
      if (length(parts) != 2L) stop("x[i, j] has no macro translation")
      return(out(paste0("PexAt(", vals[1L], ", ", vals[2L], ")"), parts[[2L]]$shape, pre))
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
      if (f == "get_event") return(out(paste0("PexGetEvent(", cx$events[[ev]], ")")))
      m <- as.list(match.call(function(event_name, exclude_inf = FALSE) NULL, e))[-1L]
      x <- sub(m$exclude_inf %||% FALSE)
      return(out(paste0("PexHasEvent(", cx$events[[ev]], ", ", x$val, ")"), "s", x$pre))
    },
    next_event_time = return(out("PexNextEventTime()")))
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
  if (any(vapply(parts, \(p) p$shape == "v", TRUE))) {
    stop(f, "() of several values has no macro translation yet")
  }
  vals <- vapply(parts, `[[`, "", "val")
  pre <- unlist(lapply(parts, `[[`, "pre"), use.names = FALSE)
  if (f %in% c("pweibullPH", "qweibullPH")) {
    vals[3L] <- paste0("PexPow(", vals[3L], ", PexDiv(-1.0, ", vals[2L], "))")
  }
  out(paste0(spec[[2L]], "(", paste(vals, collapse = ", "), ")"), "s", pre)
}

# A temporary of the Sub being made.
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
  if (nm %in% names(cx$var)) {
    return(out(cx$var[[nm]], if (nm %in% names(cx$shape)) cx$shape[[nm]] else "s"))
  }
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
    if (!is.null(m$prob)) stop(f, "() with probabilities has no macro translation yet")
    x <- sub(m[[1L]])
    size <- if (is.null(m$size)) list(pre = character(), val = "Empty") else sub(m$size)
    repl <- sub(m$replace %||% FALSE)
    pre <- c(x$pre, size$pre, repl$pre)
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
  if (f == "draw_tte") {
    def <- function(n_chosen, dist, coef1 = NULL, coef2 = NULL, coef3 = NULL, beta_tx = NULL,
                    seed = NULL) NULL
    m <- as.list(match.call(def, e))[-1L]
    dist <- m$dist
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
    pre <- c(if (length(seed$pre)) seed$pre, c1$pre, c2$pre, bt$pre, n$pre,
             sprintf("%s = PexDraw(\"draw_tte %s\", \"%s\", %s, %s, %s, 0.0)", t, dist,
                     kinds[[dist]], n$val, pars[1L], pars[2L]))
    return(list(pre = pre, val = t, shape = if (identical(m$n_chosen, 1)) "s" else "v"))
  }
  spec <- .pex_vb_draw_specs[[f]]
  m <- defaults(spec[[1L]], as.list(match.call(spec[[1L]], e))[-1L])
  if (f == "rbeta" && !identical(m$ncp, 0)) stop("rbeta() with ncp has no macro translation yet")
  n <- sub(m$n)
  if (f == "rgamma") {
    shape <- sub(m$shape)
    if (is.null(as.list(match.call(spec[[1L]], e))$scale)) {
      rate <- sub(m$rate)
      p <- list(shape, list(pre = rate$pre, val = paste0("PexDiv(1.0, PexDiv(1.0, ", rate$val,
                                                         "))")))
    } else {
      sc <- sub(m$scale)
      p <- list(shape, list(pre = sc$pre, val = paste0("PexDiv(1.0, ", sc$val, ")")))
    }
  } else {
    p <- lapply(spec[[2L]], \(a) sub(m[[a]]))
  }
  vals <- c(vapply(p, `[[`, "", "val"), rep("0.0", 3L - length(p)))
  pre <- c(n$pre, unlist(lapply(p, `[[`, "pre"), use.names = FALSE),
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
  cx$dist <- .pex_vb_dist()
  cx$shape <- stats::setNames(rep("s", nrow(it)), it$name)
  cx$n_tmp <- 0L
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
    before <- cx$shape
    for (k in seq_len(nrow(it))) {
      exprs <- c(list(comp$item_expr[[k]]), comp$react_expr[sets[rx$target[sets] == it$name[k]]])
      shapes <- vapply(exprs, \(e) tr(e, where_item(k))$shape, "")
      cx$shape[[it$name[k]]] <- if (any(shapes == "v")) "v" else "s"
    }
    if (identical(before, cx$shape)) break
  }
  cx$n_tmp <- 0L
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
      r <- tr(comp$item_expr[[k]], where_item(k))
      c(comment(paste(it$name[k], "=", it$expression[k])), r$pre,
        paste0(cx$var[[it$name[k]]], " = ", r$val))
    }))
  }
  row_code <- function(k, at_start) {
    act <- rx$action[k]
    target <- rx$target[k]
    value <- function(head) {
      r <- tr(comp$react_expr[[k]], where_row(k))
      c(r$pre, paste0(head, r$val))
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
        value(paste0(cx$var[[target]], " = "))
      },
      schedule = value(paste0(if (at_start) "PexStartTime " else "PexSchedule ", event_of(),
                              ", ")),
      change_time = value(paste0("PexChangeTime ", event_of(), ", ")),
      remove = paste0("PexRemove ", event_of()),
      end = "gEnd = True",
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
  read_inputs <- c(
    unlist(lapply(par, function(nm) paste0(cx$var[[nm]], " = ",
                                           setting_cell(layout$par_cells[[nm]])))),
    unlist(lapply(calc, function(nm) paste0(cx$var[[nm]], " = ",
                                            setting_cell(layout$calc_cells[[nm]])))),
    "' The discount rates per year, as the engine takes them per unit of its clock.",
    paste0("gDrc = (1 + ", setting_cell(layout$rate_c), ") ^ (1 / 1) - 1"),
    paste0("gDrq = (1 + ", setting_cell(layout$rate_e), ") ^ (1 / 1) - 1"))
  n_out <- nrow(oc)
  info <- c(paste0("ReDim gOutKind(1 To ", n_out + 1L, ")"),
            paste0("ReDim gOutInstant(1 To ", n_out + 1L, ")"),
            paste0("ReDim gOutWeight(1 To ", n_out + 1L, ")"),
            if (n_out > 0L) paste0(
              "gOutKind(", seq_len(n_out), ") = ", c(cost = 1L, qaly = 2L, other = 3L)[oc$kind],
              ": gOutInstant(", seq_len(n_out), ") = ",
              ifelse(oc$accrual == "instant", "True", "False"), ": gOutWeight(", seq_len(n_out),
              ") = ", vapply(weights, .pex_vb_num, "")))
  n_it <- nrow(it)
  decl <- c(
    paste0("Private Const PEX_N_PATIENTS As Long = ", as.integer(model$settings$patients)),
    paste0("Private Const PEX_N_STRATEGIES As Long = ", length(strategies)),
    paste0("Private Const PEX_N_EVENTS As Long = ", length(events)),
    paste0("Private Const PEX_N_OUTCOMES As Long = ", n_out),
    paste0("Private Const PEX_N_KEPT As Long = ", length(kept)),
    paste0("Private Const PEX_N_DRAWS As Long = ", layout$n_draws),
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
      paste0("ReDim ", store, "(1 To ", max(1L, n_it), ")"),
      if (n_it > 0L) paste0(store, "(", seq_len(n_it), ") = ", cx$var[it$name])))
  }
  restore <- function(name, store) {
    procedure(paste0("Private Sub ", name, "()"),
              if (n_it > 0L) paste0(cx$var[it$name], " = ", store, "(", seq_len(n_it), ")"))
  }
  react <- function() {
    c("Select Case ev", unlist(lapply(seq_along(events), function(j) {
      rows <- which(rx$event == events[j])
      c(paste0("Case ", cx$events[[j]]), ind(unlist(lapply(rows, row_code, at_start = FALSE))))
    })), "End Select")
  }
  procs <- c(
    procedure("Private Sub PexModelInfo()", info),
    procedure("Private Sub PexReadInputs()", read_inputs),
    procedure("Private Sub PexRunItems()", items_of("run")),
    procedure("Private Sub PexPatientItems()", items_of("patient")),
    procedure("Private Sub PexStrategyItems()", items_of("patient_strategy")),
    procedure("Private Sub PexStart()",
              unlist(lapply(which(!nzchar(rx$event)), row_code, at_start = TRUE))),
    procedure("Private Sub PexReact(ByVal ev As Long)", react()),
    procedure("Private Sub PexResetInstant()",
              if (any(oc$accrual == "instant")) {
                paste0(cx$var[oc$variable[oc$accrual == "instant"]], " = 0.0")
              }),
    procedure("Private Sub PexOutcomes(ByVal j As Long)",
              if (n_out > 0L) paste0("gRowVal(", seq_len(n_out), ", j) = PexNumber(",
                                     cx$var[oc$variable], ", ", .pex_vb_str(oc$variable), ")")),
    save("PexSaveRun", "gSaveRun"), restore("PexRestoreRun", "gSaveRun"),
    save("PexSavePatient", "gSavePatient"), restore("PexRestorePatient", "gSavePatient"),
    c("Private Function PexKept(ByVal k As Long) As Variant",
      if (length(kept) > 0L) c("    Select Case k",
                               paste0("        Case ", seq_along(kept), ": PexKept = ",
                                      cx$var[kept]), "    End Select"),
      "End Function", ""),
    cases("PexStrategyName", .pex_vb_str(strategies)),
    cases("PexEventName", .pex_vb_str(events)),
    c("Private Function PexStrategyIndex(ByVal name As String) As Long",
      "    Select Case name",
      paste0("        Case ", .pex_vb_str(strategies), ": PexStrategyIndex = ",
             seq_along(strategies)),
      "        Case Else: PexStrategyIndex = -1", "    End Select", "End Function", ""))
  list(decl = decl, procs = procs)
}

# The live sheets of a simulation -------------------------------------------------------

# What the macro does not run yet: a message naming the first such feature
# of the simulation `model`, or NULL.
.pex_xl_sim_unsupported <- function(model) {
  s <- model$settings
  oc <- model$outcomes
  rx <- model$reactions
  checks <- c(
    resources = NROW(model$resources) > 0L, `arrival times` = !is.na(s$arrival %||% NA),
    `changes at set times` = NROW(model$timed_changes) > 0L,
    `linked patients` = !is.na(s$group_item %||% NA),
    `patient data` = NROW(model$patient_data) > 0L, tables = NROW(model$tables) > 0L,
    `outcomes counted backward` = identical(s$accumulate, "backward"),
    `a clock other than years` = !identical(s$time_unit %||% "years", "years"),
    `outcomes counted per cycle` = any(oc$accrual == "cycle"),
    `random streams` = any(grepl("random_stream", model$items$expression, fixed = TRUE)),
    `reactions other than set, schedule, change time, remove and end` =
      any(!rx$action %in% c("set", "schedule", "change_time", "remove", "end")))
  if (any(checks)) {
    return(paste0("the simulation has ", names(checks)[checks][1L], ", which the workbook's ",
                  "macro does not run yet"))
  }
  # Draws the macro does not make yet.
  made <- c(names(.pex_vb_draw_specs), "draw_tte", "sample.int", "sample")
  texts <- c(model$items$expression, rx$expression, rx$condition)
  used <- unique(unlist(lapply(texts[!is.na(texts) & nzchar(texts)], function(x) {
    tryCatch(all.names(str2lang(x)), error = function(e) character())
  })))
  other <- setdiff(intersect(used, c(.pex_des_random_funs, names(.pex_des_seeded))), made)
  if (length(other) > 0L) {
    return(paste0("the simulation draws with ", other[1L], "(), which the workbook's macro does ",
                  "not make yet"))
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
  sh$widths <- c(9, 16, 7, 18, 8, 14, 14, 12, 18, 18, 7)
  r <- .pex_xl_heading(sh, "Random numbers", c(
    paste("Every random number PExEasy's run drew, in order: the run's items first (no",
          "patient), then each patient's items (no strategy), then each strategy's draws."),
    paste("The macro uses the value drawn while a draw's parameters are those of this run;",
          "when an input changes them, it uses the standard value, the value's place in its",
          "distribution:"),
    paste("u a uniform (for counts the middle of the value's step), z a standard normal value,",
          "h a cumulative hazard, l a standard logistic value, g the distribution function.")))
  head_row <- r + 1L
  .pex_xl_put(sh, head_row, 1:11, style = st[["header"]], txt = c(
    "Patient", "Strategy", "Draw", "Function", "Values", "Parameter 1", "Parameter 2",
    "Parameter 3", "Value", "Standard value", "Kind"))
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
    paste("With the inputs as written it gives PExEasy's results; with others it gives the",
          "results R would give for draws by inversion (most draws) while the patients' events",
          "keep their order."),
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
    n_draws = n_draws, draw_sheet = sh$name, draw_row = draw_row, sim_sheet = sim$name,
    status_row = status_row, mean_row = mean_row, patient_row = patient_row)
  code <- .pex_vb_model(model, layout)
  c("Option Explicit", "", strsplit(.pex_vba_sim_head, "\n")[[1L]][-1L], "", code$decl,
    strsplit(.pex_vba_sim_engine, "\n")[[1L]][-1L], "", code$procs)
}
