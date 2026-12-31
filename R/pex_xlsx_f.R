# PExEasy Excel workbooks (D227) ------------------------------------------------------

#' Write a PExEasy model and its results to an Excel workbook
#'
#' Writes the model's inputs and results to an Excel workbook (.xlsx), for
#' review, for the tables of a dossier or for further work in a spreadsheet.
#' The first sheet, About, lists the others: the settings; one sheet for each
#' part of the inputs that has rows, named as the model's sections
#' (`states`, `parameters`, ...); the base case (each strategy's results, the
#' comparison with the comparator, the full incremental analysis, the costs by
#' category, the results by state, the cohort trace and each cycle's results,
#' or a decision tree's paths, or a simulation's patients); its checks; and
#' the DSA, the scenarios, the PSA samples, the PSA of every scenario or
#' subgroup and the distributional analysis when they are given.
#'
#' With `template = TRUE`, the workbook is a template to fill in and read
#' back with [pex_read_xlsx()]: the About and Settings sheets and one sheet for
#' every part of the inputs that this type of model uses, empty ones with
#' their column names, and no results.
#'
#' With `live = TRUE`, the workbook also has sheets whose cells are Excel
#' formulas that compute the base case as PExEasy does (D384): Live
#' parameters (each parameter's value used, linked to its input on the
#' parameters sheet), Live calculations, Live tables, Live cycles (each
#' cycle's time and discount factors, the general population's risk of death
#' and utilities by age), a sheet per strategy (its transitions or survival
#' curves, its values, the cohort's trace and each cycle's values, or a
#' decision tree node by node) and Live results. Change an input on the
#' parameters, tables or states sheet, a discount rate or the threshold in
#' Settings, and the live sheets follow; the formulas of the model are fixed
#' when the workbook is written. Each formula cell also holds PExEasy's value,
#' and the workbook is recalculated when it opens. The formulas use Excel 2010's
#' functions, which LibreOffice also has. This version writes Markov models,
#' with transitions as probabilities or yearly rates (a sheet of matrices per
#' strategy computes the matrix exponential as PExEasy does, and the exact time
#' in each state), states that track the time spent in them (their people by
#' cycle in the state, and Live time in state), the general population's risk
#' of death as the lowest and utilities that fall with age, and cycles of
#' several lengths; partitioned survival models, with curves built cycle by
#' cycle; and decision trees. Every function of a formula has an Excel
#' formula, spline, generalised F and fractional polynomial curves included. It
#' refuses, with a message that names it, what it does not write yet (other
#' types of model); a model with confidential values is refused, as its
#' workbook would show them. A model's
#' subgroups are left out: the live sheets compute its base case, as
#' [pex_run()] does.
#'
#' A system dynamics model ([pex_sd_model()]) gets a workbook of its own: its
#' settings and tables, each strategy's results (the net monetary benefit at
#' [pex_sd_run()]'s threshold of 20,000) and the values over time. With `live =
#' TRUE` it also has Live SD parameters (each parameter's value for each level
#' and strategy, linked to the parameters and strategies sheets), Live SD
#' tables, a sheet per strategy that solves the model as PExEasy does (a row
#' for each time of the solver, with each stage of Runge-Kutta's method, or
#' Euler's, a column for each level of a value, the delays and smooths as
#' stocks of their own, and the outcomes discounted continuously at the rate
#' in Settings) and Live SD results. The time grid, including the times where
#' a step, ramp or pulse changes, is fixed when the workbook is written. A
#' system dynamics model takes only `file` and `live`.
#'
#' A model that uses the non-central beta distribution (`dbeta()`, `pbeta()`
#' or `qbeta()` with `ncp`), which Excel's functions lack, gets macro functions
#' that compute it as R does: the workbook is an .xlsm (a `file` ending in
#' .xlsx becomes .xlsm, with a message) with a VBA module, PExEasy, whose code
#' is also on the sheet Macro code, to paste in where macros do not load.
#'
#' A patient-level simulation's live workbook is an .xlsm whose macro,
#' PEX_RunSimulation (module PExEasySim), runs the simulation again from the
#' workbook's inputs with WARDEN's event queue, reactions and discounting:
#' Random numbers holds every number PExEasy's run drew, with its place in its
#' distribution, and Simulation the means, the comparison and each patient's
#' totals, PExEasy's until the macro runs. With the inputs as written the
#' macro gives PExEasy's results; when an input changes a draw's parameters,
#' it makes the draw from the number's place in its distribution, as R does
#' for draws by inversion, and the draws a patient makes past those of
#' PExEasy's run (a patient who lives longer) come from the patient's own
#' stream of random numbers, kept on Random numbers, as R makes them (stage
#' 9a). A draw R makes by rejection (gamma, beta, Poisson, binomial and
#' negative binomial draws, WARDEN's `rgamma_mse()` and `rbeta_mse()`,
#' `sample()`) whose parameters change is made by the macro's copies of R's
#' algorithms from R's state before it, kept on Random numbers, and the rest
#' of that part of the patient's draws goes on with R's stream; seeded draws
#' come from the seed's stream, as R's `set.seed()` makes it (D396). So with
#' any input the macro gives what PExEasy gives with the same seed, its status
#' line counting any draw that comes from elsewhere; event times of a
#' Poisson-gamma process it takes only as PExEasy drew them, and stops when an
#' input changes their parameters or seed. Patients who share resources run
#' on one clock, as the constrained engine runs them, with resources of units
#' (pre-emptive ones and units that change at set times included), group
#' sessions, shared values and linked patients, whose group functions and
#' signals it runs as PExEasy does (stage 7). Simulations with resources in a
#' model that is not constrained, or draws the macro does not make, are
#' refused with a message (D384, stages 6 and 7). With
#' `psa`, Live PSA holds each sample's costs and QALYs as PExEasy's PSA gave
#' them (each sample with random numbers of its own), with the mean net
#' benefits, the probabilities of being the most cost-effective, the
#' acceptability curve and the EVPI as formulas that follow the threshold;
#' the macro PEX_RunPSA runs the samples again (Live PSA runs), each with the
#' base case's random numbers made again from their places in the
#' distributions, an alternative whose results differ from PExEasy's PSA by
#' chance, and Live PSA then uses them (its cell `psa_use`, 2; 1 for
#' PExEasy's). With `dsa`, Live DSA lists the runs of the one-way analysis and
#' the macro PEX_RunDSA runs each again with the base case's random numbers, as
#' PExEasy's analysis does, so that it gives PExEasy's results (D384, stage
#' 9a).
#'
#' With `twoway`, Live two-way runs [pex_twoway()]'s grid again: two cells
#' give the two parameters their values (each its input, which the grid
#' replaces), and the best strategy and each strategy's net benefit against
#' the comparator at each point are two-way data tables, or in a simulation
#' the macro PEX_RunTwoway's runs with the base case's random numbers; a
#' two-way PSA's samples are left to PExEasy's numbers, which follow. With
#' `threshold`, Live threshold holds [pex_threshold()]'s curve, a data table
#' (in a simulation, the macro's runs), with where a straight line between two
#' values crosses 0, and the macro PEX_RunThreshold finds the thresholds as
#' pex_threshold() does, refining each change of sign as R's uniroot() does
#' (its Brent's method, step for step); a cohort model's workbook then has
#' the module PExEasyThreshold and is an .xlsm (D384, stages 9b and 9c).
#'
#' With `scenarios` or `subgroups`, Live scenarios and Live subgroups run
#' [pex_run_scenarios()]'s and [pex_run_subgroups()]'s runs again: a cell
#' (scen_run, sub_run) picks the run, each parameter, calculation, discount
#' rate, time horizon, within-cycle correction and discount timing or steps
#' that the run changes takes its value in it (the changes are inputs on the
#' sheet; the cycles are written to the longest time horizon, and each run
#' counts its own), and each strategy's costs,
#' QALYs and life years in every run are data tables, with the net benefits,
#' the best strategy and the ICERs; a subgroup's weight gives its share of
#' the population. In a simulation the macros PEX_RunScenarios and
#' PEX_RunSubgroups run them with the base case's random numbers (D384, stages
#' 9d and 9e).
#'
#' A result of [pex_access()] gets a workbook of numbers: the overall and
#' regional access, each area's assigned facility and travel time, the travel
#' times to every facility and the patient data for a simulation. With `live =
#' TRUE`, Live places holds its inputs (the speed, detour and threshold, the
#' areas, the facilities and the road network) and Live access computes it
#' again: the travel times along straight lines by formulas, each area's
#' nearest facility, its minutes, and the people, mean and 90th percentile of
#' the minutes and the share within the threshold, overall and by region; with
#' a road network or the facilities' capacities the macro PEX_RunAccess (an
#' .xlsm) computes the travel times along the roads and the people sent within
#' the capacities as PExEasy does (D384, stage 10a).
#'
#' So does a Bayesian network or influence diagram ([pex_network()]): its
#' tables, a network's probabilities from [pex_network_query()] and an
#' influence diagram's strategies, policy and paths from
#' [pex_network_solve()] (at its threshold of 20,000, which the live sheets
#' read from Settings). With `live = TRUE`: Live probabilities (each chance
#' node's probability of each state given its parents, linked to the
#' probabilities sheet, noisy-OR and noisy-MAX nodes included), Live values,
#' Live joint (every combination of states and options with its
#' probability), and for a network Live query, where evidence is a likelihood
#' of each state (1 for all: not observed; 1 and 0: a state seen), or for an
#' influence diagram Live tree (its equivalent decision tree rolled back, the
#' chosen option at each decision) and Live results (each strategy and the
#' policy). The nodes, states, links, restrictions and the order of the
#' decisions are fixed when the workbook is written; a joint table of more
#' than 4,096 combinations is refused.
#'
#' With `dsa` or `psa` too, the live workbook re-runs them with Excel's data
#' tables: Live DSA lists each run of the one-way analysis (its parameter,
#' bound and value, which can be changed) and Live PSA each sample of the PSA
#' (its values on Live PSA samples), with a cell (`dsa_run`, `psa_run`) that
#' sets the model to a run and a table of each strategy's costs and QALYs at
#' every run; a Dirichlet group's other members are rescaled as PExEasy
#' rescales them. Live PSA also gives each strategy's mean net benefit and
#' probability of being the most cost-effective, the acceptability curve and
#' the EVPI from 0 to twice the threshold, and Live EVPPI the EVPPI at the
#' threshold of every parameter that varies in the PSA and of each parameter
#' group, by the two of [pex_evppi()]'s methods that formulas compute:
#' binning (single parameters) and a linear regression (D384, stage 8; the
#' default smooth regression gives other numbers). With `evsi`, a result of
#' [pex_evsi()] on `psa` for a study that informs one parameter, Live EVSI
#' gives the study's EVSI per person at the threshold for each of its sizes by
#' the Gaussian approximation (Jalal and Alarid-Escudero 2018) with a linear
#' regression of the incremental net benefits on the parameter (its logarithm
#' for the survival designs), the sizes and the study's standard deviation,
#' follow-up and rate as inputs, and PExEasy's own EVSI beside it: an
#' alternative to PExEasy's methods, which follow curves that a straight line
#' does not, so the two differ. The workbook calculates
#' automatically except its data tables, which Excel recalculates when F9 is
#' pressed; until then they hold PExEasy's own results.
#'
#' A model with a budget table also gets Live budget: the budget impact of
#' [pex_budget_impact()], from the people on the budget sheet (rows added in
#' Excel count) and the price changes on their sheet, with each strategy's
#' costs, QALYs and life years per person in each year after starting it,
#' the costs in each year by strategy and category, the life years, QALYs and
#' people in each state, and each scenario of the budget table. The people
#' already in a state at the start are counted as PExEasy's numbers, fixed
#' when the workbook is written.
#'
#' A model whose analysis setting `general_qalys` is set gets Live severity:
#' [pex_severity()]'s QALY shortfall, weight (NICE's weights, which can be
#' changed) and weighted incremental QALYs, ICERs and net benefits. With
#' `dcea` (from [pex_dcea()] without subgroups), Live DCEA shares each
#' strategy's net health benefit among the groups, whose numbers can be
#' changed, and gives the inequality before and after; the aversion at which
#' the welfare change turns sign is PExEasy's number.
#'
#' With `mdp` (from [pex_mdp()] on this Markov model), the workbook has the
#' policy and its values, and the live workbook Live MDP: each strategy's cost
#' and QALYs in each cycle per person starting it in each state, from the
#' strategies' live sheets; the backward induction of [pex_mdp()] (Q, the
#' chosen strategy with its tie rule, each state's value and the margin); and
#' the policy and each strategy followed throughout run forward from the
#' starting shares, with their costs, QALYs and net benefits.
#'
#' With a result of [pex_rl()], the live workbook has Live MDP with a choice in
#' every state and the learned policy run forward too, and Live RL: what the
#' macro PEX_RunRL reads (the seed, the people simulated, the batch, the
#' chances of choosing at random, and each strategy's cost, QALYs and
#' transitions per cycle) and writes (the learned strategy in each state and
#' cycle, the people who met each choice and the learning curve), with the
#' values, the regret and the agreement as formulas. The macro learns the
#' policy again as [pex_rl()] does, with R's random numbers (the
#' Mersenne-Twister seeded as `set.seed()` seeds it), so that it gives
#' PExEasy's own policy and, after a change, the policy PExEasy would learn
#' (D384, stage 10b); the workbook is an .xlsm.
#'
#' With a result of [pex_pomdp()], the live workbook has Live MDP (the best
#' policy if the state were seen and each strategy followed throughout) and
#' Live POMDP: what the macro PEX_RunPOMDP reads (the seed, the beliefs per
#' cycle, the people followed, the chances of what is seen in each state
#' under each strategy, and each strategy's cost, QALYs and transitions per
#' cycle) and writes (the policy's cost, QALYs and standard error, its first
#' choice, the value of its plan at the start, the share of the living on
#' each strategy and the trace), with the values and the value of knowing
#' the state as formulas. The macro works the policy out as [pex_pomdp()]
#' does, step for step and with R's random numbers (D384, stage 10c).
#'
#' Numbers are written in full; missing values are left blank, and values
#' that a spreadsheet has no number for (`Inf`, `NaN`) are written as text.
#' The file is written in base R. A table with more rows or columns than a
#' sheet holds (1,048,575 rows below its header, 16,384 columns) is left out,
#' with a warning and a note on the About sheet, and text longer than a cell
#' holds (32,767 characters) is cut, with a warning.
#'
#' @param model A PExEasy model (see [pex_model()]), a system dynamics model
#'   (see [pex_sd_model()]), a network (see [pex_network()]) or a result of
#'   [pex_access()].
#' @param file Path of the workbook to write, usually ending in `.xlsx`.
#' @param dsa,scenarios,psa Optional results of [pex_run_dsa()],
#'   [pex_run_scenarios()] and [pex_run_psa()] on this version of the model.
#' @param psa_scenarios,psa_subgroups Optional results of
#'   [pex_run_psa_scenarios()] and [pex_run_psa_subgroups()] on this version
#'   of the model: each run's means, net benefits and probabilities of being
#'   the most cost-effective at the threshold.
#' @param price_curve,headroom,implementation Optional results of
#'   [pex_price_curve()], [pex_headroom()] and [pex_implementation()] for
#'   this model, each on a sheet.
#' @param dcea Optional result of [pex_dcea()] for this model: its summary
#'   and its groups.
#' @param mdp Optional result of [pex_mdp()], [pex_pomdp()] or [pex_rl()] for
#'   this model: its tables, and with `live = TRUE` Live MDP for [pex_mdp()]'s,
#'   Live RL for [pex_rl()]'s and Live POMDP for [pex_pomdp()]'s (see
#'   Details).
#' @param template `TRUE` for a template of the model's inputs (see Details).
#' @param live `TRUE` to add the live sheets, which compute the model with Excel
#'   formulas (see Details).
#' @param evsi Optional result of [pex_evsi()] on `psa`, for the live
#'   workbook: its study, as Live EVSI computes it (see Details).
#' @param twoway,threshold Optional results of [pex_twoway()] and
#'   [pex_threshold()] on this model, for the live workbook: run again on Live
#'   two-way and Live threshold (see Details).
#' @param subgroups Optional result of [pex_run_subgroups()] on this version
#'   of the model: its results on a sheet, and for the live workbook run again
#'   on Live subgroups (see Details).
#' @return `file`, invisibly: the name it was written to, an .xlsm for a
#'   workbook with macros.
#' @seealso [pex_report()] for a report of the model and its analyses,
#'   [pex_write_json()] for the model file that PExEasy opens again,
#'   [pex_read_xlsx()] to read a workbook's inputs back.
#' @examples
#' file <- tempfile(fileext = ".xlsx")
#' pex_write_xlsx(pex_example("hiv"), file)
#' @export
pex_write_xlsx <- function(model, file, dsa = NULL, scenarios = NULL, psa = NULL,
                           psa_scenarios = NULL, psa_subgroups = NULL, dcea = NULL,
                           template = FALSE, price_curve = NULL, headroom = NULL,
                           implementation = NULL, mdp = NULL, live = FALSE, evsi = NULL,
                           twoway = NULL, threshold = NULL, subgroups = NULL) {
  if (!is.character(file) || length(file) != 1L || is.na(file) || !nzchar(file)) {
    stop("pex_write_xlsx(): 'file' must be the path of a file, as one piece of text.",
         call. = FALSE)
  }
  if (!is.logical(live) || length(live) != 1L || is.na(live)) {
    stop("pex_write_xlsx(): 'live' must be TRUE or FALSE.", call. = FALSE)
  }
  # A system dynamics model has a workbook of its own (D384).
  if (inherits(model, "pex_sd_model")) {
    if (isTRUE(template) || !all(vapply(list(dsa, scenarios, psa, psa_scenarios, psa_subgroups,
                                             dcea, price_curve, headroom, implementation, mdp,
                                             evsi, twoway, threshold, subgroups),
                                        is.null, logical(1)))) {
      stop("pex_write_xlsx(): a system dynamics model's workbook takes only 'model', 'file' ",
           "and 'live'.", call. = FALSE)
    }
    writeBin(.pex_sd_xlsx(model, live), file)
    return(invisible(file))
  }
  # So has an access to care result, with its live sheets (D384, stage 10a); a
  # road network or the facilities' capacities make it an .xlsm, its macro
  # computing them.
  if (inherits(model, "pex_access")) {
    bytes <- .pex_access_xlsx(model, live)
    if (isTRUE(attr(bytes, "macros")) && !grepl("\\.xlsm$", file, ignore.case = TRUE)) {
      file <- paste0(sub("\\.xlsx$", "", file, ignore.case = TRUE), ".xlsm")
      message("pex_write_xlsx(): the live workbook has the access macro, so it is written as ",
              file, ".")
    }
    writeBin(as.vector(bytes), file)
    return(invisible(file))
  }
  # So has a Bayesian network or influence diagram (D384).
  if (inherits(model, "pex_network")) {
    if (isTRUE(template) || !all(vapply(list(dsa, scenarios, psa, psa_scenarios, psa_subgroups,
                                             dcea, price_curve, headroom, implementation, mdp,
                                             evsi, twoway, threshold, subgroups),
                                        is.null, logical(1)))) {
      stop("pex_write_xlsx(): a network's workbook takes only 'model', 'file' and 'live'.",
           call. = FALSE)
    }
    writeBin(.pex_net_xlsx(model, live), file)
    return(invisible(file))
  }
  model <- .pex_read_model(model, "pex_write_xlsx")
  if (isTRUE(template)) {
    if (live) stop("pex_write_xlsx(): a template has no live sheets; leave out live = TRUE.",
                   call. = FALSE)
    writeBin(.pex_xlsx(.pex_xlsx_template_sheets(model)), file)
    return(invisible(file))
  }
  .pex_check_analyses(model, "pex_write_xlsx", dsa, scenarios, psa, NULL, NULL,
                      subgroups = subgroups)
  .pex_check_psa_runs(psa_scenarios, psa_subgroups, model, "pex_write_xlsx")
  .pex_check_dcea_result(dcea, model, "pex_write_xlsx")
  .pex_check_price_results(price_curve, headroom, implementation, model, "pex_write_xlsx")
  if (!is.null(mdp) && !inherits(mdp, c("pex_mdp", "pex_pomdp", "pex_rl"))) {
    stop("pex_write_xlsx(): 'mdp' must be a result of pex_mdp(), pex_pomdp() or pex_rl() for ",
         "this model.", call. = FALSE)
  }
  if (!is.null(evsi) && !(is.data.frame(evsi) && !is.null(attr(evsi, "design")) &&
                          !is.null(psa))) {
    stop("pex_write_xlsx(): 'evsi' must be a result of pex_evsi() on 'psa', given too.",
         call. = FALSE)
  }
  if (!is.null(twoway) && !(inherits(twoway, "pex_twoway") &&
                            all(c(twoway$x, twoway$y) %in% model$parameters$name) &&
                            identical(twoway$model$strategies$name, model$strategies$name))) {
    stop("pex_write_xlsx(): 'twoway' must be a result of pex_twoway() on this model.",
         call. = FALSE)
  }
  if (!is.null(threshold) &&
      !(inherits(threshold, "pex_threshold") &&
        threshold$parameter %in% model$parameters$name &&
        all(c(threshold$intervention, threshold$comparator) %in% model$strategies$name))) {
    stop("pex_write_xlsx(): 'threshold' must be a result of pex_threshold() on this model.",
         call. = FALSE)
  }
  res <- pex_run(model)
  bytes <- .pex_xlsx_workbook(model, res, dsa, scenarios, psa,
                              extra = list(psa_scenarios = psa_scenarios,
                                           psa_subgroups = psa_subgroups, dcea = dcea,
                                           price_curve = price_curve, headroom = headroom,
                                           implementation = implementation, mdp = mdp,
                                           evsi = evsi, twoway = twoway,
                                           threshold = threshold, subgroups = subgroups),
                              live = live)
  # A workbook with macro functions is an .xlsm, which Excel opens only by
  # that extension.
  if (isTRUE(attr(bytes, "macros")) && !grepl("\\.xlsm$", file, ignore.case = TRUE)) {
    file <- paste0(sub("\\.xlsx$", "", file, ignore.case = TRUE), ".xlsm")
    message("pex_write_xlsx(): the live workbook has macros, so it is written as ", file, ".")
  }
  writeBin(as.vector(bytes), file)
  invisible(file)
}

