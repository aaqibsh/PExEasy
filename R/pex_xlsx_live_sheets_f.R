# The sheets of a live Excel model (D384) ------------------------------------------------
#
# Each builder writes a sheet's cells: an Excel formula where the engine
# computes a value, with the engine's value as the cell's cached value, which
# R computes here with the engine's arithmetic. A Markov model has these
# sheets: Live parameters (each parameter's value used, from its input on the
# parameters sheet), Live calculations, Live tables, Live cycles (each cycle's
# time, the calculations that change with it and the discount factors), a
# sheet per strategy (its transitions, its values, the cohort's trace and each
# cycle's values) and Live results.

.pex_xl_live_name <- "Live"

# What the live workbook (D384) does not write yet: a message naming the
# first such feature of `model`, or NULL.
.pex_xl_unsupported <- function(model, prep) {
  type <- model$type
  if (!type %in% c("markov", "psm", "decision_tree", "des")) {
    return(paste0("a live workbook of a ", .pex_type_labels[[type]] %||% type,
                  " is not written yet; this version writes Markov, partitioned survival, ",
                  "decision tree and simulation models"))
  }
  if (any(model$parameters$confidential %in% TRUE)) {
    return(paste0("the model has confidential values (",
                  paste(.pex_q(model$parameters$name[model$parameters$confidential %in% TRUE]),
                        collapse = ", "),
                  "), which a live workbook would show; write it without live = TRUE"))
  }
  if (type == "decision_tree") return(NULL)
  if (type == "des") return(.pex_xl_sim_unsupported(model))
  rates <- if (is.null(prep$floor$groups)) prep$floor$rate else
    unlist(lapply(prep$floor$groups, `[[`, "rate"))
  if (!is.null(prep$floor) && !all(is.finite(rates))) {
    return(paste("the general population's table of the risk of death has a probability of 1,",
                 "whose yearly rate a spreadsheet cannot hold"))
  }
  NULL
}

# Live tables ------------------------------------------------------------------------------

# A workbook being built: its live sheets, its names, and the function that
# gives PExEasy's names their Excel names.
.pex_xl_book <- function(taken) {
  wb <- new.env(parent = emptyenv())
  wb$sheets <- list()
  wb$names <- data.frame(name = character(), ref = character())
  wb$taken <- tolower(taken)
  # The macro functions' names are kept from the model's names too.
  wb$namer <- .pex_xl_namer(c(.pex_xl_own_names, .pex_vba_functions))
  wb$about <- character()
  wb
}

# A new live sheet of the workbook, its name made unique and valid; `about`
# says what it holds, for the About sheet.
.pex_xl_new <- function(wb, name, about) {
  name <- substr(gsub("[\\[\\]:*?/\\\\]", " ", name, perl = TRUE), 1L, 31L)
  k <- 1L
  base <- name
  while (tolower(name) %in% wb$taken) {
    k <- k + 1L
    name <- paste0(substr(base, 1L, 31L - nchar(k) - 1L), " ", k)
  }
  wb$taken <- c(wb$taken, tolower(name))
  sh <- .pex_xl_sheet(name)
  wb$sheets[[name]] <- sh
  wb$about[[name]] <- about
  sh
}

.pex_xl_add_name <- function(wb, name, sheet, row, col, row2 = row, col2 = col) {
  ref <- .pex_xl_ref(row, col, sheet, absolute = TRUE)
  if (row2 != row || col2 != col) ref <- paste0(ref, ":", .pex_xl_ref(row2, col2, absolute = TRUE))
  wb$names[nrow(wb$names) + 1L, ] <- list(name, ref)
}

# A sheet's title and the lines of its note, in rows 1 and 2 onwards.
.pex_xl_heading <- function(sh, title, note) {
  .pex_xl_put(sh, 1L, 1L, txt = title, style = .pex_xl_style[["title"]])
  .pex_xl_put(sh, 1L + seq_along(note), 1L, txt = note, style = .pex_xl_style[["note"]])
  invisible(2L + length(note))
}

# The column of `name` in the data frame `df` written below a header row.
.pex_xl_col_of <- function(df, name) match(name, names(df))

# The live sheets of `model` (the model of the analyses), after the sheets of
# values whose names are `taken`: a list of `sheets` and the workbook's
# `names`. The inputs are linked to the sheets `parameters`, `states` and
# `tables` and to Settings, which the workbook of values holds as
# .pex_xlsx_sheets() writes them.
.pex_xlsx_live <- function(model, taken, settings, dsa = NULL, psa = NULL, dcea = NULL,
                           mdp = NULL, evsi = NULL, twoway = NULL, threshold = NULL,
                           scenarios = NULL, subgroups = NULL) {
  # The runs of scenarios and subgroups (stage 9d) shape the sheets: the
  # cycles of the longest time horizon, and the calculations and states that
  # change with the time in any run.
  prep <- .pex_xl_prepare(model, .pex_xl_scen_plan(model, scenarios, subgroups))
  why <- .pex_xl_unsupported(model, prep)
  if (!is.null(why)) stop("pex_write_xlsx(live = TRUE): ", why, ".", call. = FALSE)
  wb <- .pex_xl_book(taken)
  base <- .pex_xl_parameters(model, prep, wb, settings)
  # A simulation runs by a macro that replays PExEasy's random numbers (stage
  # 6), from its parameters and calculations (which read the tables).
  if (model$type == "des") {
    .pex_xl_tables(model, prep, wb, base)
    .pex_xl_calculations(model, prep, wb, base)
    code <- .pex_xl_sim(model, prep, wb, base)
    # A PSA's samples each have their own random numbers: Live PSA holds
    # PExEasy's results of each sample, with formulas over them.
    runs <- .pex_xl_runs(model, prep, wb, base, dsa = dsa, psa = psa, fixed = TRUE, evsi = evsi,
                         twoway = twoway, threshold = threshold, scenarios = scenarios,
                         subgroups = subgroups)
    # Where the macro's PSA (PEX_RunPSA, stage 8c) and DSA (PEX_RunDSA, stage
    # 9a) find their samples and runs and put their results.
    ps <- runs$psa
    ds <- runs$dsa
    code <- c(code, "Private Sub PexPsaInfo()", if (is.null(ps)) "    gPsaN = 0" else paste0(
      "    ", c("gPsaN", "gPsaSheet", "gPsaRow", "gPsaCol", "gPsaRunSheet", "gPsaRunCell",
                "gPsaUseCell"), " = ",
      c(ps$n, .pex_vb_str(ps$sheet), ps$row, ps$col, .pex_vb_str(ps$run_sheet),
        .pex_vb_str("B5"), .pex_vb_str("B6"))), "End Sub", "",
      "Private Sub PexDsaInfo()", if (is.null(ds)) "    gDsaN = 0" else paste0(
        "    ", c("gDsaN", "gDsaSheet", "gDsaRow", "gDsaCol", "gDsaRunCell"), " = ",
        c(ds$n, .pex_vb_str(ds$sheet), ds$zrow, ds$col, .pex_vb_str("B5"))), "End Sub", "",
      .pex_vb_twoway_info(runs$twoway), .pex_vb_scen_info(runs$scenarios),
      if (!is.null(runs$threshold)) .pex_vba_threshold(runs$threshold, sim = TRUE))
    return(list(sheets = wb$sheets, names = wb$names, about = wb$about,
                vba = list(PExEasySim = code)))
  }
  base$age0 <- .pex_xl_age0(prep, base)
  base$shares <- .pex_xl_shares(prep, base)
  .pex_xl_tables(model, prep, wb, base)
  .pex_xl_age(model, prep, wb, base)
  if (model$type == "decision_tree") .pex_xl_tree(model, prep, wb, base) else
    .pex_xl_markov(model, prep, wb, base)
  .pex_xl_budget(model, prep, wb, base)
  .pex_xl_severity(model, prep, wb, base, settings)
  .pex_xl_dcea(model, prep, wb, base, dcea)
  if (model$type == "markov" && inherits(mdp, "pex_mdp")) .pex_xl_mdp(model, prep, wb, base, mdp)
  # A policy learned by simulation (stage 10b) or by what is seen (stage 10c) is
  # worked out again by a macro.
  policy <- if (model$type == "markov" && inherits(mdp, "pex_rl")) {
    .pex_xl_rl(model, prep, wb, base, mdp)
  } else if (model$type == "markov" && inherits(mdp, "pex_pomdp")) {
    .pex_xl_pomdp(model, prep, wb, base, mdp)
  }
  runs <- .pex_xl_runs(model, prep, wb, base, dsa, psa, evsi = evsi, twoway = twoway,
                       threshold = threshold, scenarios = scenarios, subgroups = subgroups)
  # The threshold's search is a macro (stage 9c): a module of its own.
  list(sheets = wb$sheets, names = wb$names, about = wb$about,
       vba = c(if (!is.null(runs$threshold)) {
         list(PExEasyThreshold = .pex_vba_threshold(runs$threshold, sim = FALSE))
       }, if (!is.null(policy)) list(PExEasyPolicy = policy)))
}

# Live parameters, and the settings the live sheets use ----------------------------------

