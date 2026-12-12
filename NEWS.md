# WARDEN (development version)

* PEx Easy is a new point-and-click browser app and R interface for building, checking and running Markov cohort (discrete-time, discrete-state) and partitioned survival cost-effectiveness models, with deterministic, one-way and probabilistic sensitivity analyses. `shiny` (>= 1.11.0), `bslib` and `jsonlite` are new suggested packages, needed only by the app and for saving models; `graphics` and `grDevices` (part of base R) are now imported.
* PEx Easy also runs in the web browser with nothing to install. `tools/build_pexeasy_web.R` builds it as a static web app with Shinylive and webR, and the pkgdown workflow publishes it at `app/` on the package website, linked from the menu. Its *Share as a link* card creates links that open a model in it.
* The new article *PEx Easy: checks against published models and other R packages* compares PEx Easy, number by number, with the published HIV, hip replacement and Sick-Sicker analyses, with WARDEN's discrete event simulation engine (as a cohort and as microsimulations, one of them with a risk that depends on the time spent in a state) and with heemod (including its `state_time`, survival curves, partitioned survival models and open cohorts for the budget impact), hesim (including a PSA with correlated parameters and partitioned survival models), flexsurv (survival curves read from its fits and fitted by PEx Easy), mgcv (the EVPPI regression), dampack and BCEA, and explains the conventions that make tools disagree. `tools/pex_crossvalidate.R` reruns every comparison.
* In the PEx Easy app, "Add a copy" on the Strategies page copies any strategy, with all its transitions and values, under a new name, to model a new treatment that resembles an existing one.
* In the PEx Easy app, the new step 6a *Fit survival curves* fits survival curves without code, to patient data read from a CSV or tab-separated file or to patient data rebuilt from a published Kaplan-Meier curve whose points and numbers at risk are pasted in. It lists the curves by AIC with a plot of the curves or of their hazards to the end of the time horizon, or of the groups' log cumulative hazards, and adds the chosen curve's parameters and correlations to the model, with or without its formula as the curve of a state or as a transition. It names the line of the file or of the pasted text that it cannot read, and it refuses numbers written with a decimal comma.
* `apply_hr()`, `apply_or()`, `apply_rr()`, `odds_to_prob()`, `prob_to_odds()`, `prob_to_rate()`, `rate_to_prob()` and `rescale_prob()` are new helpers to convert rates, probabilities and odds and to apply relative effects. They can also be used in PEx Easy formulas.
* `pex_add_survival_fit()` and `pex_survival_fit()` turn a survival curve fitted with flexsurv (`flexsurvreg()` with any of eight distributions, or `flexsurvspline()`) into PEx Easy inputs: a parameter for each estimate, on the scale flexsurv estimated it on, with the standard errors and correlations of the fit, so that the PSA draws them as flexsurv's `normboot.flexsurvreg()` does, and the formulas of the curve for each covariate pattern, such as each treatment arm, as a survival for partitioned survival models and as a probability per cycle for Markov models. The formulas give flexsurv's survival exactly, and a refitted curve replaces a model's parameters of the same names without changing its formulas. They also give the fit's log-likelihood, AIC and BIC, which `print()` shows.
* `pex_apply_scenario()`, `pex_compare_scenarios()` and `pex_run_scenarios()` run scenario analyses of PEx Easy models: named sets of changes to parameters, calculations, discount rates, the time horizon, the half-cycle correction or the discount timing, each run as its own model and compared with the base case.
* `pex_budget_impact()` estimates what adopting a new technology would cost the budget in each year, following the ISPOR good practice guidelines (Sullivan et al. 2014): from a budget table of the people who start each strategy in each year without and with the technology (the new `budget` argument of `pex_model()`), it follows each year's starters as a cohort of the model and gives the undiscounted costs of each year by strategy and cost category, with the budget impact and its running total. `pex_plot_budget_impact()` draws the costs of each year with both mixes, `pex_run()` results keep the costs of each cost category in each cycle (the new `cycles_by_category` element), `pex_validate()` warns about budget rows it cannot use, `pex_report()` shows the table and the budget impact, and the app's Results page has a *Budget impact* card where the table can be entered or pasted and the cost categories chosen. The table changes no other result, so editing it keeps earlier analyses current.
* `pex_by_state()` breaks the results of a PEx Easy model down by health state: the QALYs, life years or costs of each strategy in each state, with the increments against the comparator and totals equal to the summary, as health technology assessment submissions report them. The values come from the new `by_state` element of `pex_run()` results, and the app's Results page and `pex_report()` show them.
* `pex_ceac()`, `pex_evpi()` and `pex_evppi()` compute cost-effectiveness acceptability curves (with the acceptability frontier), the expected value of perfect information and the expected value of partial perfect information of each parameter from a PEx Easy PSA, per person or for everyone the decision affects. `pex_evppi()` uses the regression method of Strong, Oakley and Brennan (2014) on the PSA samples, with base R only.
* `pex_changes()` lists what one version of a PEx Easy model changes from another: the name, description and type, each setting, and each row added, removed or changed in every section, with the old and the new value of each field. Rows are matched by what identifies them (the name of a state or parameter, the strategy and states of a transition, and so on) and numbers are compared exactly. In the app, a *Changes* card on the *Save and export* page lists what the current model changes from the model as it was opened, or from a saved model file.
* `pex_checklist()` lists what a PEx Easy model needs before its results are used: a name, two or more strategies, the source and the uncertainty of each parameter, a utility in each alive state, costs, no errors, the warnings reviewed and, for a model with survival curves, observed data to compare them with. Each task is done, to do or to check, with what was found and the step of the app where it is done. The app's Status panel lists the tasks left as *Next steps*, its Check step shows them all, and `pex_report()` has a checklist section.
* `pex_compare()` and `pex_icer()` compare strategies with a comparator (incremental results, net monetary benefit and the quadrant of the cost-effectiveness plane) and run a full incremental analysis with strong and extended dominance.
* `pex_compare_observed()` compares the survival curves of a PEx Easy model with observed survival saved with the model, such as the Kaplan-Meier estimates of the trial the curves were fitted to: for each curve and strategy, the largest difference between the model and the observed points and where it is, which catches a curve whose parameters are in other units or another parametrization than its formula expects. `pex_model()` takes the points in its new `observed` argument, `pex_plot_survival()` draws them over the curves, `pex_validate()` warns about rows it cannot use, `pex_report()` shows the points and the comparison, and in the app *Compare with observed survival* on the Results page enters them. The data change no result, so editing them keeps earlier analyses current.
* `pex_convergence()` shows whether a PEx Easy PSA has enough samples: the mean incremental net monetary benefit of each strategy after each sample, with its 95% Monte Carlo interval. `pex_plot_convergence()` draws it, and the app's PSA page and `pex_report()` show it.
* `pex_diagram_svg()` draws the state-transition diagram of a PEx Easy model as SVG, labeling the states in which the time spent is tracked.
* `pex_dsa_fill_ranges()`, `pex_run_dsa()` and `pex_tornado()` run one-way sensitivity analyses of PEx Easy models and summarize them for tornado diagrams.
* `pex_evppi()` also estimates the EVPPI of groups of two to four parameters, such as those a single study would measure, by regression on the tensor product of the parameters' splines, the regression voi fits with mgcv's `te()`, written in base R. Groups are saved with a PEx Easy model (`parameter_groups` in `pex_model()`) and checked by `pex_validate()`; the app enters them under *Groups of parameters* in the *Value of information by parameter* card, the plot draws them in a second color, and `pex_report()` lists them. The app and the report also say when an estimate is one the true value cannot have: above the EVPI, or a group's below that of one of its parameters.
* `pex_example()` returns five PEx Easy models, each with a few illustrative scenarios: three published Markov models (HIV combination therapy, total hip replacement and the Sick-Sicker model), a Sick-Sicker model in which the risk of becoming Sicker grows with the time spent Sick, and an illustrative partitioned survival model of a new cancer drug with Weibull curves of progression-free and overall survival. The hip replacement model draws the coefficients of its revision regression from their published multivariate normal distribution in the PSA.
* `pex_expected_loss()` gives the expected loss curves of a PEx Easy PSA (Alarid-Escudero et al. 2019): the net monetary benefit given up on average by choosing each strategy rather than the best one in each sample, whose lowest value at each threshold is the EVPI, per person or for everyone the decision affects. `pex_plot_expected_loss()` draws them, on a log scale by default, and the app's PSA page and `pex_report()` show them.
* `pex_fit_survival()` fits survival curves to individual patient data by maximum likelihood, in base R: the exponential, Weibull, Gompertz, log-logistic, lognormal, gamma and generalized gamma distributions, with flexsurv's parameters, optionally with a group column, such as the treatment arm, that changes each curve's location parameter. It lists the curves by AIC, with their BIC, `plot()` draws them over the Kaplan-Meier curve of each group, their hazards over the data's (`type = "hazard"`: the shape that carries on beyond the data) or the groups' log cumulative hazards (`type = "cloglog"`: parallel lines suggest that the groups can share a curve's shape), and each curve goes into a model with `pex_add_survival_fit()`, with the standard errors and correlations of its estimates for the PSA. Its estimates agree with flexsurv's within 1e-5 and its standard errors within 0.01% (see the validation article).
* `pex_from_link()` and `pex_to_link()` share PEx Easy models as links to the web version: the link holds the whole model, compressed, after `#model=`, a part of the address that browsers do not send to the web host, so the model is stored only in the link. In the web version, *Share as a link* on the *Save and export* page creates a link to the current model and copies it, and opening a link opens its model, checked as a model file is.
* `pex_horizon()` gives the results of a PEx Easy model for every time horizon from one cycle to the model's, exactly as a run with that horizon would, from one run: the costs, QALYs and life years of each strategy, the incremental results against the comparator and the strategy with the highest net monetary benefit. `pex_plot_horizon()` draws them, and the app's Results page and `pex_report()` say from which horizon a strategy pays off.
* `pex_model()`, `pex_settings()` and `pex_validate()` create and check PEx Easy models, including their scenarios and the correlations between parameters for the PSA. Formulas are evaluated in a restricted environment, and every transition matrix is checked in every cycle and PSA sample. Transitions and state values can depend on the time spent in the current state (`cycle_in_state`, `time_in_state`): the cohort in such a state is then followed by the number of cycles spent there, as tunnel states do, over the whole time horizon or up to the number of cycles in the states' `max_cycle_in_state` column. With `type = "psm"`, `pex_model()` creates a partitioned survival model: curves of the share of the cohort in each alive state or an earlier one, such as progression-free and overall survival, give the shares in the states instead of transitions, and a curve above the curve of a later state is lowered to it with a warning. A model edited in R works like one built with `pex_model()`: every function that takes a model reads it as `pex_model()` reads its arguments (missing columns get their defaults, numbers given as text become numbers, a row with a blank strategy applies to every strategy without its own row), and names that are not part of a model, such as a misspelled setting or column, are ignored with a warning, also by `pex_model()` itself and when a model file is opened.
* `pex_plot_budget_impact()`, `pex_plot_ce_plane()`, `pex_plot_ceac()`, `pex_plot_convergence()`, `pex_plot_evpi()`, `pex_plot_evppi()`, `pex_plot_expected_loss()`, `pex_plot_frontier()`, `pex_plot_horizon()`, `pex_plot_scenarios()`, `pex_plot_survival()`, `pex_plot_threshold()`, `pex_plot_tornado()`, `pex_plot_trace()` and `pex_plot_twoway()` plot PEx Easy results with base graphics; `pex_plot_frontier()` shows each strategy's costs and QALYs with the efficiency frontier.
* `pex_population()` gives the number of people a decision affects, the people treated each year over the years it applies with later years discounted, to turn per-person values of information into population values with the `population` argument of `pex_evpi()`, `pex_evppi()` and `pex_report()`.
* `pex_reconstruct_ipd()` rebuilds patient data from a published Kaplan-Meier curve with the algorithm of Guyot et al. (2012): from the points read off the curve with a digitizer, the numbers at risk printed under it and, if published, the total number of events, it gives each person's time of event or censoring, ready for `pex_fit_survival()`. Its counts at each point are those of the authors' R code wherever that code finishes with valid numbers; where the code stops with an error or runs for ever, it still rebuilds every person with no count below 0 (see the validation article).
* `pex_report()` writes a report of a PEx Easy model as one self-contained web page: the model in full (settings, states, strategies, parameters and every formula), its checks and results, and the one-way, threshold, two-way, scenario and probabilistic sensitivity analyses it is given. The page has no scripts and loads nothing from the internet, and it prints to PDF from the browser.
* `pex_run()` runs the base case of a PEx Easy model; `summary()` adds the incremental analysis and a plain-language interpretation of the results.
* `pex_run_psa()` and `pex_sample_parameters()` run probabilistic sensitivity analyses of PEx Easy models, vectorized over samples and reproducible with a seed. Correlated parameters, such as the coefficients of a regression, are drawn together with a Gaussian copula, as in heemod: normal parameters with correlations are multivariate normal.
* `pex_se_from_ci()` converts a published confidence interval into the standard error that a PEx Easy parameter's distribution takes (on the log scale for a lognormal), and the app's Parameters page has a calculator that sets it, with the interval as the DSA range if wanted, after showing the interval the distribution then has.
* `pex_set_covariance()` sets the standard errors of a group of PEx Easy parameters and the correlations between them from their covariance matrix (such as `vcov()` of a fitted survival curve), or the correlations alone from a correlation matrix, so the probabilistic analysis draws them together. On the app's Parameters page, *Paste a matrix* does the same with a matrix copied from a spreadsheet, a CSV file or R.
* `pex_survival_summary()` gives the median, the mean over the time horizon and the share at its end of each survival curve of a PEx Easy model's results: overall survival and, in a partitioned survival model, each curve as the model used it. `pex_plot_survival()` plots the curves of every strategy, and the app (on the Results page and under the survival curves it builds) and `pex_report()` show both.
* `pex_threshold()` runs a threshold analysis of one parameter of a PEx Easy model: the values at which a strategy's incremental net monetary benefit against the comparator is 0, such as the highest price at which a treatment is cost-effective, with a sentence saying where the strategy is cost-effective.
* `pex_to_json()`, `pex_from_json()`, `pex_write_json()` and `pex_read_json()` save and load PEx Easy models as JSON, and `pex_to_r_script()` exports R code that rebuilds and runs a model.
* `pex_twoway()` runs a two-way sensitivity analysis of a PEx Easy model: the strategy with the highest net monetary benefit over a grid of values of two parameters, the others at their base values, with the share of the grid where each strategy is optimal.
* `pex_validate()` also warns about mistakes that leave a PEx Easy model valid but change its results: parameters, calculations or tables that no formula uses, a dead state with a cost or a utility per cycle, a state people stay in with a utility of 0, a state no one is ever in, strategies that give the same results, and a normal distribution that gives values below 0 in the PSA for a parameter above 0 (other than one used where negative values are valid, such as inside `exp()`, as a coefficient of a spline curve or as a Gompertz shape). The warnings show on the app's Check step and in the report.
* `run_pexeasy()` and `pexeasy_app()` open the PEx Easy app. A model can be a Markov model or a partitioned survival model, whose survival curves are entered in place of the transitions, and *Start a new model* builds the outline of a model from its type, health states, strategies, cycle length and time horizon. Every change to a model can be undone and redone, renaming a parameter, calculation or table updates the formulas and scenarios that use it, scenarios are edited and run and thresholds are found under *Sensitivity*, the value of information of the PSA can be shown for the people the decision affects, and *Save and export* downloads a report of the model with the analyses that are up to date.
* `surv_exponential()`, `surv_gamma()`, `surv_gengamma()`, `surv_gompertz()`, `surv_loglogistic()`, `surv_lognormal()`, `surv_weibull()` and `surv_weibull_ph()` give the survival function S(t) of the usual parametric curves with flexsurv's parameters, for the curves of PEx Easy partitioned survival models and in R.
* `surv_spline()`, `surv_spline_normal()`, `surv_spline_odds()`, `tp_spline()`, `tp_spline_normal()` and `tp_spline_odds()` give the survival and the probability of an event in a cycle from Royston-Parmar spline curves, as flexsurv's `flexsurvspline()` fits them on the hazard, normal and odds scales. In PEx Easy formulas the coefficients and the knots are each written as `c(...)`, the only place where formulas allow `c()`, and each PSA sample keeps its own coefficients, so they can be drawn with the fit's covariance matrix. The functions agree with flexsurv's `psurvspline()`, and a partitioned survival model with spline curves agrees with heemod and hesim.
* `tp_exponential()`, `tp_gamma()`, `tp_gengamma()`, `tp_gompertz()`, `tp_loglogistic()`, `tp_lognormal()`, `tp_weibull()` and `tp_weibull_ph()` give the probability of an event in a cycle from a parametric survival curve, 1 - S(t + h) / S(t), with flexsurv's parameters. They work in PEx Easy formulas (with `time`, or `time_in_state` for a curve that starts on entering a state) and in R.

# WARDEN 2.0.6

* `add_reactevt()` now detects when a character string is accidentally passed as `.data` (the pipe-first argument) and errors with guidance to use `name_evt =` explicitly.
* `draw_categorical()` and `qcategorical()` are new utility functions that return a 1-based integer index from a vector of probabilities, replacing the error-prone `findInterval(luck, cumsum(probs)) + 1L` pattern.
* `print.warden_results()` is a new print method for results objects returned by `run_sim()` and `run_sim_parallel()`, showing the number of analyses, simulations, arms, and access-pattern hints.
* `random_stream()` gains a `strict` argument (default `FALSE`). When `TRUE`, `draw_n()` throws an error on stream exhaustion instead of auto-regenerating with a warning.
* `run_sim()` and `run_sim_parallel()` now check for integer overflow in seed computation at call time, before the simulation starts.
* `run_sim()` and `run_sim_parallel()` now validate that outcome accumulator variables (e.g., `q_default`, `c_default`) are scalar (length 1, unnamed) at the start of the first patient-arm evaluation.
* `scale_remaining_time()` is a new utility that wraps the common `curtime + (get_event(x) - curtime) / hr` pattern for rescaling event times by a hazard ratio.
* `seize()` gains a `priority` argument (default `1L`) forwarded to `attempt_block()`. Passing `seize_all()`-specific arguments (e.g., `accum_queue`, `force_unblock`) now produces a clear error pointing to `seize_all()`.
* `summary_results_det()`, `summary_results_sim()`, and `summary_results_sens()` now auto-detect the nesting level of the results object and either auto-unwrap with a message or error with guidance.
* `validate_model()` is a new function that performs static checks on model inputs (arm coverage, event/reaction matching, seed overflow, dimensions) before running the simulation.
* `waning_hr()` is a new utility function that computes an effective hazard ratio under linear, exponential, or instant treatment waning, implementing a common NICE submission pattern.

# WARDEN 2.0.5
* `release_all()` and `release_all_if_using()` now deduplicate resume events: when the same patient is first in queue on multiple released resources, only one resume event is scheduled (prevents double-seize on retry).
* `seize_all()` gains an `accum_queue` argument (default `TRUE`). When `FALSE`, retries do not accumulate phantom queue entries on bottleneck resources — existing entries serve as placeholders.
* `seize_all()` no longer rejects (returns `NA`) when retrying on resources with `allow_multiple_queue = FALSE`. Previously, a retry was incorrectly rejected because the patient was already queued; now the existing queue entry is recognized and preserved.
* `new_event()` and `modify_event()` now reject `NA` and `NaN` event times with an informative error; `Inf` event times remain valid.
* `release()` and `attempt_free()` now enforce indivisible units: `release(amount = NULL)` (the default) releases one unit (equivalent to `amount = 1`), and `release(amount = X)` requires an exact match with the seized amount — mismatches throw an error. `remove_all = TRUE` still removes all usage entries regardless of amount.
* `release_all()` and `release_all_if_using()` now follow an all-or-none policy: both functions only act if the patient is currently using **all** listed resources. If the patient holds some but not all, they do nothing and emit an informative message. `release_all(amounts = NULL)` purges queue entries as before; `release_all(amounts = c(...))` performs indivisible per-resource release without touching queue entries. `release_all()` now also purges queue entries when the patient is not using any of the listed resources (e.g. a patient who queued via `seize_all()` and then died before acquiring); previously, calling `release_all()` at a patient's death event left dead patients stranded in resource queues, causing them to be rescheduled when another patient later released.
* `release_if_using()` is a new exported function that releases a resource for the current patient only if they are currently using it, doing nothing otherwise. Unlike `release()`, it never errors on a non-using patient and never removes queue entries.
* `resource_discrete()` gains an `allow_multiple_queue` argument (default `TRUE`). When `FALSE`, a patient that already has a queued entry will be rejected (`attempt_block()` returns `NA`) on a second seize attempt rather than being allowed to queue again.
* `seize_all()` with `policy = "all_or_none"` now queues the patient on **all** bottleneck resources simultaneously (previously only the first unavailable resource was queued). If any bottleneck would reject queuing, no resource is queued and `NA` is returned. `seize_all()` also gains a `force_unblock` argument: when `TRUE` and all resources have capacity but the patient is blocked by queue position on some resources, the patient is forcibly moved to the front of those queues and acquires all resources.

# WARDEN 2.0.4
* `release()` is a new helper that frees a `resource_discrete` for the current patient and, when `resume_event` is supplied, automatically schedules that event for the next patient in the resource queue — eliminating the manual `if(success & queue_size > 0) new_event(...)` pattern.
* `release_all()` is a new helper that fully purges the current patient from a list of `resource_discrete` objects (removes from using and from all queue entries) and optionally schedules per-resource resume events. Resume events are only triggered for resources where the patient was actually using (capacity freed).
* `release_all_if_using()` is a new helper that frees the current patient from a list of `resource_discrete` objects only if they are currently using them. Does not touch queue entries, preserving queue position for multi-resource workflows.
* `resource_discrete()` gains `discipline` (`"FIFO"` or `"LIFO"`) and `max_queue` arguments. `discipline` controls ordering within the same priority level. `max_queue` caps the waiting list so that `attempt_block()` returns `NA` (patient rejected) when the queue is full, enabling M/M/c/k systems.
* `resource_discrete()` gains new statistics methods: `queue_wait_time()`, `queue_wait_time_current()`, `had_to_queue()`, `time_in_use()`, `utilization()`, `n_using()`, `total_patients_blocked()`, and `total_patients_queued()`. `queue_wait_time_current()` returns `0` at queue entry, grows with elapsed time at each subsequent event while waiting, and returns the total wait on acquisition — replacing the need to manually track `time_start_queue`. `queue_wait_time()` returns the final stored wait only after dequeue.
* `resource_discrete()` gains `batch_seize()` for seizing a resource for multiple patients in a single C++ call, and `attempt_block()` / `attempt_free()` now accept an `amount` argument for multi-unit acquisitions by a single patient.
* `seize()` is a new thin wrapper around `resource$attempt_block()` that reads `i` and `curtime` from the calling environment, returning `TRUE` (acquired), `FALSE` (queued), or `NA` (rejected).
* `seize_all()` is a new helper that atomically seizes a list of resources in C++ under `"all_or_none"` or `"sequential"` policy, enabling deadlock-free surgery-scheduling and philosophers-problem patterns. Fixed a bug where `"all_or_none"` could partially acquire resources when one resource had free capacity but patients already in its queue.
* `shared_decr()` and `shared_incr()` are new one-liner helpers for `shared_input` counters that increment or decrement by `delta` and return the new value.

# WARDEN 2.0.3
* `add_item()` now works correctly with the native pipe (`|>`). The `.data` argument has been moved to the first position (`.data = NULL, ..., input`), so the LHS of `|>` is naturally routed to `.data` without relying on magrittr's `.` symbol. Existing code using `%>%`, `input=`, or named `...` arguments is unaffected (#TODO).
* `input_block()` and `run_sim()` now correctly handle multiple blocks spanning different simulation levels (e.g., `common_all_inputs` and `common_pt_inputs`): `n_sensitivity` is summed across all blocks, and binary-mode parameter offsets are injected automatically so each block activates at the right DSA iteration.
* `input_block()` is a new helper that builds a complete `pick_val_v()` expression from explicit `base`, `psa`, `sens`, and `names_out` arguments. The `binary` and `dsa_indicators` parameters have been renamed to `indicator_sens_binary` and `sens_indicators` respectively to align with `pick_val_v()`. The `dsa_names` argument now defaults to `NULL`, meaning all `sensitivity_names` are treated as scenarios (one iteration per name); supply `dsa_names` explicitly to designate which names are DSA directions. Setting an entry in `sens_indicators` to `0` now permanently excludes that parameter from variation in both DSA and scenario analyses, and the engine automatically deduces `n_sensitivity` from the number of active parameters/groups.
* `pick_val_v()` now correctly respects `indicator_psa` in grouped mode (`indicator_sens_binary = FALSE`). Previously, when `sens_bool = TRUE` and `psa_bool = TRUE`, all parameters drew from PSA regardless of `indicator_psa`; parameters with `indicator_psa = 0` now correctly draw from `base`.

# WARDEN 2.0.1
*adj_val now accepts a vectorized_f argument to speed computations in the case of vectorized functions

# WARDEN 2.0.0
* Rcpp event based handler has been created using queues for high efficiency. In the new system,
a unique event per patient is accepted in the queue, so small changes may be needed in codes where
multiple equally named events were set to accommodate the new system. This is to ensure best practices and clarity
regarding which events are modified, in the queue, etc.
* Simulation and engines have been redesigned and simplified to more cleanly handle and report errors, debug mode and continue on error functions.
* Constrained based engine has been created, which allows to run resource constrained DES, where resource
and/or inputs can be shared across patients within an arm. This can be activated by using run_sim with constrained = TRUE.
* Rcpp based discrete resources with their own queuing system have been implemented (only interacted through R,
working similar to R6 objects). This can be created by using resource_discrete()
* Shared inputs have been created to be used in constrained DES (works similar to R6 objects). This can be created by using shared_input().
* New vignette showcasing an example for constrained DES has been created.

# WARDEN 1.3.5
* Accumulation backwards now uses active bindings to recognize which ongoing outputs are being modified.
* Deprecated modify_item_seq, modify_item as they are no longer needed to run even if backwards = TRUE. Removed from all examples.

# WARDEN 1.3.4
* Unit tests for shared_inputs and run_sim_parallel added.
* add_item and add_item2 have now been integrated into add_item, with both behaviors being accepted. This means load_inputs has been overwritten with the load_inputs2 form.

# WARDEN 1.3.0
* Rcpp versions of key functions have been implemented for speed improvements:
disc_cycle_v, disc_ongoing_v, disc_instant_v, qcond_*, qtimecov, luck_adj

# WARDEN 1.2.4
* Added "adj_val" function, to reduce the need to call cycle events which can hinder model speed.
* Added "qtimecov" function, to predict time to events with time changing covariates, 
to reduce the need to call cycle events which can hinder model speed.

# WARDEN 1.2.3
* Added model run unit tests
* Now the model can be run without specifying utilities, costs or other outputs (only LYs will be accounted for)
* Fixed an issue when timed_freq was active (now outputs are correct)

# WARDEN 1.2.2
* Per cycle outcomes now correctly work, and a maximum number of cycles argument has been implemented.

# WARDEN 1.2.1
* Discounting now correctly allocates to drq or drc depending on output. Other inputs use drc.

# WARDEN 1.2.0
* Speed gains from rewritten internal compute_outputs function.
* Implemented "random_stream" function (using method similar to R6) to facilitate careful handling of random numbers.

# WARDEN 1.1.0
* Added "add_item2", which allows to incorporate expressions directly instead of a list, being faster and more consistent with "add_tte" and "add_react_evt".
* Engine now fully utilizes environment for slightly faster analysis when loading inputs.

# WARDEN 1.0
* Major update: now the engine uses environments instead of lists, which allows user to remove "modify_item" and "modify_item_seq" from their code,
improving running speed by 20-40%
* Secondary changes to accommodate this update applied throughout (extract reactions, debug mode).
* Debug mode now uses abstract syntax tree to capture assignments, which can be limited in the presence of dynamic code assignments.
* sens_iterator function added to facilitate looping through DSA or multiple scenarios in a single model run. 
See the input selectors vignette in the website for an example.

# WARDEN 0.99.3
* Minor fix in run_sim_parallel to ensure compatibility with future package (had some "=T" instead of "=TRUE")
* Added BugsReport link in Description

# WARDEN 0.99.2
* Added qgamma_mse function
* Added two articles for the website explaining more in detail WARDEN and the use of sobol sequences

# WARDEN 0.99.1
* CRAN feedback implemented, including changes in documentation:
* runif_stream function has been removed due to violation of CRAN policy of global environment modification.
It is suggested that the user employs different methods (e.g., pre-drawing random numbers)
* Now the user is allowed to select the starting seed for the analysis

# WARDEN 0.99
* Now debug and continue_on_error will work on all stages, not only for simulations
* CRAN preparation changes

# WARDEN 0.98
* Repository is now public, Github Website has been set up
* Website references are now split by topic
* Added auxiliary functions to extract items and events from reactions to easily see interconections in models

# WARDEN 0.97
* Update based on validation comments from Gabriel
* Modified conditional quantile functions weibull and llogistic to better match default R stats behavior
* Set License to be GPL >=3

# WARDEN 0.96
* Update based on validation comments from Gabriel. 
* Renamed conditional quantile functions for consistency.

# WARDEN 0.95
* Seeds used by default have been changed to guarantee uniqueness
* Added possibility of continuing to the next simulation on error (if it occurs at the patient/arm level, not at the statics/structural loading level)
* Debug mode now exports log even if the simulation stops due to error. If combined with continue on error, it will continue
to export log with the timestamp

# WARDEN 0.94
* Added possibility of accumulating outputs continuously backward or forward using the accum_backward option in run_sim and run_sim_parallel

# WARDEN 0.93
* Conditional quantile functions added and adjusted
* Luck adjustment function added with instructions for user

# WARDEN 0.92
* Progress bar added for both parallel and standard computing model
* To use progress bar while in batch mode for a quarto document, make sure to add in the knitr options 
knitr:
  opts_chunk:
    R.options:
      progressr.enable: true

# WARDEN 0.91
* Debug mode exports a txt file

# WARDEN 0.9
* Warning, this commit will change previous results. 
* Sensitivity-level and simulaton-level seeds have been moved outside the input loading loop as this caused correlation between inputs loaded at those stages. 

# WARDEN 0.5

* Initial set-up of news file
* Summary of inputs has been overhauled to provide INMB through a WTP argument
* Summary now can also be provided across analyses to quickly obtain DSA/scenario analysis results summarized