# The bytes of the workbook of `model`, with its base-case results `res`
# (NULL when there are none, and `note` says why) and the analyses given;
# `extra` holds the PSAs of every scenario and subgroup and the distributional
# analysis.
.pex_xlsx_workbook <- function(model, res, dsa = NULL, scenarios = NULL, psa = NULL,
                               note = NULL, extra = list(), live = FALSE) {
  sheets <- .pex_xlsx_sheets(model, res, dsa, scenarios, psa, note, extra)
  if (!isTRUE(live)) return(.pex_xlsx(sheets))
  # The live sheets (D384) compute the model of the analyses, after the
  # sheets of values; About says what each holds.
  x <- .pex_xlsx_live(.pex_without_excluded(model, "pex_write_xlsx"), names(sheets),
                      sheets$Settings, dsa, psa, extra$dcea, extra$mdp, extra$evsi,
                      extra$twoway, extra$threshold, scenarios, extra$subgroups)
  sheets$About <- rbind(sheets$About, data.frame(
    Item = c("Live sheets", names(x$about)),
    Value = c(paste("The sheets whose names start with Live compute the base case with Excel",
                    "formulas, as PExEasy does: change an input on the parameters, tables or",
                    "states sheet, a discount rate or the threshold in Settings, and they follow.",
                    "pex_read_xlsx() reads the inputs back."), unname(x$about))))
  # A model that needs the macro functions (D384, stage 5b) or a simulation's
  # macro (stage 6) gets the VBA project, and the modules' code as text to
  # paste in where it does not load.
  modules <- x$vba
  if (.pex_vba_used(x$sheets)) modules <- c(list(PExEasy = .pex_vba_code), modules)
  if (length(modules) == 0L) return(.pex_xlsx(c(sheets, x$sheets), x$names))
  sheets$About <- rbind(sheets$About, data.frame(
    Item = "Macro code", Value = .pex_vba_about(names(modules))))
  code <- unlist(lapply(names(modules), \(m) c(paste0("' The module ", m), modules[[m]], "")),
                 use.names = FALSE)
  out <- .pex_xlsx(c(sheets, x$sheets, list(`Macro code` = data.frame(Code = code))),
                   x$names, vba = .pex_vba_project(modules))
  structure(out, macros = TRUE)
}