# The sheet of the parameters' values used, with the settings the live sheets
# use under them; gives the environment of the base case's values (as the
# engine's for a strategy, before its calculations), the Excel name of each
# parameter, and the translation contexts' first part.
.pex_xl_parameters <- function(model, prep, wb, settings) {
  sh <- .pex_xl_new(wb, "Live parameters", paste(
    "Live: each parameter's value used, from its input on the parameters sheet, and the",
    "settings that the live sheets use."))
  sh$widths <- c(26, 22, 14, 14, 12, 16, 12, 50)
  r0 <- .pex_xl_heading(sh, "Live parameters", c(
    paste("The value of each parameter that the live sheets use: its input on the",
          "parameters sheet, in years where its unit is days, weeks or months."),
    paste("Change an input on the parameters sheet and every live sheet follows;",
          "pex_read_xlsx() reads the inputs back into PExEasy."),
    paste("The value in a run is the input, or its value in the run of the DSA or the",
          "sample of the PSA that dsa_run or psa_run picks (Live DSA, Live PSA).")))
  p <- model$parameters
  head_row <- r0 + 1L
  .pex_xl_put(sh, head_row, 1:8, txt = c("Parameter", "Name in formulas", "Input",
                                        "Value in the run", "Factor to years", "Value used",
                                        "Unit", "Description"),
              style = .pex_xl_style[["header"]])
  rows <- head_row + seq_len(nrow(p))
  value_col <- .pex_xl_col_of(p, "value")
  scale <- rep(1, nrow(p))
  scale[match(names(prep$par_scale), p$name)] <- unname(prep$par_scale)
  xl <- vapply(p$name, wb$namer, "")
  .pex_xl_put(sh, rows, 1L, txt = p$name)
  .pex_xl_put(sh, rows, 2L, txt = xl)
  .pex_xl_put(sh, rows, 3L, num = p$value,
              formula = paste0(.pex_xl_ref(seq_len(nrow(p)) + 1L, value_col, "parameters",
                                           absolute = TRUE)))
  .pex_xl_put(sh, rows, 4L, num = p$value, formula = paste0("C", rows))
  .pex_xl_put(sh, rows, 5L, num = scale)
  used <- ifelse(scale == 1, p$value, p$value * scale)
  .pex_xl_put(sh, rows, 6L, num = used, formula = paste0("D", rows, "*E", rows),
              style = .pex_xl_style[["result"]])
  .pex_xl_put(sh, rows, 7L, txt = p$unit %||% "")
  .pex_xl_put(sh, rows, 8L, txt = p$description %||% "")
  for (k in seq_along(rows)) .pex_xl_add_name(wb, xl[[k]], sh$name, rows[k], 6L)
  names(xl) <- p$name
  # The settings: the cycle length and the structure are fixed when the
  # workbook is written; the discount rates and the threshold follow
  # Settings, or the parameters that hold the rates (item 109).
  s <- model$settings
  set_row <- function(name) {
    k <- which(settings$group == "model" & settings$setting == name)
    if (length(k) == 1L) k + 1L else NA_integer_
  }
  r <- max(rows, head_row) + 2L
  .pex_xl_put(sh, r, 1L, txt = "Settings that the live sheets use", style = .pex_xl_style[["bold"]])
  # A simulation's settings are its discount rates and threshold (stage 6).
  des <- model$type == "des"
  if (!model$type %in% c("decision_tree", "des")) {
    .pex_xl_put(sh, r + 1L, 1L, txt = paste(
      "The cycle length, the number of cycles and the within-cycle correction are fixed when",
      "the workbook is written; change them in PExEasy and write the workbook again."),
      style = .pex_xl_style[["note"]])
  }
  r <- r + 2L
  put_setting <- function(label, name, value, formula = NA_character_, note = "") {
    .pex_xl_put(sh, r, 1L, txt = label)
    .pex_xl_put(sh, r, 2L, txt = name %||% "")
    .pex_xl_put(sh, r, 6L, num = value, formula = formula, style = .pex_xl_style[["result"]])
    .pex_xl_put(sh, r, 8L, txt = note)
    if (!is.null(name)) .pex_xl_add_name(wb, name, sh$name, r, 6L)
    r <<- r + 1L
  }
  link <- function(setting) {
    k <- set_row(setting)
    if (is.na(k)) NA_character_ else .pex_xl_ref(k, 3L, "Settings", absolute = TRUE)
  }
  tree <- model$type == "decision_tree"
  rate_c <- rate_e <- NA_real_
  if (!tree) {
    if (!des) {
      put_setting("Cycle length (years)", "cycle_length", prep$h)
      # The runs of scenarios and subgroups that change the time horizon
      # (stage 9d) count the cycles of theirs.
      n_base <- prep$N_base %||% prep$N
      put_setting("Number of cycles", if (length(prep$scen$horizon)) "pex_n_cycles", n_base,
                  if (length(prep$scen$horizon)) {
                    .pex_xl_scen_if(prep$scen$horizon, n_base, \(a) a$ref)
                  } else NA_character_,
                  if (length(prep$scen$horizon)) "in the run of scen_run and sub_run" else "")
    }
    # A discount rate that the runs of scenarios change (stage 9d) takes
    # their value; a parameter that holds one takes it itself.
    rate_formula <- function(k, setting, value) {
      if (k %in% prep$disc_pars) {
        return(.pex_xl_ref(rows[match(k, p$name)], 4L, absolute = TRUE))
      }
      f <- link(setting)
      alts <- Filter(\(a) !is.null(a$ref), prep$scen$disc[[setting]])
      if (!length(alts)) return(f)
      .pex_xl_scen_if(alts, if (is.na(f)) .pex_xl_num(value) else f, \(a) a$ref)
    }
    rate_c <- if ("discount_costs" %in% prep$disc_pars) {
      p$value[p$name == "discount_costs"]
    } else prep$r_c
    rate_e <- if ("discount_effects" %in% prep$disc_pars) {
      p$value[p$name == "discount_effects"]
    } else prep$r_e
    put_setting("Discount rate of costs (per year)", "pex_disc_costs", rate_c,
                rate_formula("discount_costs", "discount_costs", rate_c),
                if ("discount_costs" %in% prep$disc_pars) "the parameter discount_costs" else
                  "Settings: discount_costs")
    put_setting("Discount rate of effects (per year)", "pex_disc_effects", rate_e,
                rate_formula("discount_effects", "discount_effects", rate_e),
                if ("discount_effects" %in% prep$disc_pars) "the parameter discount_effects" else
                  "Settings: discount_effects")
    # A simulation's rates that change after some years (D413), which its
    # macro reads; in a run of scenarios that sets a rate, that rate holds
    # for the whole time horizon (D261).
    steps <- if (des) prep$disc_steps$years
    for (k in seq_along(steps$costs$breaks)) {
      yr <- .pex_num_label(steps$costs$breaks[k], 6)
      put_setting(paste0("Discount rates change after (years), change ", k),
                  paste0("pex_disc_after_", k), steps$costs$breaks[k], NA_character_,
                  "Settings: discount_after")
      for (what in c("costs", "effects")) {
        setting <- paste0("discount_", what)
        alts <- Filter(\(a) !is.null(a$ref), prep$scen$disc[[setting]])
        v <- steps[[what]]$rates[k + 1L]
        put_setting(paste0("Discount rate of ", what, " after ", yr, " years (per year)"),
                    paste0("pex_disc_", what, "_after_", k), v,
                    if (length(alts)) {
                      .pex_xl_scen_if(alts, .pex_xl_num(v), \(a) paste0("pex_disc_", what))
                    } else NA_character_,
                    paste0("Settings: ", setting, "_after"))
      }
    }
    put_setting("Threshold (per QALY)", "pex_threshold", s$wtp, link("wtp"), "Settings: wtp")
    if (!des) {
      put_setting("Within-cycle correction", NULL, NA_real_)
      .pex_xl_put(sh, r - 1L, 6L, txt = prep$correction)
    }
  } else {
    put_setting("Threshold (per QALY)", "pex_threshold", s$wtp, link("wtp"), "Settings: wtp")
  }
  # The base case's values, as the engine sees them for a strategy.
  env <- new.env(parent = prep$sandbox)
  for (k in seq_len(nrow(p))) assign(p$name[k], used[k], envir = env)
  if (!tree && !des) {
    assign("cycle_length", prep$h, envir = env)
    assign("cycle_in_state", 1, envir = env)
    assign("time_in_state", 0, envir = env)
  }
  for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
  base <- new.env(parent = emptyenv())
  base$env <- env
  base$xl <- xl
  base$sheet <- sh$name
  base$rows <- stats::setNames(rows, p$name)
  base$tables <- list()
  base$pex_rate_c <- rate_c
  base$pex_rate_e <- rate_e
  base$par_sheet <- sh
  base$par_row <- r
  base
}