# The sheets of the workbook, a named list of data frames: About first, which
# says what each other sheet holds and which were left out for their size
# (with `limit`; the JSON of the results has no limit, item 235).
.pex_xlsx_sheets <- function(model, res, dsa, scenarios, psa, note, extra = list(),
                             limit = TRUE) {
  sheets <- list()
  about <- character()
  add <- function(name, df, what) {
    if (is.null(df) || nrow(df) == 0L) return()
    if (limit && !.pex_xlsx_fits(df)) {
      left <- paste0("Left out: its ", nrow(df), " rows and ", length(df), " columns are ",
                     "more than a sheet holds (1,048,575 rows below the header, 16,384 ",
                     "columns). The app's CSV downloads and R hold it.")
      warning("pex_write_xlsx(): the sheet '", name, "' was left out: it has more rows or ",
              "columns than a sheet holds.", call. = FALSE)
      about[[name]] <<- left
      return()
    }
    sheets[[name]] <<- df
    about[[name]] <<- what
  }
  add("Settings", .pex_xlsx_settings(model), "The model's settings and those of its analyses.")
  # Confidential values are left out of the inputs and the samples (D277).
  hidden <- model$parameters$name[model$parameters$confidential %in% TRUE]
  shown <- if (length(hidden)) pex_redact(model) else model
  for (s in .pex_sections) {
    add(s, shown[[s]], paste("Inputs:", .pex_change_sections[[s]]))
  }
  type <- model$type
  if (!is.null(res)) {
    sm <- summary(res)
    add("Results", res$summary, paste0("Each strategy's results (costs in ",
                                       model$settings$currency, ")."))
    add("Compared", sm$pairwise, paste0("Each strategy compared with ", sm$comparator,
                                        ", at a threshold of ", .pex_money(sm$wtp, sm$currency),
                                        " per QALY."))
    add("Incremental", sm$incremental, "The full incremental analysis.")
    add("Costs by category", res$costs_by_category, "Each strategy's costs by category.")
    if (is.data.frame(res$natural_outcomes)) {
      add("Outcomes", pex_outcomes(res),
          paste0("Each strategy's outcomes counted in their own units and the cost of each ",
                 "one avoided or gained (D255)."))
    }
    if (is.data.frame(res$by_state)) {
      add("By state", res$by_state, "Each strategy's results by health state.")
    }
    if (is.data.frame(res$resources)) {
      add("Resource use", res$resources,
          paste("The use of each resource of units that a strategy's patients share, over",
                "time from the start to its last change; times in years (D339)."))
    }
    if (type %in% c("markov", "psm")) {
      times <- .pex_cycle_times(model$settings)
      trace <- do.call(rbind, lapply(names(res$trace), function(s) {
        tr <- res$trace[[s]]
        data.frame(strategy = s, cycle = seq_len(nrow(tr)) - 1L,
                   time = times[seq_len(nrow(tr))], tr, check.names = FALSE)
      }))
      add("Trace", trace, paste("The share of the cohort in each state at the start of each",
                                "cycle (time in years); cycle 0 is the start."))
      cycles <- do.call(rbind, lapply(names(res$cycles), function(s) {
        data.frame(strategy = s, res$cycles[[s]], check.names = FALSE)
      }))
      add("Cycles", cycles, paste("Each strategy's results in each cycle, without and with",
                                  "discounting (time in years at the start of the cycle)."))
    }
    if (is.data.frame(res$paths)) add("Paths", res$paths, "The paths of the decision tree.")
    if (is.data.frame(res$patients)) {
      add("Patients", res$patients, "Each simulated patient's outcomes.")
    }
    if (nrow(res$checks) > 0L) {
      add("Checks", as.data.frame(unclass(res$checks)),
          "The warnings and notes of the checks of the model and its results.")
    }
  }
  if (!is.null(dsa)) {
    add("DSA", dsa$runs,
        "The one-way sensitivity analysis: each parameter at its low and high value.")
  }
  if (!is.null(scenarios)) add("Scenario results", scenarios$runs, "The results of each scenario.")
  if (!is.null(extra$subgroups)) {
    add("Subgroup results", extra$subgroups$runs,
        "The results of each subgroup and of the population, the subgroups weighted by their shares.")
  }
  if (!is.null(psa)) {
    # A PSA made elsewhere may have a parameter with the name of another
    # column, which as.data.frame() refuses: its sheet is left out with the
    # reason.
    samples <- tryCatch(as.data.frame(psa), error = conditionMessage)
    if (!is.character(samples)) samples <- samples[setdiff(names(samples), hidden)]
    if (is.character(samples)) {
      about[["PSA samples"]] <- paste("Left out:", samples)
    } else {
      add("PSA samples", samples, "Each PSA sample's parameters and results.")
    }
  }
  if (!is.null(extra$psa_scenarios)) {
    add("PSA by scenario", summary(extra$psa_scenarios)$table,
        paste("The PSA of the base case and of every scenario: each strategy's means, net",
              "benefit against the comparator and probability of being the most",
              "cost-effective at the threshold."))
  }
  if (!is.null(extra$psa_subgroups)) {
    add("PSA by subgroup", summary(extra$psa_subgroups)$table,
        paste("The PSA of the base case, of every subgroup and of their population: each",
              "strategy's means, net benefit and probability of being the most",
              "cost-effective at the threshold."))
  }
  if (!is.null(extra$dcea)) {
    add("DCEA", extra$dcea$summary,
        paste("The distributional cost-effectiveness analysis: each strategy's health gained,",
              "lost elsewhere and net, weighted for equity, and its place on the",
              "equity-efficiency impact plane."))
    add("DCEA groups", extra$dcea$groups,
        "Each group's shares, gains, losses and net health benefit, for each strategy.")
  }
  x <- extra$mdp
  if (inherits(x, "pex_mdp")) {
    add("MDP policy", x$policy,
        paste("The best policy (pex_mdp()): the strategy chosen in each state and cycle and its",
              "margin over the next best, in net benefit per person from that cycle on."))
    add("MDP values", x$values,
        paste("The cost, QALYs and net benefit of the best policy and of each strategy",
              "followed throughout."))
  } else if (inherits(x, "pex_pomdp")) {
    add("POMDP values", x$values,
        paste("The best policy by what is seen (pex_pomdp()), the policy if the states were",
              "seen and each strategy followed throughout: cost, QALYs, net benefit."))
    add("POMDP shares", x$shares, "The share of the cohort on each strategy in each cycle.")
    add("POMDP trace", data.frame(cycle = seq_len(nrow(x$trace)) - 1L, x$trace,
                                  check.names = FALSE),
        "The cohort's shares in each state under the policy.")
  } else if (inherits(x, "pex_rl")) {
    add("RL policy", x$policy,
        paste("The policy learned by simulation (pex_rl()): the strategy in each state and",
              "cycle and the people who reached it."))
    add("RL values", x$values,
        "The learned policy's and the best policy's cost, QALYs and net benefit.")
    add("RL learning", x$curve, "The policy's net benefit as the episodes went on.")
  }
  if (!is.null(extra$price_curve)) {
    x <- extra$price_curve
    add("Prices", x$curve,
        paste0("The probability that ", x$strategy, " is the most cost-effective at each ",
               "price (parameter ", x$parameter, ") and threshold, from the ", x$n_sim,
               " samples of the PSA."))
    add("Value-based prices", x$vbp,
        paste("At each threshold, the price at which the expected net benefit of", x$strategy,
              "equals the best of the others', and the price with a 50% probability."))
  }
  if (!is.null(extra$headroom)) {
    h <- extra$headroom
    best <- attr(h, "best")
    add("Headroom", h,
        paste0("The value-based price of ", attr(h, "strategy"), " (price: parameter ",
               attr(h, "parameter"), ") from the base case",
               if (length(best)) paste0(", and its headroom with ", .pex_best_text(best)),
               "."))
  }
  if (!is.null(extra$implementation)) {
    v <- extra$implementation
    add("Implementation", v,
        paste0("The value of perfect implementation, with the strategies in use now: ",
               .pex_shares_text(attr(v, "shares")), "; ",
               .pex_people_text(attr(v, "population")), "."))
  }
  items <- data.frame(
    Item = c("Model", "Description", "Type", "Written", "Results", names(about)),
    Value = c(model$name, model$description, unname(.pex_type_labels[type]),
              paste0(format(Sys.time(), "%Y-%m-%d %H:%M"), " with PExEasy ", .pex_version()),
              if (is.null(res)) note else "The base case, with the analyses below.",
              unname(about)))
  c(list(About = items), sheets)
}