# The general population's risk of death and utilities with a second key on
# Live cycles (D393): each key's cumulative hazard at each cycle's end, the
# mix's cumulative hazard from the start (minus the log of the shares still
# alive, added up) and the cycle's probability of death; with utilities by
# key, each key's integrals of the utilities and of survival at each cycle's
# end, and each cycle's factor on the QALYs: the keys' mean utilities in the
# cycle weighted by their shares of the time alive in it (the shares at the
# start when none is left), over pex_u0.
.pex_xl_cycles_keyed <- function(sh, prep, base, cols, L, rows, all_rows, age, age_col, hs,
                                 h_ref, N) {
  fl <- prep$floor
  tr <- base$tables[[fl$table]]
  keys <- format(fl$keys)
  G <- length(keys)
  a <- paste0(age_col, all_rows)
  row0 <- all_rows[1L]
  w <- base$shares
  H <- vector("list", G)
  Hc <- character(G)
  for (j in seq_len(G)) {
    g <- fl$groups[[j]]
    rng <- tr$groups[[j]]
    k <- findInterval(age, g$x)
    H[[j]] <- g$cum[k] + ifelse(age - g$x[k] > 0, g$rate[k] * (age - g$x[k]), 0)
    lab <- paste0("Cumulative hazard of death (key ", keys[j], ")")
    m <- paste0("MATCH(", a, ",", rng$keys, ",1)")
    .pex_xl_put(sh, all_rows, cols[[lab]], num = H[[j]], style = .pex_xl_style[["prob"]],
                formula = paste0("INDEX(", rng$cumhaz, ",", m, ")+IF(", a, "-INDEX(", rng$keys,
                                 ",", m, ")>0,INDEX(", rng$rates, ",", m, ")*(", a, "-INDEX(",
                                 rng$keys, ",", m, ")),0)"))
    Hc[j] <- L(lab)
  }
  alive <- 0
  for (j in seq_len(G)) alive <- alive + w[j] * exp(-(H[[j]] - H[[j]][1L]))
  mix <- -log(alive)
  hz <- L("Cumulative hazard of death (general population)")
  .pex_xl_put(sh, all_rows, cols[["Cumulative hazard of death (general population)"]], num = mix,
              style = .pex_xl_style[["prob"]],
              formula = paste0("-LN(", vapply(all_rows, \(r) {
                paste0("pex_share_", seq_len(G), "*EXP(-(", Hc, r, "-", Hc, row0, "))",
                       collapse = "+")
              }, ""), ")"))
  g <- -expm1(mix[-(N + 1L)] - mix[-1L])
  .pex_xl_put(sh, rows, cols[["Probability of death (general population)"]], num = g,
              style = .pex_xl_style[["prob"]],
              formula = paste0("1-EXP(", hz, rows - 1L, "-", hz, rows, ")"))
  base$g <- g
  base$g_col <- L("Probability of death (general population)")
  if (is.null(prep$norms$groups)) return(invisible(NULL))
  nr <- prep$norms
  ntr <- base$tables[[nr$table]]
  U <- I <- vector("list", G)
  Uc <- Ic <- character(G)
  for (j in seq_len(G)) {
    gu <- nr$groups[[j]]
    rngu <- ntr$groups[[j]]
    k <- findInterval(age, gu$x)
    U[[j]] <- gu$cum[k] + gu$y[k] * (age - gu$x[k])
    lab <- paste0("Integral of the population's utility (key ", keys[j], ")")
    m <- paste0("MATCH(", a, ",", rngu$keys, ",1)")
    .pex_xl_put(sh, all_rows, cols[[lab]], num = U[[j]], style = .pex_xl_style[["value"]],
                formula = paste0("INDEX(", rngu$integral, ",", m, ")+INDEX(", rngu$values, ",", m,
                                 ")*(", a, "-INDEX(", rngu$keys, ",", m, "))"))
    Uc[j] <- L(lab)
    gf <- fl$groups[[j]]
    rngf <- tr$groups[[j]]
    k <- findInterval(age, gf$x)
    d <- age - gf$x[k]
    I[[j]] <- .pex_xl_survival_integral(gf)[k] +
      exp(-gf$cum[k]) * ifelse(gf$rate[k] > 0, -expm1(-gf$rate[k] * d) / gf$rate[k], d)
    lab <- paste0("Integral of survival (key ", keys[j], ")")
    m <- paste0("MATCH(", a, ",", rngf$keys, ",1)")
    rate <- paste0("INDEX(", rngf$rates, ",", m, ")")
    dd <- paste0("(", a, "-INDEX(", rngf$keys, ",", m, "))")
    .pex_xl_put(sh, all_rows, cols[[lab]], num = I[[j]], style = .pex_xl_style[["value"]],
                formula = paste0("INDEX(", rngf$survint, ",", m, ")+EXP(-INDEX(", rngf$cumhaz,
                                 ",", m, "))*IF(", rate, ">0,(1-EXP(-", rate, "*", dd, "))/",
                                 rate, ",", dd, ")"))
    Ic[j] <- L(lab)
  }
  total <- mixed <- start <- 0
  for (j in seq_len(G)) {
    wt <- w[j] * exp(H[[j]][1L]) * diff(I[[j]])
    total <- total + wt
    mixed <- mixed + wt * diff(U[[j]])
    start <- start + w[j] * diff(U[[j]])
  }
  u_fac <- ifelse(total > 0, mixed / total, start) / (hs * base$u0)
  f <- vapply(seq_along(rows), function(t) {
    r1 <- rows[t]
    r0 <- r1 - 1L
    wts <- paste0("pex_share_", seq_len(G), "*EXP(", Hc, row0, ")*(", Ic, r1, "-", Ic, r0, ")")
    tot <- paste(wts, collapse = "+")
    mix_u <- paste0(wts, "*(", Uc, r1, "-", Uc, r0, ")", collapse = "+")
    st <- paste0("pex_share_", seq_len(G), "*(", Uc, r1, "-", Uc, r0, ")", collapse = "+")
    paste0("IF(", tot, ">0,(", mix_u, ")/(", tot, "),", st, ")/(", h_ref[t], "*pex_u0)")
  }, "")
  .pex_xl_put(sh, rows, cols[["Utility factor"]], num = u_fac, style = .pex_xl_style[["value"]],
              formula = f)
  base$u_fac <- u_fac
  base$ufac_col <- L("Utility factor")
  invisible(NULL)
}

# The cohort's age at the start (D225, D226), when the general population's
# risk of death or utilities need it: the base case's value, at or above the
# first age of their tables, as the engine requires.
.pex_xl_age0 <- function(prep, base) {
  if (is.null(prep$floor) && is.null(prep$norms)) return(NULL)
  age0 <- .pex_eval(prep$age, base$env, 1L, .pex_age_where)
  for (tb in list(prep$floor, prep$norms)) {
    if (is.null(tb)) next
    first <- if (is.null(tb$groups)) tb$x[1L] else max(vapply(tb$groups, \(g) g$x[1L], 0))
    if (!(is.finite(age0) && age0 >= first)) {
      stop("pex_write_xlsx(live = TRUE): ", .pex_age_where, " is ", format(age0, digits = 6),
           ", below the first age of the table ", .pex_q(tb$table), " (", format(first),
           ").", call. = FALSE)
    }
  }
  age0
}

# The cohort's shares at the start in the keys of the general population's
# tables (D393), in the order of the keys, under the base case's values; NULL
# without a table with a second key.
.pex_xl_shares <- function(prep, base) {
  keys <- prep$floor$keys
  if (is.null(keys)) return(NULL)
  vapply(keys, \(key) {
    k <- match(key, prep$shares$keys)
    .pex_eval(prep$shares$expr[[k]], base$env, 1L, paste0(.pex_shares_where, ", key ", key))
  }, 0)
}

# The age at the start under the settings of Live parameters, as the name
# pex_age0: the formula of the setting start_age.
.pex_xl_age <- function(model, prep, wb, base) {
  if (is.null(base$age0)) return(invisible(NULL))
  sh <- base$par_sheet
  r <- base$par_row
  .pex_xl_put(sh, r, 1L, txt = "Age at the start (years)")
  .pex_xl_put(sh, r, 2L, txt = "pex_age0")
  .pex_xl_put(sh, r, 6L, num = base$age0, style = .pex_xl_style[["result"]],
              formula = .pex_xl_translate(prep$age, .pex_xl_ctx(base), .pex_age_where))
  .pex_xl_put(sh, r, 8L, txt = paste("Settings: start_age =", model$settings$start_age))
  .pex_xl_add_name(wb, "pex_age0", sh$name, r, 6L)
  # The cohort's share in each key of the general population's tables at the
  # start (D393), as the names pex_share_1, pex_share_2, ...
  keys <- prep$floor$keys
  for (j in seq_along(keys)) {
    r <- r + 1L
    k <- match(keys[j], prep$shares$keys)
    .pex_xl_put(sh, r, 1L, txt = paste("Share at the start of the key", format(keys[j])))
    .pex_xl_put(sh, r, 2L, txt = paste0("pex_share_", j))
    .pex_xl_put(sh, r, 6L, num = base$shares[j], style = .pex_xl_style[["result"]],
                formula = .pex_xl_translate(prep$shares$expr[[k]], .pex_xl_ctx(base),
                                            .pex_shares_where))
    .pex_xl_put(sh, r, 8L, txt = paste("Settings: population_shares =",
                                       model$settings$population_shares))
    .pex_xl_add_name(wb, paste0("pex_share_", j), sh$name, r, 6L)
  }
  base$par_row <- r + 1L
  invisible(NULL)
}

# Live tables ------------------------------------------------------------------------------