#' Write every table of results to a JSON file
#'
#' Writes the model's results to one JSON file for dashboards and scripts in
#' other software (item 235): the tables of [pex_write_xlsx()]'s workbook (the
#' settings, the inputs, each strategy's results, the comparisons, the full
#' incremental analysis, the costs by category, the results by state, the
#' trace and each cycle, a tree's paths or a simulation's patients, the
#' checks, and the analyses given), each an array of rows named by its
#' columns, with a description of each table. Values that JSON has no number
#' for (missing, `Inf`) are `null`; confidential values are left out, as in the
#' workbook. It needs the jsonlite package.
#'
#' @inheritParams pex_write_xlsx
#' @param model A PExEasy model (see [pex_model()]).
#' @param file Path of the file to write, usually ending in `.json`.
#' @return `file`, invisibly.
#' @seealso [pex_write_xlsx()], [pex_write_json()] for the model file that
#'   PExEasy opens again.
#' @examples
#' if (requireNamespace("jsonlite", quietly = TRUE)) {
#'   file <- tempfile(fileext = ".json")
#'   pex_write_results_json(pex_example("hiv"), file)
#'   names(jsonlite::fromJSON(file)$tables)
#' }
#' @export
pex_write_results_json <- function(model, file, dsa = NULL, scenarios = NULL, psa = NULL,
                                   psa_scenarios = NULL, psa_subgroups = NULL, dcea = NULL,
                                   price_curve = NULL, headroom = NULL, implementation = NULL) {
  fn <- "pex_write_results_json"
  model <- .pex_read_model(model, fn)
  if (!requireNamespace("jsonlite", quietly = TRUE)) {
    stop(fn, "(): the jsonlite package is needed: install.packages(\"jsonlite\").",
         call. = FALSE)
  }
  if (!is.character(file) || length(file) != 1L || is.na(file) || !nzchar(file)) {
    stop(fn, "(): 'file' must be the path of a file, as one piece of text.", call. = FALSE)
  }
  .pex_check_analyses(model, fn, dsa, scenarios, psa, NULL, NULL)
  .pex_check_psa_runs(psa_scenarios, psa_subgroups, model, fn)
  .pex_check_dcea_result(dcea, model, fn)
  .pex_check_price_results(price_curve, headroom, implementation, model, fn)
  res <- pex_run(model)
  text <- .pex_results_json(model, res, dsa, scenarios, psa, NULL,
                            list(psa_scenarios = psa_scenarios, psa_subgroups = psa_subgroups,
                                 dcea = dcea, price_curve = price_curve, headroom = headroom,
                                 implementation = implementation))
  writeLines(text, file, useBytes = TRUE)
  invisible(file)
}