# Each table's keys and values, linked to the tables sheet, as named ranges;
# a table with a second key has ranges for each of its values, in increasing
# order, and a range of those values. The general population's table of the
# risk of death (D225) has its yearly rates and its cumulative hazard at each
# key; its table of utilities (D226) the integral of the utilities from its
# first key, and the utility at the age at the start (`pex_u0`).
.pex_xl_tables <- function(model, prep, wb, base) {
  tb <- model$tables
  if (length(prep$tables) == 0L) return(invisible(NULL))
  sh <- .pex_xl_new(wb, "Live tables",
                    "Live: each table's keys and values, linked to the tables sheet.")
  sh$widths <- c(22, 14, 14, 16, 18)
  r <- .pex_xl_heading(sh, "Live tables", c(
    "Each table's keys and values, linked to the tables sheet.",
    paste("lookup() takes the value of the largest key not above the value looked up;",
          "lookup_linear() draws straight lines between the keys.")))
  x_col <- .pex_xl_col_of(tb, "x")
  y_col <- .pex_xl_col_of(tb, "y")
  by_col <- .pex_xl_col_of(tb, "by")
  bold <- .pex_xl_style[["bold"]]
  out <- list()
  for (nm in names(prep$tables)) {
    t <- prep$tables[[nm]]
    rows_in <- which(tb$name == nm)
    xl <- wb$namer(nm)
    r <- r + 1L
    .pex_xl_put(sh, r, 1L, txt = paste("Table", nm), style = bold)
    r <- r + 1L
    groups <- if (is.null(t$parts)) list(list(t = t, by = NA_real_)) else
      lapply(seq_along(t$parts), function(g) list(t = t$parts[[g]], by = t$by[g]))
    .pex_xl_put(sh, r, 1:3, txt = c(if (is.null(t$parts)) "" else "Second key", "Key", "Value"),
                style = bold)
    ranges <- list()
    by_cells <- integer()
    for (g in seq_along(groups)) {
      part <- groups[[g]]
      src <- rows_in
      if (!is.na(part$by)) src <- rows_in[suppressWarnings(as.numeric(tb$by[rows_in])) == part$by]
      rr <- r + seq_along(src)
      if (!is.na(part$by)) {
        .pex_xl_put(sh, rr[1L], 1L, num = part$by,
                    formula = .pex_xl_ref(src[1L] + 1L, by_col, "tables", absolute = TRUE))
        by_cells <- c(by_cells, rr[1L])
      }
      .pex_xl_put(sh, rr, 2L, num = part$t$x,
                  formula = .pex_xl_ref(src + 1L, x_col, "tables", absolute = TRUE))
      .pex_xl_put(sh, rr, 3L, num = part$t$y,
                  formula = .pex_xl_ref(src + 1L, y_col, "tables", absolute = TRUE))
      suffix <- if (is.na(part$by)) "" else paste0("_", g)
      keys <- wb$namer(paste0(xl, suffix, "_keys"))
      values <- wb$namer(paste0(xl, suffix, "_values"))
      .pex_xl_add_name(wb, keys, sh$name, rr[1L], 2L, rr[length(rr)], 2L)
      .pex_xl_add_name(wb, values, sh$name, rr[1L], 3L, rr[length(rr)], 3L)
      ranges[[g]] <- list(keys = keys, values = values, n = length(rr), rows = rr)
      r <- max(rr)
    }
    if (is.null(t$parts)) {
      out[[nm]] <- ranges[[1L]]
    } else {
      # The second key's values, one per group, in a column of their own for
      # MATCH(): the groups' first rows are not next to each other.
      first <- by_cells[1L]
      cells <- first + seq_along(t$by) - 1L
      .pex_xl_put(sh, first - 1L, 4L, txt = "Second keys", style = bold)
      .pex_xl_put(sh, cells, 4L, num = t$by, formula = paste0("A", by_cells))
      by_name <- wb$namer(paste0(xl, "_second_keys"))
      .pex_xl_add_name(wb, by_name, sh$name, first, 4L, cells[length(cells)], 4L)
      out[[nm]] <- list(by = by_name, groups = ranges)
    }
    g1 <- ranges[[1L]]
    rr <- g1$rows
    # A table with a second key for the general population (D393): each
    # key's rates, cumulative hazards and integrals of survival, and its
    # utilities' integrals, from column 5 (column 4 holds the keys).
    if (!is.null(t$parts)) {
      r <- .pex_xl_tables_keyed(sh, wb, prep, base, nm, xl, ranges, r, out)
      next
    }
    # The general population's risk of death (D225): each key's yearly rate,
    # a constant hazard until the next key, and the cumulative hazard there.
    if (!is.null(prep$floor) && identical(nm, prep$floor$table)) {
      fl <- prep$floor
      head_row <- rr[1L] - 1L
      .pex_xl_put(sh, head_row, 4:5, txt = c("Yearly rate", "Cumulative hazard at the key"),
                  style = .pex_xl_style[["header"]])
      .pex_xl_put(sh, rr, 4L, num = fl$rate, formula = paste0("-LN(1-C", rr, ")"),
                  style = .pex_xl_style[["prob"]])
      .pex_xl_put(sh, rr, 5L, num = fl$cum, style = .pex_xl_style[["prob"]],
                  formula = c(NA_character_, paste0("E", rr[-length(rr)], "+D", rr[-length(rr)],
                                                    "*(B", rr[-1L], "-B", rr[-length(rr)], ")")))
      out[[nm]]$rates <- wb$namer(paste0(xl, "_rates"))
      out[[nm]]$cumhaz <- wb$namer(paste0(xl, "_cumhaz"))
      .pex_xl_add_name(wb, out[[nm]]$rates, sh$name, rr[1L], 4L, rr[length(rr)], 4L)
      .pex_xl_add_name(wb, out[[nm]]$cumhaz, sh$name, rr[1L], 5L, rr[length(rr)], 5L)
    }
    # The general population's utilities (D226): their integral from the
    # first key, and the utility at the age at the start.
    if (!is.null(prep$norms) && identical(nm, prep$norms$table)) {
      nr <- prep$norms
      col <- if (!is.null(prep$floor) && identical(nm, prep$floor$table)) 6L else 4L
      L <- .pex_xlsx_columns(col)
      .pex_xl_put(sh, rr[1L] - 1L, col, txt = "Integral from the first key",
                  style = .pex_xl_style[["header"]])
      .pex_xl_put(sh, rr, col, num = nr$cum, style = .pex_xl_style[["value"]],
                  formula = c(NA_character_, paste0(L, rr[-length(rr)], "+C", rr[-length(rr)],
                                                    "*(B", rr[-1L], "-B", rr[-length(rr)], ")")))
      out[[nm]]$integral <- wb$namer(paste0(xl, "_integral"))
      .pex_xl_add_name(wb, out[[nm]]$integral, sh$name, rr[1L], col, rr[length(rr)], col)
      r <- r + 1L
      .pex_xl_put(sh, r, 1L, txt = "Utility at the age at the start")
      u0 <- nr$y[findInterval(base$age0, nr$x)]
      .pex_xl_put(sh, r, 3L, num = u0, style = .pex_xl_style[["result_value"]],
                  formula = paste0("INDEX(", g1$values, ",MATCH(pex_age0,", g1$keys, ",1))"))
      .pex_xl_add_name(wb, "pex_u0", sh$name, r, 3L)
      base$u0 <- u0
    }
  }
  for (nm in names(base$tables_keyed)) out[[nm]] <- base$tables_keyed[[nm]]
  base$tables <- out
  base$tables_sheet <- sh$name
  invisible(NULL)
}

# The general population's tables with a second key on Live tables (D393),
# for the table `nm` (its Excel name `xl`) with its groups' `ranges` and the
# entry `out` (an environment-like list updated by reference through
# `base`): for the risk of death, each key's yearly rates, cumulative hazards
# at its ages and, where the utilities have a second key, the integral of
# survival from its first age; for the utilities, each key's integral from
# its first age, and the value at the age at the start weighted by the shares
# (pex_u0). Returns the last row written.
.pex_xl_tables_keyed <- function(sh, wb, prep, base, nm, xl, ranges, r, out) {
  entry <- out[[nm]]
  put_col <- function(rows, col, num, formula, style = "prob") {
    .pex_xl_put(sh, rows, col, num = num, formula = formula, style = .pex_xl_style[[style]])
  }
  name_of <- function(j, what, col, rows) {
    nm_j <- wb$namer(paste0(xl, "_", j, "_", what))
    .pex_xl_add_name(wb, nm_j, sh$name, rows[1L], col, rows[length(rows)], col)
    nm_j
  }
  head_row <- ranges[[1L]]$rows[1L] - 1L
  floored <- !is.null(prep$floor) && identical(nm, prep$floor$table)
  if (floored) {
    survival <- !is.null(prep$norms$groups)
    .pex_xl_put(sh, head_row, 5:(6L + survival),
                txt = c("Yearly rate", "Cumulative hazard at the key",
                        if (survival) "Integral of survival at the key"),
                style = .pex_xl_style[["header"]])
    for (j in seq_along(prep$floor$groups)) {
      g <- prep$floor$groups[[j]]
      rr <- ranges[[j]]$rows
      prev <- rr[-length(rr)]
      put_col(rr, 5L, g$rate, paste0("-LN(1-C", rr, ")"))
      put_col(rr, 6L, g$cum, c(NA_character_, paste0("F", prev, "+E", prev, "*(B", rr[-1L],
                                                     "-B", prev, ")")))
      entry$groups[[j]]$rates <- name_of(j, "rates", 5L, rr)
      entry$groups[[j]]$cumhaz <- name_of(j, "cumhaz", 6L, rr)
      if (survival) {
        put_col(rr, 7L, .pex_xl_survival_integral(g),
                c(NA_character_, paste0("G", prev, "+EXP(-F", prev, ")*IF(E", prev,
                                        ">0,(1-EXP(-E", prev, "*(B", rr[-1L], "-B", prev,
                                        ")))/E", prev, ",B", rr[-1L], "-B", prev, ")")))
        entry$groups[[j]]$survint <- name_of(j, "survint", 7L, rr)
      }
    }
  }
  if (!is.null(prep$norms) && identical(nm, prep$norms$table)) {
    col <- if (floored) 8L else 5L
    L <- .pex_xlsx_columns(col)
    .pex_xl_put(sh, head_row, col, txt = "Integral from the first key",
                style = .pex_xl_style[["header"]])
    u0 <- 0
    terms <- character()
    for (j in seq_along(prep$norms$groups)) {
      g <- prep$norms$groups[[j]]
      rr <- ranges[[j]]$rows
      prev <- rr[-length(rr)]
      put_col(rr, col, g$cum, c(NA_character_, paste0(L, prev, "+C", prev, "*(B", rr[-1L],
                                                      "-B", prev, ")")), "value")
      entry$groups[[j]]$integral <- name_of(j, "integral", col, rr)
      u0 <- u0 + base$shares[j] * g$y[findInterval(base$age0, g$x)]
      terms <- c(terms, paste0("pex_share_", j, "*INDEX(", ranges[[j]]$values,
                               ",MATCH(pex_age0,", ranges[[j]]$keys, ",1))"))
    }
    r <- r + 1L
    .pex_xl_put(sh, r, 1L, txt = "Utility at the age at the start")
    .pex_xl_put(sh, r, 3L, num = u0, style = .pex_xl_style[["result_value"]],
                formula = paste(terms, collapse = "+"))
    .pex_xl_add_name(wb, "pex_u0", sh$name, r, 3L)
    base$u0 <- u0
  }
  base$tables_keyed[[nm]] <- entry
  r
}