# The text of the JSON of the results (item 235): the workbook's tables without
# its size limit, the About sheet's rows as the tables' descriptions.
.pex_results_json <- function(model, res, dsa, scenarios, psa, note, extra) {
  sheets <- .pex_xlsx_sheets(model, res, dsa, scenarios, psa, note, extra, limit = FALSE)
  about <- sheets$About
  tables <- sheets[names(sheets) != "About"]
  # Tables as plain data frames of atomic columns, rows named by nothing.
  tables <- lapply(tables, function(df) {
    df <- as.data.frame(df, stringsAsFactors = FALSE)
    df[] <- lapply(df, \(v) if (is.factor(v)) as.character(v) else as.vector(v))
    row.names(df) <- NULL
    df
  })
  head <- c("Model", "Description", "Type", "Written", "Results")
  info <- stats::setNames(as.list(about$Value[match(head, about$Item)]),
                          c("model", "description", "type", "written", "results"))
  described <- about[!about$Item %in% head, , drop = FALSE]
  out <- c(list(format = "PExEasy results", pexeasy = .pex_version()), info,
           list(descriptions = stats::setNames(as.list(described$Value), described$Item),
                tables = tables))
  enc2utf8(as.character(jsonlite::toJSON(out, dataframe = "rows", auto_unbox = TRUE,
                                         digits = NA, na = "null", null = "null",
                                         pretty = TRUE)))
}

# The types of model as the About sheet names them, which pex_read_xlsx()
# reads back (D322).
.pex_type_labels <- c(markov = "Markov cohort model", psm = "Partitioned survival model",
                      decision_tree = "Decision tree", des = "Patient-level simulation")

# The parts of the inputs that a template of each type of model has (D322).
.pex_template_sections <- list(
  markov = c("states", "strategies", "cost_categories", "natural_outcomes", "parameters",
             "correlations", "constraints", "dirichlet", "calculations", "tables", "transitions",
             "initial_shares", "state_values", "entry_values", "start_values", "scenarios",
             "subgroups", "subgroup_values"),
  psm = c("states", "strategies", "cost_categories", "natural_outcomes", "parameters",
          "correlations", "constraints", "calculations", "tables", "curves", "state_values",
          "entry_values", "start_values", "scenarios", "subgroups", "subgroup_values"),
  decision_tree = c("strategies", "cost_categories", "natural_outcomes", "parameters",
                    "correlations", "constraints", "calculations", "tables", "nodes", "node_values",
                    "scenarios", "subgroups", "subgroup_values"),
  des = c("strategies", "cost_categories", "parameters", "correlations", "constraints",
          "calculations", "tables", "items", "events", "reactions", "outcomes", "resources",
          "timed_changes", "patient_data", "scenarios"))

# The sheets of a template (D322): About, which says how to fill it in,
# Settings, and every part of the inputs of the model's type, the empty ones
# with their column names. Confidential values are left out (D277).
.pex_xlsx_template_sheets <- function(model) {
  hidden <- model$parameters$name[model$parameters$confidential %in% TRUE]
  shown <- if (length(hidden)) pex_redact(model) else model
  parts <- .pex_template_sections[[model$type]]
  about <- data.frame(
    Item = c("Model", "Description", "Type", "Written", "How to use", parts),
    Value = c(model$name, model$description, unname(.pex_type_labels[model$type]),
              paste0(format(Sys.time(), "%Y-%m-%d %H:%M"), " with PExEasy ", .pex_version()),
              paste("Fill in the sheets, one row per item, keeping their names and their",
                    "columns, then read the workbook back: Start > Import a model from",
                    "files, or pex_read_xlsx() in R. Leave out the sheets you do not need."),
              vapply(parts, \(s) paste("Inputs:", .pex_change_sections[[s]]), character(1))))
  sheets <- list(About = about, Settings = .pex_xlsx_settings(model))
  for (s in parts) sheets[[s]] <- shown[[s]]
  sheets
}

# The model's settings, then those of its analyses: a value is a number when
# it is one, else text, with the values of a list joined by commas.
.pex_xlsx_settings <- function(model) {
  value_of <- function(v) {
    if (length(v) == 0L) return(NA)
    if (is.numeric(v) && length(v) == 1L) return(v)
    paste(as.character(v), collapse = ", ")
  }
  groups <- list(model = model$settings, analyses = model$analysis_settings)
  out <- lapply(names(groups), function(g) {
    s <- groups[[g]]
    if (length(s) == 0L) return(NULL)
    data.frame(group = g, setting = names(s), value = I(lapply(s, value_of)),
               row.names = NULL)
  })
  do.call(rbind, out)
}