# The integral of a group's survival exp(-H) from its first age to each of
# its ages (D393), its hazard constant between them.
.pex_xl_survival_integral <- function(g) {
  n <- length(g$x)
  out <- numeric(n)
  for (i in seq_len(n - 1L)) {
    d <- g$x[i + 1L] - g$x[i]
    out[i + 1L] <- out[i] + exp(-g$cum[i]) * (if (g$rate[i] > 0) -expm1(-g$rate[i] * d) /
                                                g$rate[i] else d)
  }
  out
}

# Translation contexts --------------------------------------------------------------------

# The context of formulas evaluated once (`cycles` NULL), or on a row of each
# cycle: `cycles` gives the reference of cycle, time (and cycle_length, when
# cycles change length) and each calculation that changes with the time, with
# "{c}" for the row of the cycle on Live cycles. `over` gives references that
# come first: a tunnel's time in the state and the calculations that change
# with it.
.pex_xl_ctx <- function(base, calc_xl = character(), cycles = NULL, over = NULL) {
  list(
    ref = function(nm) {
      if (nm %in% names(over)) return(over[[nm]])
      if (nm %in% names(base$xl)) return(base$xl[[nm]])
      if (nm %in% names(calc_xl)) return(calc_xl[[nm]])
      if (!is.null(cycles) && nm %in% names(cycles)) return(cycles[[nm]])
      if (nm == "cycle_length") return("cycle_length")
      if (nm == "cycle_in_state") return("1")
      if (nm == "time_in_state") return("0")
      NULL
    },
    table = function(nm) base$tables[[nm]]
  )
}

# The Excel formula of a formula (`where` names it in a message), with "{c}"
# replaced by each of the rows `rows` when given.
.pex_xl_translate <- function(expr, ctx, where, rows = NULL) {
  f <- tryCatch(.pex_xl_formula(expr, ctx), error = function(err) {
    stop("pex_write_xlsx(live = TRUE): ", where, ": ", conditionMessage(err), call. = FALSE)
  })
  if (is.null(rows)) return(f)
  if (!grepl("{c}", f, fixed = TRUE)) return(rep(f, length(rows)))
  parts <- strsplit(paste0(f, "\r"), "{c}", fixed = TRUE)[[1L]]
  parts[length(parts)] <- sub("\r$", "", parts[length(parts)])
  vapply(as.character(rows), function(r) paste(parts, collapse = r), "", USE.NAMES = FALSE)
}

# Live calculations and Live cycles ------------------------------------------------------

# The calculations that do not change with the time, as named cells, and a
# list of the others, which Live cycles holds. Gives the Excel names of the
# former and evaluates them into `base$env`.
.pex_xl_calculations <- function(model, prep, wb, base) {
  calc <- model$calculations
  base$calc_xl <- character()
  if (nrow(calc) == 0L) return(invisible(NULL))
  sh <- .pex_xl_new(wb, "Live calculations", "Live: each calculation as an Excel formula.")
  sh$widths <- c(24, 50, 16, 70)
  r <- .pex_xl_heading(sh, "Live calculations", c(
    "Each calculation as written in PExEasy and as an Excel formula.",
    "A calculation that changes with the cycle has a column on Live cycles."))
  r <- r + 1L
  .pex_xl_put(sh, r, 1:4, txt = c("Calculation", "Formula in PExEasy", "Value", "Excel formula"),
              style = .pex_xl_style[["bold"]])
  td <- prep$calc_td %||% rep(FALSE, nrow(calc))
  ctx <- .pex_xl_ctx(base)
  row_of <- stats::setNames(r + seq_len(nrow(calc)), calc$name)
  # Names first, so that a calculation can use one listed after it.
  for (k in which(!td)) base$calc_xl[[calc$name[k]]] <- wb$namer(calc$name[k])
  ctx <- .pex_xl_ctx(base, base$calc_xl)
  for (k in prep$calc_order) {
    if (td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], base$env, 1L, prep$calc_where[k])
    assign(nm, v, envir = base$env)
    f <- .pex_xl_calc_formula(prep, k, model$calculations$name[k], \(e) {
      .pex_xl_translate(e, ctx, prep$calc_where[k])
    })
    .pex_xl_put(sh, row_of[[nm]], 3L, num = v, formula = f, style = .pex_xl_style[["result"]])
    .pex_xl_put(sh, row_of[[nm]], 4L, txt = paste0("=", f))
    .pex_xl_add_name(wb, base$calc_xl[[nm]], sh$name, row_of[[nm]], 3L)
  }
  .pex_xl_put(sh, row_of, 1L, txt = calc$name)
  .pex_xl_put(sh, row_of, 2L, txt = calc$expression)
  .pex_xl_put(sh, row_of[td], 3L, txt = "each cycle", style = .pex_xl_style[["note"]])
  base$calc_sheet <- sh
  base$calc_rows <- row_of
  invisible(NULL)
}

# Live cycles: each cycle's number, time, length (when cycles change length),
# discount time and factors, the weights of Simpson's rule, the general
# population's risk of death and utilities when the model uses them, and the
# calculations that change with the time. Its rows start at `base$cyc_first`
# for cycle 1; a row for cycle 0 above them holds the age, cumulative hazard
# and integral at the start, when the model has them.
.pex_xl_cycles <- function(model, prep, wb, base) {
  sh <- .pex_xl_new(wb, "Live cycles", paste(
    "Live: each cycle's time and discount factors, and the calculations that change with",
    "the cycle."))
  N <- prep$N
  h <- prep$h
  varying <- isTRUE(prep$varying)
  floored <- !is.null(prep$floor)
  normed <- !is.null(prep$norms)
  # The general population's tables with a second key (D393).
  keyed <- !is.null(prep$floor$groups)
  keyed_norms <- !is.null(prep$norms$groups)
  gkeys <- format(prep$floor$keys)
  r <- .pex_xl_heading(sh, "Live cycles", c(
    "Each cycle's time, discount factors and the calculations that change with the cycle.",
    paste("A cycle's time is the time at its start; a discount factor is (1 + rate) to the",
          "power of minus the discount time.")))
  head <- r + 1L
  zero <- floored || normed
  row0 <- head + 1L
  first <- head + 1L + zero
  rows <- first + seq_len(N) - 1L
  all_rows <- c(if (zero) row0, rows)
  base$cyc_first <- first
  base$cyc_sheet <- sh$name
  # Simpson's weights also when a run of scenarios takes them (stage 9e).
  simpson <- .pex_xl_uses_correction(prep, "simpson")
  calc <- model$calculations
  td <- which(prep$calc_td)
  labels <- c("Cycle", "Time", if (varying) "Cycle length", "Discount time",
              "Discount factor (costs)", "Discount factor (effects)",
              if (simpson) c("Weight at the start", "Weight at the end"),
              if (zero) "Age at the end of the cycle",
              if (floored) c(if (keyed) paste0("Cumulative hazard of death (key ", gkeys, ")"),
                             "Cumulative hazard of death (general population)",
                             "Probability of death (general population)"),
              if (normed) c(if (keyed_norms) {
                              c(paste0("Integral of the population's utility (key ", gkeys, ")"),
                                paste0("Integral of survival (key ", gkeys, ")"))
                            } else "Integral of the population's utility", "Utility factor"),
              calc$name[td])
  cols <- stats::setNames(seq_along(labels), labels)
  L <- function(label) .pex_xlsx_columns(cols[[label]])
  .pex_xl_put(sh, head, cols, txt = labels, style = .pex_xl_style[["header"]])
  sh$widths <- rep(14, length(labels))
  cyc <- seq_len(N)
  time <- if (varying) prep$times[cyc] else (cyc - 1) * h
  hs <- if (varying) prep$hs else rep(h, N)
  .pex_xl_put(sh, rows, cols[["Cycle"]], num = cyc)
  if (zero) .pex_xl_put(sh, row0, cols[["Cycle"]], num = 0)
  # With cycles of several lengths, the times and lengths are fixed when the
  # workbook is written, as the rows are.
  if (varying) {
    .pex_xl_put(sh, rows, cols[["Time"]], num = time)
    .pex_xl_put(sh, rows, cols[["Cycle length"]], num = hs)
  } else {
    .pex_xl_put(sh, rows, cols[["Time"]], num = time,
                formula = paste0("(A", rows, "-1)*cycle_length"))
  }
  h_ref <- if (varying) paste0(L("Cycle length"), rows) else rep("cycle_length", N)
  # The discount time (D09): the cycle's start, middle or end, or that of the
  # year it starts in.
  # A run of scenarios with another timing or steps (stage 9e) takes its own.
  s <- model$settings
  B <- paste0("B", rows)
  dt_of <- function(s) {
    at <- c(start = 0, middle = 0.5, end = 1)[[s$discount_timing]]
    if (varying) {
      if (identical(s$discount_steps, "year")) {
        paste0("INT(", B, "+1E-9)", if (at != 0) paste0("+", at))
      } else if (at == 0) B else paste0(B, "+", at, "*", h_ref)
    } else if (.pex_discount_by_year(s)) {
      paste0("INT((A", rows, "-1)*cycle_length+1E-9)", if (at != 0) paste0("+", at))
    } else if (at == 0) {
      paste0("(A", rows, "-1)*cycle_length")
    } else {
      paste0("(A", rows, "-1+", at, ")*cycle_length")
    }
  }
  dt_alts <- list()
  for (setting in c("discount_timing", "discount_steps")) {
    for (a in prep$scen$method[[setting]]) {
      k <- match(a$cond, vapply(dt_alts, `[[`, "", "cond"))
      if (is.na(k)) {
        dt_alts[[length(dt_alts) + 1L]] <- list(cond = a$cond, s = s)
        k <- length(dt_alts)
      }
      dt_alts[[k]]$s[[setting]] <- a$value
    }
  }
  dt_formula <- .pex_xl_scen_if(dt_alts, dt_of(s), \(a) dt_of(a$s))
  dt_col <- L("Discount time")
  .pex_xl_put(sh, rows, cols[["Discount time"]], num = prep$disc_times, formula = dt_formula)
  df_formula <- function(rate_name, after_rates, setting) {
    if (all(is.na(prep$disc_after))) return(paste0("(1+", rate_name, ")^(-", dt_col, rows, ")"))
    rates <- c(rate_name, vapply(rep_len(after_rates, length(prep$disc_after)), function(v) {
      if (is.na(v)) NA_character_ else .pex_xl_num(v)
    }, ""))
    for (k in seq_along(rates)[-1L]) if (is.na(rates[k])) rates[k] <- rates[k - 1L]
    # A run of scenarios that sets the rate (stage 9d) keeps it for the whole
    # time horizon (D261).
    alts <- prep$scen$disc[[setting]]
    if (length(alts)) {
      conds <- paste(vapply(alts, `[[`, "", "cond"), collapse = ",")
      rates[-1L] <- paste0("IF(OR(", conds, "),", rate_name, ",", rates[-1L], ")")
    }
    starts <- c(0, prep$disc_after)
    ends <- c(prep$disc_after, Inf)
    terms <- vapply(seq_along(rates), function(k) {
      span <- if (is.finite(ends[k])) paste0("MIN(", dt_col, "{r},", .pex_xl_num(ends[k]), ")")
              else paste0(dt_col, "{r}")
      paste0("(1+", rates[k], ")^(-MAX(", span, "-", .pex_xl_num(starts[k]), ",0))")
    }, "")
    vapply(as.character(rows), function(r) gsub("{r}", r, paste(terms, collapse = "*"),
                                                fixed = TRUE), "", USE.NAMES = FALSE)
  }
  df_c <- .pex_discount_factors(base$pex_rate_c, prep$disc_times, prep$disc_after, prep$r_c_after)
  df_e <- .pex_discount_factors(base$pex_rate_e, prep$disc_times, prep$disc_after, prep$r_e_after)
  .pex_xl_put(sh, rows, cols[["Discount factor (costs)"]], num = df_c,
              style = .pex_xl_style[["prob"]],
              formula = df_formula("pex_disc_costs", prep$r_c_after, "discount_costs"))
  .pex_xl_put(sh, rows, cols[["Discount factor (effects)"]], num = df_e,
              style = .pex_xl_style[["prob"]],
              formula = df_formula("pex_disc_effects", prep$r_e_after, "discount_effects"))
  base$df_c <- df_c
  base$df_e <- df_e
  if (simpson) {
    # With runs that change the time horizon (stage 9d), Simpson's weights of
    # the run's (the last three cycles of an odd number differ).
    w <- .pex_xl_cycle_weights(prep, "simpson")
    horizon <- length(prep$scen$horizon) > 0L
    simpson_f <- function(last3, plain) {
      if (!horizon) return(NA_character_)
      n <- "pex_n_cycles"
      paste0("IF(", n, "=1,0.5,IF(AND(MOD(", n, ",2)=1,A", rows, ">=", n, "-2,A", rows, "<=", n,
             "),CHOOSE(A", rows, "-", n, "+3,", last3, ")/8,", plain, "))")
    }
    .pex_xl_put(sh, rows, cols[["Weight at the start"]], num = w[, 1L],
                formula = simpson_f("3,4,5", paste0("(2-MOD(A", rows, ",2))/3")))
    .pex_xl_put(sh, rows, cols[["Weight at the end"]], num = w[, 2L],
                formula = simpson_f("5,4,3", paste0("(1+MOD(A", rows, ",2))/3")))
  }
  # The general population's risk of death and utilities (D225, D226): the
  # age at each cycle's end, the table's cumulative hazard there and the
  # probability of death in the cycle; the integral of the utilities and each
  # cycle's factor on the QALYs.
  if (zero) {
    bounds <- if (varying) prep$times else (0:N) * h
    age <- base$age0 + bounds
    age_col <- L("Age at the end of the cycle")
    .pex_xl_put(sh, all_rows, cols[["Age at the end of the cycle"]], num = age,
                style = .pex_xl_style[["value"]],
                formula = if (varying) {
                  c("pex_age0", paste0("pex_age0+", vapply(bounds[-1L], .pex_xl_num, "")))
                } else paste0("pex_age0+A", all_rows, "*cycle_length"))
  }
  if (floored && keyed) {
    .pex_xl_cycles_keyed(sh, prep, base, cols, L, rows, all_rows, age, age_col, hs, h_ref, N)
  } else if (floored) {
    fl <- prep$floor
    tr <- base$tables[[fl$table]]
    a <- paste0(age_col, all_rows)
    k <- paste0("MATCH(", a, ",", tr$keys, ",1)")
    H <- fl$cum[findInterval(age, fl$x)] +
      ifelse(age - fl$x[findInterval(age, fl$x)] > 0,
             fl$rate[findInterval(age, fl$x)] * (age - fl$x[findInterval(age, fl$x)]), 0)
    hz <- L("Cumulative hazard of death (general population)")
    .pex_xl_put(sh, all_rows, cols[["Cumulative hazard of death (general population)"]], num = H,
                style = .pex_xl_style[["prob"]],
                formula = paste0("INDEX(", tr$cumhaz, ",", k, ")+IF(", a, "-INDEX(", tr$keys, ",", k,
                                 ")>0,INDEX(", tr$rates, ",", k, ")*(", a, "-INDEX(", tr$keys, ",",
                                 k, ")),0)"))
    g <- -expm1(H[-(N + 1L)] - H[-1L])
    .pex_xl_put(sh, rows, cols[["Probability of death (general population)"]], num = g,
                style = .pex_xl_style[["prob"]],
                formula = paste0("1-EXP(", hz, rows - 1L, "-", hz, rows, ")"))
    base$g <- g
    base$g_col <- L("Probability of death (general population)")
  }
  if (normed && !keyed_norms) {
    nr <- prep$norms
    tr <- base$tables[[nr$table]]
    a <- paste0(age_col, all_rows)
    k <- paste0("MATCH(", a, ",", tr$keys, ",1)")
    kk <- findInterval(age, nr$x)
    U <- nr$cum[kk] + nr$y[kk] * (age - nr$x[kk])
    ic <- L("Integral of the population's utility")
    .pex_xl_put(sh, all_rows, cols[["Integral of the population's utility"]], num = U,
                style = .pex_xl_style[["value"]],
                formula = paste0("INDEX(", tr$integral, ",", k, ")+INDEX(", tr$values, ",", k,
                                 ")*(", a, "-INDEX(", tr$keys, ",", k, "))"))
    u_fac <- (U[-1L] - U[-(N + 1L)]) / (hs * base$u0)
    .pex_xl_put(sh, rows, cols[["Utility factor"]], num = u_fac, style = .pex_xl_style[["value"]],
                formula = paste0("(", ic, rows, "-", ic, rows - 1L, ")/(", h_ref, "*pex_u0)"))
    base$u_fac <- u_fac
    base$ufac_col <- L("Utility factor")
  }
  # The calculations that change with the time, evaluated as the engine does
  # for a block of cycles, and their references on the cycles' rows.
  cenv <- new.env(parent = base$env)
  assign("cycle", as.double(cyc), envir = cenv)
  assign("time", time, envir = cenv)
  if (varying) assign("cycle_length", hs, envir = cenv)
  prefix <- .pex_xl_sheet_name(sh$name)
  local_refs <- c(cycle = "$A{c}", time = "$B{c}",
                  if (varying) c(cycle_length = paste0("$", L("Cycle length"), "{c}")))
  for (nm in calc$name[td]) local_refs[[nm]] <- paste0("$", L(nm), "{c}")
  refs <- stats::setNames(paste0(prefix, "!", local_refs), names(local_refs))
  ctx_here <- .pex_xl_ctx(base, base$calc_xl, local_refs)
  for (k in prep$calc_order) {
    if (!prep$calc_td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], cenv, N, prep$calc_where[k], n_runs = 1L)
    assign(nm, v, envir = cenv)
    f <- .pex_xl_calc_formula(prep, k, model$calculations$name[k], \(e) {
      .pex_xl_translate(e, ctx_here, prep$calc_where[k], rows)
    })
    .pex_xl_put(sh, rows, cols[[nm]], num = v, formula = f)
    if (!is.null(base$calc_sheet)) {
      .pex_xl_put(base$calc_sheet, base$calc_rows[[nm]], 4L, txt = paste0("=", f[1L]))
      .pex_xl_put(base$calc_sheet, base$calc_rows[[nm]], 3L,
                  txt = paste0("each cycle: Live cycles, column ", L(nm)),
                  style = .pex_xl_style[["note"]])
    }
  }
  # With tunnels (D54): the calculations that change with both the cycle and
  # the time in a state, a column per cycle in the state, and the values of
  # all those that change with the time in a state, for the tunnels' formulas.
  if (any(prep$L > 1L) && prep$type != "psm") {
    Lmax <- max(prep$L)
    tenv <- new.env(parent = cenv)
    cis <- rep(seq_len(Lmax), each = N)
    assign("cycle_in_state", as.double(cis), envir = tenv)
    assign("time_in_state", (cis - 1) * h, envir = tenv)
    tdsd <- calc$name[prep$calc_td & prep$calc_sd]
    first <- length(labels) + 1L
    grid <- stats::setNames(lapply(seq_along(tdsd), function(n) {
      first + (n - 1L) * Lmax + seq_len(Lmax) - 1L
    }), tdsd)
    at_k <- function(kk, local = TRUE) {
      stats::setNames(vapply(tdsd, function(nm) {
        paste0(if (!local) paste0(prefix, "!"), "$", .pex_xlsx_columns(grid[[nm]][kk]), "{c}")
      }, ""), tdsd)
    }
    for (k in prep$calc_order) {
      if (!prep$calc_sd[k]) next
      nm <- calc$name[k]
      v <- .pex_eval(prep$calc_expr[[k]], tenv, N * Lmax, prep$calc_where[k], n_runs = 1L)
      assign(nm, v, envir = tenv)
      if (!prep$calc_td[k]) next
      vm <- matrix(v, N, Lmax)
      .pex_xl_put(sh, head, grid[[nm]], txt = paste0(nm, " (cycle ", seq_len(Lmax), " in the state)"),
                  style = .pex_xl_style[["header"]])
      for (kk in seq_len(Lmax)) {
        ctx_k <- .pex_xl_ctx(base, base$calc_xl, local_refs, over = c(base$tis_refs(kk), at_k(kk)))
        .pex_xl_put(sh, rows, grid[[nm]][kk], num = vm[, kk],
                    formula = .pex_xl_calc_formula(prep, k, model$calculations$name[k], \(e) {
                      .pex_xl_translate(e, ctx_k, prep$calc_where[k], rows)
                    }))
      }
    }
    sh$widths <- c(sh$widths, rep(14, length(tdsd) * Lmax))
    base$tdsd_env <- tenv
    base$tdsd_refs <- function(kk) at_k(kk, local = FALSE)
  }
  base$cenv <- cenv
  base$cyc_refs <- refs
  base$cyc_rows <- rows
  base$cyc_cols <- vapply(names(cols), L, "")
  base$h_ref <- if (varying) paste0(prefix, "!$", L("Cycle length"), rows) else
    rep("cycle_length", N)
  base$hs <- hs
  invisible(NULL)
}