# Whether a sheet holds the data frame `df` below a header row.
.pex_xlsx_fits <- function(df) nrow(df) <= 1048575L && length(df) <= 16384L

# The letters of spreadsheet columns 1, 2, ...: A to Z, then AA to ZZ, then
# AAA onwards.
.pex_xlsx_columns <- function(k) {
  out <- character(length(k))
  k <- as.integer(k)
  while (any(k > 0L)) {
    left <- k > 0L
    r <- (k[left] - 1L) %% 26L
    out[left] <- paste0(LETTERS[r + 1L], out[left])
    k[left] <- (k[left] - 1L) %/% 26L
  }
  out
}

# Text for a cell: UTF-8, at most the 32,767 characters a cell holds, escaped
# for XML without the control characters that XML 1.0 cannot hold.
.pex_xlsx_text <- function(x) {
  x <- .pex_utf8(as.character(x))
  long <- !is.na(x) & nchar(x, type = "chars", allowNA = TRUE) > 32767L
  if (any(long, na.rm = TRUE)) {
    long[is.na(long)] <- FALSE
    x[long] <- substr(x[long], 1L, 32767L)
    warning("pex_write_xlsx(): text longer than the 32,767 characters a cell holds was cut.",
            call. = FALSE)
  }
  .pex_docx_text(x)
}

# The cells of one column, `refs` their references (such as "B2"): numbers
# in full, TRUE and FALSE as such, text inline (a cell of text is never read
# as a formula), Inf, -Inf and NaN as text, and NA as no cell. A list column
# holds a number or text in each row.
.pex_xlsx_cells <- function(v, refs) {
  text_cell <- function(ref, text) {
    paste0("<c r=\"", ref, "\" t=\"inlineStr\"><is><t xml:space=\"preserve\">", text,
           "</t></is></c>")
  }
  if (is.factor(v)) v <- as.character(v)
  if (is.list(v)) {
    one_number <- vapply(v, \(e) is.numeric(e) && length(e) == 1L, logical(1))
    num <- rep(NA_real_, length(v))
    num[one_number] <- as.double(unlist(v[one_number]))
    txt <- rep(NA_character_, length(v))
    other <- !one_number & lengths(v) > 0L
    txt[other] <- vapply(v[other], \(e) paste(as.character(e), collapse = ", "), character(1))
    out <- .pex_xlsx_cells(num, refs)
    out[!is.na(txt)] <- .pex_xlsx_cells(txt[!is.na(txt)], refs[!is.na(txt)])
    return(out)
  }
  if (is.logical(v)) {
    out <- paste0("<c r=\"", refs, "\" t=\"b\"><v>", as.integer(v), "</v></c>")
    out[is.na(v)] <- ""
    return(out)
  }
  if (is.numeric(v)) {
    v <- as.double(v)
    out <- paste0("<c r=\"", refs, "\"><v>", sprintf("%.17g", v), "</v></c>")
    out[is.na(v)] <- ""
    special <- is.nan(v) | is.infinite(v)
    out[special] <- text_cell(refs[special], ifelse(is.nan(v[special]), "NaN",
                                                    ifelse(v[special] > 0, "Inf", "-Inf")))
    return(out)
  }
  v <- as.character(v)
  out <- text_cell(refs, .pex_xlsx_text(v))
  out[is.na(v)] <- ""
  out
}

# The XML of a sheet of the data frame `df`, as a list of raw vectors (rows
# are written 5,000 at a time to hold memory down): a bold header row that
# stays in view, and columns about as wide as their first values.
.pex_xlsx_sheet <- function(df) {
  k <- length(df)
  n <- nrow(df)
  cols <- .pex_xlsx_columns(seq_len(k))
  width <- vapply(seq_len(k), function(j) {
    v <- utils::head(df[[j]], 100L)
    v <- if (is.numeric(v)) format(signif(v, 7), trim = TRUE) else as.character(unlist(v))
    w <- c(nchar(names(df)[j], type = "chars", allowNA = TRUE),
           nchar(v, type = "chars", allowNA = TRUE))
    min(60, max(8, max(w, na.rm = TRUE) + 2))
  }, numeric(1))
  header <- paste0("<c r=\"", cols, "1\" t=\"inlineStr\" s=\"1\"><is><t xml:space=\"preserve\">",
                   .pex_xlsx_text(names(df)), "</t></is></c>", collapse = "")
  head <- paste0(
    .pex_xml_head,
    "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" ",
    "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">",
    "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" ",
    "activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>",
    "<cols>", paste0("<col min=\"", seq_len(k), "\" max=\"", seq_len(k), "\" width=\"", width,
                     "\" customWidth=\"1\"/>", collapse = ""), "</cols>",
    "<sheetData><row r=\"1\">", header, "</row>")
  chunks <- list(charToRaw(enc2utf8(head)))
  for (first in if (n > 0L) seq(1L, n, by = 5000L)) {
    rows <- first:min(n, first + 4999L)
    r <- rows + 1L
    cells <- lapply(seq_len(k), function(j) .pex_xlsx_cells(df[[j]][rows], paste0(cols[j], r)))
    text <- paste0("<row r=\"", r, "\">", do.call(paste0, cells), "</row>", collapse = "")
    chunks[[length(chunks) + 1L]] <- charToRaw(enc2utf8(text))
  }
  c(chunks, list(charToRaw("</sheetData></worksheet>")))
}