# Live results ------------------------------------------------------------------------------

# Each strategy's totals, the comparison with the comparator at the threshold,
# and the checks of the transitions.
.pex_xl_results <- function(model, prep, wb, base, out) {
  base$strategy_out <- out
  sh <- .pex_xl_new(wb, "Live results", paste(
    "Live: each strategy's results and the comparison with the comparator, from the",
    "strategies' live sheets, and the checks of the transitions."))
  sh$widths <- c(26, 16, 14, 14, 16, 14, 14, 18)
  r <- .pex_xl_heading(sh, "Live results", c(
    "Each strategy's results from its live sheet, and the comparison with the comparator.",
    "The threshold is on Live parameters (Settings: wtp)."))
  bold <- .pex_xl_style[["bold"]]
  res <- .pex_xl_style[["result"]]
  r <- r + 1L
  .pex_xl_put(sh, r, 1:8, style = .pex_xl_style[["header"]],
              txt = c("Strategy", "Costs", "QALYs", "Life years", "Costs (undiscounted)",
                                 "QALYs (undiscounted)", "Life years (undiscounted)",
                                 "Net monetary benefit"))
  K <- length(out)
  rows <- r + seq_len(K)
  wtp <- model$settings$wtp
  base$res_sheet <- sh$name
  base$res_rows <- rows
  base$res_totals <- cbind(cost = vapply(out, \(o) o$totals["Costs", 1L], 0),
                           qaly = vapply(out, \(o) o$totals["QALYs", 1L], 0))
  for (s in seq_len(K)) {
    o <- out[[s]]
    ref <- function(label, col) paste0(.pex_xl_sheet_name(o$sheet), "!$", col, "$", o$rows[[label]])
    .pex_xl_put(sh, rows[s], 1L, txt = prep$strategies[s])
    .pex_xl_put(sh, rows[s], 2:4, num = o$totals[c("Costs", "QALYs", "Life years"), 1L],
                formula = c(ref("Costs", "B"), ref("QALYs", "B"), ref("Life years", "B")),
                style = .pex_xl_style[c("result_money", "result_value", "result_value")])
    .pex_xl_put(sh, rows[s], 5:7, num = o$totals[c("Costs", "QALYs", "Life years"), 2L],
                formula = c(ref("Costs", "C"), ref("QALYs", "C"), ref("Life years", "C")),
                style = .pex_xl_style[c("money", "value", "value")])
    .pex_xl_put(sh, rows[s], 8L, num = o$totals["QALYs", 1L] * wtp - o$totals["Costs", 1L],
                formula = paste0("C", rows[s], "*pex_threshold-B", rows[s]),
                style = .pex_xl_style[["money"]])
  }
  comp <- .pex_comparator(model)
  ref_s <- match(comp, prep$strategies)
  others <- setdiff(seq_len(K), ref_s)
  r <- max(rows) + 2L
  if (length(others)) {
    .pex_xl_put(sh, r, 1L, txt = paste("Compared with", comp), style = bold)
    .pex_xl_put(sh, r + 1L, 1:5, txt = c("Strategy", "Incremental costs", "Incremental QALYs",
                                         "ICER", "Incremental net monetary benefit"), style = bold)
    cr <- r + 1L + seq_along(others)
    for (q in seq_along(others)) {
      s <- others[q]
      dc <- out[[s]]$totals["Costs", 1L] - out[[ref_s]]$totals["Costs", 1L]
      de <- out[[s]]$totals["QALYs", 1L] - out[[ref_s]]$totals["QALYs", 1L]
      .pex_xl_put(sh, cr[q], 1L, txt = prep$strategies[s])
      .pex_xl_put(sh, cr[q], 2L, num = dc, formula = paste0("B", rows[s], "-B", rows[ref_s]),
                  style = .pex_xl_style[["money"]])
      .pex_xl_put(sh, cr[q], 3L, num = de, formula = paste0("C", rows[s], "-C", rows[ref_s]),
                  style = .pex_xl_style[["value"]])
      same <- (dc > 0 && de > 0) || (dc < 0 && de < 0)
      .pex_xl_put(sh, cr[q], 4L, num = if (same) dc / de else NA_real_,
                  style = .pex_xl_style[["money"]],
                  txt = if (same) NA_character_ else "-",
                  formula = paste0("IF(OR(AND(B", cr[q], ">0,C", cr[q], ">0),AND(B", cr[q], "<0,C",
                                   cr[q], "<0)),B", cr[q], "/C", cr[q], ",\"-\")"))
      .pex_xl_put(sh, cr[q], 5L, num = wtp * de - dc,
                  formula = paste0("pex_threshold*C", cr[q], "-B", cr[q]),
                  style = .pex_xl_style[["result_money"]])
    }
    r <- max(cr) + 2L
  }
  if (nrow(model$subgroups %||% data.frame()) > 0L) {
    .pex_xl_put(sh, r, 1L, style = .pex_xl_style[["note"]], txt = paste(
      "The base case, as pex_run() gives it: the subgroups' changes are not in the live sheets;",
      "pex_run_subgroups() and the app's Subgroups tab give each subgroup's results."))
    r <- r + 2L
  }
  .pex_xl_put(sh, r, 1L, txt = "Checks", style = bold)
  checks <- unlist(lapply(out, `[[`, "checks"))
  .pex_xl_put(sh, r + 1L, 1L, txt = "Problems found by the checks")
  bad <- sum(vapply(out, `[[`, 0, "bad"))
  .pex_xl_put(sh, r + 1L, 2L, num = bad, formula = .pex_xl_sum(checks))
  ok <- if (prep$type == "psm") "None: the curves are between 0 and 1 and do not go up" else
    if (isTRUE(prep$rates)) "None: no rate is below 0" else
      "None: every row of transitions adds up to 1"
  .pex_xl_put(sh, r + 2L, 1L, txt = if (bad == 0) ok else
    "See Check and the columns to check on the strategies' sheets",
              formula = paste0("IF(B", r + 1L, "=0,\"", ok, "\",",
                               "\"See Check and the columns to check on the strategies' sheets\")"))
  invisible(NULL)
}

# Decision trees ------------------------------------------------------------------------------

.pex_xl_tree <- function(model, prep, wb, base) {
  .pex_xl_calculations(model, prep, wb, base)
  out <- lapply(seq_len(prep$K), function(s) .pex_xl_tree_strategy(model, prep, wb, base, s))
  .pex_xl_results(model, prep, wb, base, out)
}

# The sheet of strategy `s` of a decision tree: a row per node in the order
# of the tree, its branch's probability (or the condition of a logic node's
# branch, or a summation node's multiplier), the share of the cohort that
# reaches it, its values, and the strategy's totals: each value times the
# share that reaches its node. A tree's values are not discounted.
.pex_xl_tree_strategy <- function(model, prep, wb, base, s) {
  st <- prep$strat[[s]]
  nodes <- prep$nodes
  n <- length(nodes)
  cats <- prep$cats
  outs <- prep$outs
  n_cat <- length(cats)
  sh <- .pex_xl_new(wb, paste(.pex_xl_live_name, st$name), paste0(
    "Live: strategy ", .pex_q(st$name), ": its tree node by node, and its totals."))
  bold <- .pex_xl_style[["bold"]]
  .pex_xl_heading(sh, paste("Strategy:", st$name), c(
    paste("Each node's probability, the share of the cohort that reaches it and its values;",
          "the totals are each value times the share that reaches its node."),
    "A decision tree's values are not discounted."))
  ctx <- .pex_xl_ctx(base, base$calc_xl)
  res_labels <- c("Costs", "QALYs", "Life years", paste("Cost", cats), outs)
  r_res <- 5L
  res_rows <- r_res + seq_along(res_labels)
  r_tab <- max(res_rows) + 2L
  walk <- function(i) c(i, unlist(lapply(prep$children[[i]], walk)))
  order <- walk(prep$root)
  parent <- integer(n)
  for (i in seq_along(prep$children)) parent[prep$children[[i]]] <- i
  depth <- integer(n)
  for (i in order[-1L]) depth[i] <- depth[parent[i]] + 1L
  row_of <- integer(n)
  row_of[order] <- r_tab + 1L + seq_along(order)
  value_labels <- c(paste("Cost", cats), "QALYs", "Life years", outs)
  header <- c("Node", "Path", "Kind", "Probability", "Reaches it", "Check", value_labels)
  vcols <- 6L + seq_along(prep$kinds)
  .pex_xl_put(sh, r_tab, 1L, txt = "The tree, node by node", style = bold)
  .pex_xl_put(sh, r_tab + 1L, seq_along(header), txt = header, style = .pex_xl_style[["header"]])
  sh$widths <- c(28, 40, 10, 14, 14, 16, rep(14, length(value_labels)))
  path <- vapply(seq_len(n), function(i) {
    p <- i
    while (parent[p[1L]] > 0L) p <- c(parent[p[1L]], p)
    paste(nodes[p[-1L]], collapse = " > ")
  }, "")
  kind <- ifelse(lengths(prep$children) > 0L,
                 ifelse(prep$node_kind %in% c("sum", "label", "logic"), prep$node_kind, "chance"),
                 "end")
  .pex_xl_put(sh, row_of, 1L, txt = paste0(strrep("  ", depth), nodes))
  .pex_xl_put(sh, row_of, 2L, txt = path)
  .pex_xl_put(sh, row_of, 3L, txt = kind)
  prob_ref <- function(i) paste0("D", row_of[i])
  reach_ref <- function(i) paste0("E", row_of[i])
  reach <- numeric(n)
  reach[prep$root] <- 1
  .pex_xl_put(sh, row_of[prep$root], 5L, num = 1, style = .pex_xl_style[["prob"]])
  bad <- 0
  for (i in prep$chance) {
    ch <- prep$children[[i]]
    k <- prep$node_kind[i]
    if (identical(k, "label")) {
      reach[ch] <- reach[i]
      .pex_xl_put(sh, row_of[ch], 4L, num = 1, style = .pex_xl_style[["prob"]])
      .pex_xl_put(sh, row_of[ch], 5L, num = reach[i], formula = reach_ref(i),
                  style = .pex_xl_style[["prob"]])
      next
    }
    if (identical(k, "logic")) {
      # The first branch whose condition holds is taken.
      held <- character()
      left <- 1
      for (q in seq_along(ch)) {
        cl <- st$prob[[ch[q]]]
        holds <- if (is.null(cl)) 0 else if (cl$comp) 1 else
          as.numeric(.pex_eval(cl$expr, base$env, 1L, cl$where) != 0)
        f <- if (is.null(cl)) NA_character_ else if (cl$comp) NA_character_ else
          paste0("IF((", .pex_xl_translate(cl$expr, ctx, cl$where), ")<>0,1,0)")
        .pex_xl_put(sh, row_of[ch[q]], 4L, num = holds, formula = f)
        reach[ch[q]] <- reach[i] * left * holds
        .pex_xl_put(sh, row_of[ch[q]], 5L, num = reach[ch[q]], style = .pex_xl_style[["prob"]],
                    formula = paste0(reach_ref(i), paste0("*(1-", held, ")", collapse = ""), "*",
                                     prob_ref(ch[q])))
        held <- c(held, prob_ref(ch[q]))
        left <- left * (1 - holds)
      }
      next
    }
    sum_node <- identical(k, "sum")
    P <- rep(if (sum_node) 1 else 0, length(ch))
    comp_q <- NA_integer_
    for (q in seq_along(ch)) {
      cl <- st$prob[[ch[q]]]
      if (is.null(cl)) {
        .pex_xl_put(sh, row_of[ch[q]], 4L, num = P[q], style = .pex_xl_style[["prob"]])
        next
      }
      if (cl$comp) {
        comp_q <- q
        next
      }
      P[q] <- .pex_eval(cl$expr, base$env, 1L, cl$where)
      .pex_xl_put(sh, row_of[ch[q]], 4L, num = P[q], style = .pex_xl_style[["prob"]],
                  formula = .pex_xl_translate(cl$expr, ctx, cl$where))
    }
    if (!sum_node) {
      if (!is.na(comp_q)) {
        P[comp_q] <- max(1 - sum(P), 0)
        .pex_xl_put(sh, row_of[ch[comp_q]], 4L, num = P[comp_q], style = .pex_xl_style[["prob"]],
                    formula = paste0("MAX(1-(", .pex_xl_sum(vapply(ch[-comp_q], prob_ref, "")),
                                     "),0)"))
      }
      ok <- min(P) >= -.pex_tol_cell && max(P) <= 1 + .pex_tol_cell &&
        abs(sum(P) - 1) <= .pex_tol_row
      bad <- bad + !ok
      .pex_xl_put(sh, row_of[i], 6L, txt = if (ok) "OK" else "Check its branches",
                  formula = .pex_xl_row_check(vapply(ch, prob_ref, ""), "\"OK\"",
                                              "\"Check its branches\""))
    }
    reach[ch] <- reach[i] * P
    .pex_xl_put(sh, row_of[ch], 5L, num = reach[ch], style = .pex_xl_style[["prob"]],
                formula = paste0(reach_ref(i), "*", vapply(ch, prob_ref, "")))
  }
  # Values, and the totals of each kind: each value times the share that
  # reaches its node, in the order of the node values.
  totals <- numeric(length(prep$kinds))
  tot_f <- character(length(prep$kinds))
  for (v in seq_along(prep$kinds)) {
    terms <- character()
    for (cl in st$values[[v]]) {
      x <- .pex_eval(cl$expr, base$env, 1L, cl$where)
      .pex_xl_put(sh, row_of[cl$j], vcols[v], num = x,
                  style = .pex_xl_style[[if (v <= n_cat) "money" else "value"]],
                  formula = .pex_xl_translate(cl$expr, ctx, cl$where))
      totals[v] <- totals[v] + reach[cl$j] * x
      terms <- c(terms, paste0(reach_ref(cl$j), "*", .pex_xlsx_columns(vcols[v]), row_of[cl$j]))
    }
    tot_f[v] <- .pex_xl_sum(terms)
  }
  .pex_xl_put(sh, r_res, 1:3, txt = c("Results", "Discounted", "Undiscounted"), style = bold)
  .pex_xl_put(sh, res_rows, 1L, txt = res_labels)
  # Rows of the results: categories, QALYs, life years and outcomes take the
  # totals; costs the categories that the perspective counts.
  at <- c(3L + seq_len(n_cat), 2L, 3L, 3L + n_cat + seq_along(outs))
  tot <- matrix(NA_real_, length(res_labels), 2L, dimnames = list(res_labels, NULL))
  for (v in seq_along(prep$kinds)) {
    tot[at[v], ] <- totals[v]
    st_v <- .pex_xl_style[[if (v <= n_cat) "result_money" else "result_value"]]
    .pex_xl_put(sh, res_rows[at[v]], 2L, num = totals[v], formula = tot_f[v], style = st_v)
    .pex_xl_put(sh, res_rows[at[v]], 3L, num = totals[v], formula = paste0("B", res_rows[at[v]]),
                style = st_v)
  }
  counted <- which(prep$cat_w > 0)
  tot[1L, ] <- sum(totals[counted])
  .pex_xl_put(sh, res_rows[1L], 2L, num = tot[1L, 1L],
              formula = .pex_xl_sum(paste0("B", res_rows[3L + counted])),
              style = .pex_xl_style[["result_money"]])
  .pex_xl_put(sh, res_rows[1L], 3L, num = tot[1L, 2L], formula = paste0("B", res_rows[1L]),
              style = .pex_xl_style[["result_money"]])
  list(sheet = sh$name, rows = stats::setNames(res_rows, res_labels), totals = tot, bad = bad,
       check = NULL,
       check_static = paste0("COUNTIF(", .pex_xl_sheet_name(sh$name), "!F", min(row_of), ":F",
                             max(row_of), ",\"Check its branches\")"))
}