# The bytes of a workbook of `sheets`, a named list of data frames and live
# sheets (D384): each name 1 to 31 characters, without []:*?/\, and unique
# whatever its case, as Excel asks. `defined` holds the names of cells of the
# live sheets (name and reference); a workbook with live sheets is
# recalculated when it opens.
.pex_xlsx <- function(sheets, defined = NULL, vba = NULL) {
  names <- names(sheets)
  if (is.null(names) || any(!nzchar(names) | nchar(names) > 31L) ||
      any(grepl("[]*?:/\\\\[]", names)) || anyDuplicated(tolower(names))) {
    stop("A workbook's sheets need names of 1 to 31 characters, without []:*?/\\, ",
         "unique whatever their case.", call. = FALSE)
  }
  live <- any(vapply(sheets, is.environment, TRUE))
  # Data tables (the live DSA and PSA) recalculate on F9 only, so that typing
  # stays fast (D384).
  tables <- any(vapply(sheets, \(sh) is.environment(sh) && length(sh$tables) > 0L, TRUE))
  k <- seq_along(sheets)
  ns <- "http://schemas.openxmlformats.org/"
  rel <- paste0(ns, "officeDocument/2006/relationships/")
  types <- paste0(
    .pex_xml_head, "<Types xmlns=\"", ns, "package/2006/content-types\">",
    "<Default Extension=\"rels\" ",
    "ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>",
    "<Default Extension=\"xml\" ContentType=\"application/xml\"/>",
    if (!is.null(vba)) {
      "<Default Extension=\"bin\" ContentType=\"application/vnd.ms-office.vbaProject\"/>"
    },
    "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/",
    if (is.null(vba)) "vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>" else {
      "vnd.ms-excel.sheet.macroEnabled.main+xml\"/>"
    },
    "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/",
    "vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/>",
    paste0("<Override PartName=\"/xl/worksheets/sheet", k, ".xml\" ContentType=\"application/",
           "vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>", collapse = ""),
    "</Types>")
  package_rels <- paste0(
    .pex_xml_head, "<Relationships xmlns=\"", ns, "package/2006/relationships\">",
    "<Relationship Id=\"rId1\" Type=\"", rel, "officeDocument\" Target=\"xl/workbook.xml\"/>",
    "</Relationships>")
  workbook <- paste0(
    .pex_xml_head, "<workbook xmlns=\"", ns, "spreadsheetml/2006/main\" xmlns:r=\"", ns,
    "officeDocument/2006/relationships\">",
    if (!is.null(vba)) "<workbookPr codeName=\"ThisWorkbook\"/>", "<sheets>",
    paste0("<sheet name=\"", .pex_xlsx_text(names), "\" sheetId=\"", k, "\" r:id=\"rId", k,
           "\"/>", collapse = ""),
    "</sheets>",
    if (length(defined) && nrow(defined)) {
      paste0("<definedNames>", paste0("<definedName name=\"", .pex_docx_text(defined$name), "\">",
                                      .pex_docx_text(defined$ref), "</definedName>", collapse = ""),
             "</definedNames>")
    },
    if (live) paste0("<calcPr calcId=\"191029\"", if (tables) " calcMode=\"autoNoTable\"",
                     " fullCalcOnLoad=\"1\"/>"), "</workbook>")
  workbook_rels <- paste0(
    .pex_xml_head, "<Relationships xmlns=\"", ns, "package/2006/relationships\">",
    paste0("<Relationship Id=\"rId", k, "\" Type=\"", rel, "worksheet\" ",
           "Target=\"worksheets/sheet", k, ".xml\"/>", collapse = ""),
    "<Relationship Id=\"rId", length(k) + 1L, "\" Type=\"", rel, "styles\" ",
    "Target=\"styles.xml\"/>",
    if (!is.null(vba)) {
      paste0("<Relationship Id=\"rId", length(k) + 2L, "\" Type=\"http://schemas.microsoft.com/",
             "office/2006/relationships/vbaProject\" Target=\"vbaProject.bin\"/>")
    },
    "</Relationships>")
  # Style 0 is the default; style 1 is bold, for the headers. Live sheets
  # have more (.pex_xl_style).
  styles <- if (live) .pex_xl_styles_xml() else paste0(
    .pex_xml_head, "<styleSheet xmlns=\"", ns, "spreadsheetml/2006/main\">",
    "<fonts count=\"2\"><font><sz val=\"11\"/><name val=\"Calibri\"/></font>",
    "<font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font></fonts>",
    "<fills count=\"2\"><fill><patternFill patternType=\"none\"/></fill>",
    "<fill><patternFill patternType=\"gray125\"/></fill></fills>",
    "<borders count=\"1\"><border><left/><right/><top/><bottom/><diagonal/></border>",
    "</borders><cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" ",
    "borderId=\"0\"/></cellStyleXfs><cellXfs count=\"2\">",
    "<xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>",
    "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>",
    "</cellXfs><cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/>",
    "</cellStyles></styleSheet>")
  parts <- list(`[Content_Types].xml` = types, `_rels/.rels` = package_rels,
                `xl/workbook.xml` = workbook, `xl/_rels/workbook.xml.rels` = workbook_rels,
                `xl/styles.xml` = styles)
  parts <- lapply(parts, \(x) charToRaw(enc2utf8(x)))
  sheet_parts <- lapply(sheets, function(x) {
    if (is.environment(x)) .pex_xl_sheet_xml(x) else .pex_xlsx_sheet(x)
  })
  names(sheet_parts) <- paste0("xl/worksheets/sheet", k, ".xml")
  .pex_zip_raw(c(parts, sheet_parts, if (!is.null(vba)) list(`xl/vbaProject.bin` = vba)))
}

# The workbook of an access to care result (pex_access()), as raw bytes: its
# tables as numbers (D384, stage 4f).
.pex_access_xlsx <- function(a, live = FALSE) {
  times <- data.frame(area = rownames(a$times) %||% seq_len(nrow(a$times)), a$times,
                      check.names = FALSE, row.names = NULL)
  sheets <- list(Overall = a$overall, `By region` = a$by_region, Assignment = a$assignment,
                 `Travel times` = times, `Patient data` = a$patient_data)
  sheets <- Filter(\(d) !is.null(d) && nrow(d) > 0L, sheets)
  about <- c(Overall = "The share of the people within the threshold and the travel times.",
             `By region` = "The same for each region.",
             Assignment = "Each area's facility and its travel time.",
             `Travel times` = "The travel time in minutes from each area to each facility.",
             `Patient data` = "Each area's weight and travel time, for a simulation.")
  head <- data.frame(
    Item = c("Type", "Written", "Threshold (minutes)", names(sheets)),
    Value = c("Access to care", paste0(format(Sys.time(), "%Y-%m-%d %H:%M"), " with PExEasy ",
                                       .pex_version()),
              format(a$threshold), unname(about[names(sheets)])))
  if (!isTRUE(live)) return(.pex_xlsx(c(list(About = head), sheets)))
  x <- .pex_access_live(a, c("About", names(sheets)))
  head <- rbind(head, data.frame(
    Item = c("Live sheets", names(x$about)),
    Value = c(paste("The sheets whose names start with Live compute the access to care with",
                    "Excel formulas, as PExEasy does: change an input on Live places and Live",
                    "access follows."), unname(x$about))))
  if (is.null(x$vba)) return(.pex_xlsx(c(list(About = head), sheets, x$sheets), x$names))
  modules <- list(PExEasyAccess = x$vba)
  head <- rbind(head, data.frame(Item = "Macro code", Value = .pex_vba_about(names(modules))))
  out <- .pex_xlsx(c(list(About = head), sheets, x$sheets,
                     list(`Macro code` = data.frame(Code = c("' The module PExEasyAccess",
                                                             x$vba)))),
                   x$names, vba = .pex_vba_project(modules))
  structure(out, macros = TRUE)
}
