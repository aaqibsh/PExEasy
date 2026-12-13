### Function index by file

**`R/run_sim.R`** — Main user-facing simulation runner
- `run_sim()` [L150–523]: Run a DES (standard or constrained) across arms/sensitivities/PSA

**`R/run_sim_parallel.R`** — Parallel simulation runner
- `run_sim_parallel()` [L164–543]: Like `run_sim()` but uses `future`/`doFuture` for parallel execution

**`R/run_engine.R`** — Internal standard DES engine
- `run_engine()` [L20–290]: Internal engine processing events per patient per arm

**`R/run_engine_constrained.R`** — Internal constrained DES engine
- `run_engine_constrained()` [L47–386]: Internal engine for resource-constrained DES

**`R/engine_helper_f.R`** — Internal engine utilities
- `load_inputs()` [L41–44]: Evaluate and load unevaluated input expressions into environment
- `debug_inputs()` [L60–91]: Compare old vs new inputs for debug logging
- `initiate_evt()` [L109–130]: Initialise events for a patient at arm start
- `react_evt()` [L153–194]: Process the next event and apply reactions
- `eval_reactevt()` [L216–277]: Evaluate reaction list for a given event
- `get_input()` [L300–332]: Retrieve input value with type coercion
- `interval_out()` [L356–365]: Format simulation output as confidence interval string
- `.set_last_ctx()` [L367–393]: Internal — update error context beacon
- `log_add()` [L396–402]: Append an entry to the debug log
- `on_error_check()` [L404–416]: Wrap expression for error handling/continue-on-error
- `with_write_flags_lang()` [L467–512] *(exported)*: Track assignments in expression for debug mode
- `transform_debug()` [L527–542]: Reshape raw debug data into display format
- `export_log()` [L557–613]: Write debug log to file
- `expand_evts_bwd()` [L627–683]: Expand event data to fill time points (backward accumulation)
- `expand_evts_fwd()` [L697–753]: Expand event data to fill time points (forward accumulation)
- `compute_outputs_timseq()` [L785–996]: Compute timed-frequency outputs
- `compute_outputs()` [L1035–1392]: Compute all discounted outputs for a patient

**`R/input_f.R`** — Input construction, event queue wrappers, and utilities
- `replicate_profiles()` [L31–47]: Replicate patient profiles across arms
- `create_indicators()` [L67–94]: Create sensitivity/scenario indicator variables
- `sens_iterator()` [L115–120]: Iterate through DSA/scenario combinations
- `pick_psa()` [L192–203]: Draw PSA samples from a distribution function
- `pick_val_v()` [L265–357]: Select values across base/sensitivity/PSA with a vector of options
- `input_block()` [L439–531]: Build a `{}` block calling `pick_val_v`; `binary=TRUE` = 0/1 indicators per param, `binary=FALSE` (default) = grouped integer DSA labels via `dsa_indicators`
- `add_item()` [L534–590]: Add named items to the input list (does not support native pipe `|>`)
- `add_item2()` [L552–566] *(deprecated)*: Older item-adding variant (now merged into `add_item()`)
- `modify_item()` [L521–536] *(deprecated)*: Modify items in input list (no longer needed)
- `modify_item_seq()` [L572–597] *(deprecated)*: Sequential item modification (no longer needed)
- `queue_create()` [L610–612]: Create Rcpp-backed priority event queue
- `new_event()` [L639–675]: Add event(s) for a patient to the queue
- `next_event()` [L686–689]: Peek at the next event(s) in the queue
- `next_event_pt()` [L701–706]: Peek at next event(s) for a specific patient
- `pop_event()` [L716–719]: Remove the top event from the queue
- `pop_and_return_event()` [L1007–1009]: Remove and return the top event (creates new named list)
- `pop_into()` [L1012–1014]: Internal — pop into a pre-allocated 3-element list buffer (avoids list allocation)
- `remove_event()` [L743–779]: Remove named event(s) for a patient
- `modify_event()` [L806–848]: Modify event time/name for a patient (creates if missing by default)
- `queue_empty()` [L857–860]: Check if queue is empty
- `queue_size()` [L869–872]: Get number of events in queue
- `has_event()` [L883–887]: Check if a patient has a named event
- `get_event()` [L898–902]: Get time of a named event for a patient
- `resource_discrete()` [~L1282]: Create Rcpp-backed discrete resource; accepts `discipline`, `max_queue`, `allow_multiple_queue`; indivisible `attempt_free(amount)` matching; methods: `queue_wait_time`, `had_to_queue`, `time_in_use`, `utilization`, `n_using`, `total_patients_blocked`, `total_patients_queued`, `batch_seize`
- `print.resource_discrete()` [~L1454]: Print method for `resource_discrete`
- `seize()` [~L1477]: Acquire a resource for current patient; returns TRUE/FALSE/NA
- `release()` [~L1513]: Free a resource (indivisible; NULL = 1) + auto-trigger next queued patient via `resume_event`
- `release_if_using()` [~L1526]: Free a resource for current patient only if using; no error, no queue removal if not using
- `seize_all()` [~L1528]: Atomically seize multiple resources (all_or_none or sequential); queues ALL bottlenecks; `force_unblock` argument for deadlock resolution; duplicate resource check
- `release_all()` [~L1558]: All-or-none release of multiple resources; NULL amounts = release all + purge queue; specific amounts = indivisible matching, no queue purge; emits message if not using all
- `release_all_if_using()` [~L1588]: All-or-none release of multiple resources only if using all; never touches queues; emits message if not using all
- `shared_incr()` [~L1300]: Increment a `shared_input` counter, return new value
- `shared_decr()` [~L1310]: Decrement a `shared_input` counter, return new value
- `shared_input()` [~L1330–1400]: Create shared input object for constrained DES
- `add_reactevt()` [L1376–1399]: Add reactions (event-triggered logic) to the model
- `random_stream()` [L1439–1465]: Create a random number stream object for reproducibility
- `add_tte()` [L1494–1527]: Add time-to-event draws to the input list
- `adj_val()` [L1573–1613]: Integrate a value over a time interval (supports discounting)
- `disc_ongoing()` [L1635–1651]: Discount ongoing (flow) value between two time points
- `disc_instant()` [L1671–1681]: Discount an instantaneous value at a single time point
- `disc_cycle()` [L1709–1764]: Discount a cycle-based value
- `extract_from_reactions()` [L1799–1805]: Extract item/event references from reaction list
- `ast_as_list()` [L1861–1877]: Convert R AST expression to a nested list
- `extract_elements_from_list()` [L~2000+]: Extract assignments/references from AST list

**`R/calculator_f.R`** — Statistical/distributional utilities
- `draw_tte()` [L45–76]: Draw time-to-event from common parametric distributions (via flexsurv)
- `rdirichlet()` [L96–124]: Sample from a Dirichlet distribution
- `rdirichlet_prob()` [L148–176]: Sample Dirichlet with SE-based parameterisation
- `rbeta_mse()` [L197–208] / `qbeta_mse()` [L226–232]: Beta distribution parameterised by mean and SE
- `rgamma_mse()` [L253–267] / `qgamma_mse()` [L287–297]: Gamma distribution parameterised by mean and SE
- `rcond_gompertz_lu()` [L317–326] / `rcond_gompertz()` [L345–352] / `pcond_gompertz()` [L371–376]: Conditional Gompertz functions
- `rpoisgamma()` [L415–494]: Draw from Poisson-Gamma (negative binomial) distribution
- `cond_mvn()` [L522–564]: Conditional multivariate normal distribution
- `cond_dirichlet()` [L588–616]: Conditional Dirichlet distribution
- `discrete_resource_clone()` [L735–744]: Clone a `resource_discrete` object

**`R/RcppExports.R`** — Auto-generated Rcpp wrappers (do not edit manually)
- `luck_adj()` [L74–76]: Luck adjustment for correlated survival draws
- `qcond_exp()` [L91–93] / `qcond_weibull()` [L108–110] / `qcond_weibullPH()` [L125–127] / `qcond_llogis()` [L142–144] / `qcond_gompertz()` [L159–161] / `qcond_lnorm()` [L180–182] / `qcond_norm()` [L201–203] / `qcond_gamma()` [L222–224]: Vectorised conditional quantile functions
- `qtimecov()` [L378–380]: Time-to-event with time-varying covariates
- `disc_cycle_v()` [L422–424] / `disc_instant_v()` [L439–441] / `disc_ongoing_v()` [L457–459]: Vectorised Rcpp discounting functions
- Queue/resource C++ wrappers [L461–603]: `queue_create_cpp`, `new_event_cpp`, etc.

**`R/results_summary_f.R`** — Results summarisation
- `.detect_results_level()` [L22–28]: Internal helper to detect results nesting level
- `summary_results_det()` [L61–140]: Summarise deterministic simulation results (auto-unwraps)
- `summary_results_sim()` [L170–255]: Summarise PSA simulation results (auto-unwraps)
- `summary_results_sens()` [L287–385]: Summarise sensitivity/scenario analysis results
- `extract_psa_result()` [~L415]: Extract a specific element from PSA results list
- `ceac_des()` [~L460]: Compute cost-effectiveness acceptability curve (CEAC) data
- `evpi_des()` [~L530]: Compute expected value of perfect information (EVPI)
- `print.warden_results()` [~L615]: Print method for warden_results objects

**`R/utilities.R`** — HTA utility functions
- `waning_hr()` [L20–30]: Compute effective HR under linear/exponential/instant waning
- `draw_categorical()` [L45–50]: Return 1-based index from uniform draw and probability vector
- `qcategorical()` [L62–64]: Alias for draw_categorical() with quantile naming
- `scale_remaining_time()` [L77–83]: Rescale remaining time to an event by a hazard ratio

**`R/validate.R`** — Model validation
- `validate_model()` [L29–120]: Static checks on model inputs before run_sim()

**`R/old_R_nowincpp.R`** — Legacy R implementations (superseded by Rcpp, kept for reference)
- `luck_adj_old()` [L74–98] / `disc_ongoing_v_old()` [L117–130] / `disc_instant_v_old()` [L146–152] / `disc_cycle_v_old()` [L196–243]: Old vectorised R versions
- `qcond_gompertz_old()` [L260–268] / `qcond_exp_old()` [L285–291] / `qcond_weibull_old()` [L308–314] / `qcond_weibullPH_old()` [L330–340] / `qcond_llogis_old()` [L357–363] / `qcond_lnorm_old()` [L383–389] / `qcond_norm_old()` [L410–416] / `qcond_gamma_old()` [L437–443]: Old conditional quantile functions
- `qtimecov_old()` [L602–698]: Old time-varying covariate TTE function

**`R/data.R`** — Dataset documentation
- `tte.df`: Example time-to-event data frame for package examples

**`R/PExEasy-package.R`** — Package help page `?PExEasy` (credits WARDEN), `useDynLib(PExEasy)`
- `.onUnload()` [L26–28]: Unloads the compiled code
### PEx Easy (Markov cohort, partitioned survival and patient-level simulation models, browser app)

**`R/pex_expr_f.R`** — Formula sandbox and conversion helpers
- Constants [L9–84]: allowed operators, math, HE and survival functions (`.pex_survival_funs`: the `tp_` functions; `.pex_curve_funs`: the `surv_` functions; `.pex_spline_funs`: the six spline curves, the only calls where `c()` is allowed; `.pex_signed_args`: arguments of the survival helpers that can be negative), time variables (`cycle`, `time`, `cycle_length`, and the time in the current state `cycle_in_state`, `time_in_state` in `.pex_state_vars`), 5,000-character formula limit; simulation formulas (D86): `.pex_des_stats_funs` (r/q/p of eleven stats distributions, translated as `stats::f`), `.pex_des_flexsurv_funs` (flexsurv's quantiles and `pgengamma`, which WARDEN does not import: translated as `flexsurv::f`), `.pex_des_sim_funs` (those, WARDEN's flexsurv imports, WARDEN's simulation helpers and MASS's `mvrnorm`; reserved names in simulations), `.pex_des_funs` (the whitelist of simulation formulas; base functions such as `c` stay usable as item names)
- `.pex_check_num()` [L99–114]: Shared argument checks for the conversion helpers
- `rate_to_prob()` [L161–165] / `prob_to_rate()` [L169–173] / `rescale_prob()` [L177–182] *(exported, `?pex_conversions`)*: Rate/probability conversion and rescaling to another time span
- `prob_to_odds()` [L186–190] / `odds_to_prob()` [L194–199] / `apply_hr()` [L203–207] / `apply_rr()` [L211–215] / `apply_or()` [L219–226] *(exported)*: Apply relative effects to probabilities
- `.pex_check_tp()` [L409–413] / `.pex_check_positive()` [L415–417] / `.pex_check_finite()` [L419–421]: Argument checks shared by the survival helpers
- `tp_exponential()` [L425–430] / `tp_weibull()` [L434–440] / `tp_weibull_ph()` [L444–450] / `tp_gompertz()` [L454–465] / `tp_loglogistic()` [L469–475] / `tp_lognormal()` [L479–487] / `tp_gamma()` [L491–500] / `tp_gengamma()` [L504–526] *(exported, `?pex_survival`)*: Per-cycle probability 1 - S(t + h) / S(t) from a flexsurv-parametrized survival curve
- `.pex_spline()` [L535–578]: Royston-Parmar spline of log time as flexsurv builds it (checks, matrices with one row per value recycled with `time`); `tp_spline()` [L582–586] / `tp_spline_odds()` [L590–598] / `tp_spline_normal()` [L602–609] *(exported, `?pex_survival`)*: probability from the difference of log S on the hazard, odds and normal scales (D70)
- `.pex_check_time()` [L611–613]: Time argument of the `surv_` functions; `surv_exponential()` [L617–621] / `surv_weibull()` [L625–630] / `surv_weibull_ph()` [L634–639] / `surv_gompertz()` [L643–653] / `surv_loglogistic()` [L657–662] / `surv_lognormal()` [L666–671] / `surv_gamma()` [L675–680] / `surv_gengamma()` [L684–702] / `surv_spline()` [L706–709] / `surv_spline_odds()` [L713–716] / `surv_spline_normal()` [L720–723] *(exported, `?pex_survival`)*: S(t) of the same curves, for the curves of partitioned survival models (D62, D70)
- `.pex_ifelse()` [L731–743]: Recycling `ifelse` used inside formulas
- `.pex_formula_c()` [L749–757]: `c()` in formulas, a matrix with one row per run (only for the coefficients and knots of a spline curve)
- `.pex_table()` [L759–774] / `.pex_lookup()` [L776–790]: Lookup tables in formulas (exact or interpolated by `time`/`cycle`)
- `.pex_sandbox()` [L792–834]: Evaluation environment (parent `emptyenv()`), min/max mapped to pmin/pmax
- `.pex_parse()` [L836–859] / `.pex_check_ast()` [L997–1062]: Parse a formula and reject anything outside the AST whitelist (spline curves: `gamma` and `knots` as `c()` of the same number of values, matched with `match.call()`)
- `.pex_rename_symbols()` [L869–876]: Rename whole names in formulas via parse data (argument names, quoted text, longer names and layout untouched; swaps work; `event_calls = TRUE` also renames the event named in `get_event()`/`has_event()`); `.pex_rename_strategy_strings()` [L881–886]: strategy names compared with `strategy` (`==`, `!=`, `%in%`); `.pex_rename_tokens()` [L891–915]: the shared token replacement; `.pex_rename_texts()` [L919–930]: renamed text constants, with their quote kept and escaped; `.pex_pd_children()` ... `.pex_pd_strategy_texts()` [L934–995]: parse-data helpers (children, symbol, call name, parent; the texts named in `get_event()`/`has_event()` and those compared with `strategy`)
- `.pex_eval()` [L1070–1097]: Evaluate a compiled formula vectorized over runs

**`R/pex_model_f.R`** — Model object, normalization and validation
- Constants [L3–64]: spec version, choices, cycle units per year, limits, reserved names, column specs (`.pex_cols`, incl. `observed`, `subgroups`, `subgroup_values` and the simulation sections `items`, `events`, `reactions`, `outcomes`), settings a scenario can change (`.pex_scenario_settings`), `.pex_base_label` ("Base case"), `.pex_population_label` ("Population"), `.pex_os_curve` ("Overall survival", the observed curve that is overall survival in every model)
- `pex_settings()` [L142–201] *(exported)*: Build settings (cycle, horizon, discounting, correction, WTP, comparator; for simulations patients, seed and accumulation)
- `.pex_match_arg()` [L204–212] / `.pex_as_count()` [L214–221]: Argument helpers
- `pex_analysis_settings()` [L279–329] *(exported)*: Choices of the app's analysis pages saved with the model (PSA samples, seed, highest WTP; threshold and two-way parameters, strategy, ranges, grid; VOI population; budget categories, NULL = all); NA = the app's default; change no result (D83); `.pex_budget_choice()` [L335–339]: the budget impact's categories from the saved ones
- `pex_model()` [L734–765] *(exported)*: Build a `pex_model` from states, strategies, parameters, correlations, transitions, values, scenarios; `type` `"markov"`, `"psm"` (partitioned survival, with `curves`; D62) or `"des"` (patient-level simulation with `items`, `events`, `reactions`, `outcomes`, run by WARDEN; D86); `observed` survival to compare with (D68); `budget` table of the people who start each strategy in each year (D72); `analysis_settings` (D83); `subgroups` and `subgroup_values` (D87); warns about columns and settings it ignores (D71)
- `pex_set_covariance()` [L811–897] *(exported)*: Standard errors and correlations of a group of parameters from a covariance matrix (`stats::cov2cor()`), or correlations from a correlation matrix; pairs among them replaced, zeros dropped, plain errors (D65)
- `.pex_text()` / `.pex_number()` / `.pex_flag()` / `.pex_df()` / `.pex_named_df()` [L901–957]: Coerce columns to their types (`.pex_df()` builds with `list2DF()` and refuses a column with more values than rows)
- `.pex_rows()` [L950–950]: Rows of a data frame selected column by column, numbered from 1 (faster than `df[i, , drop = FALSE]`)
- `.pex_norm_states()` / `.pex_norm_parameters()` / `.pex_norm_tables()` [L959–986] / `.pex_norm_scenarios()` [L990–998] / `.pex_norm_correlations()` [L1027–1030]: Normalize sections (scenario values kept as exact text; blank correlation rows dropped)
- `.pex_norm_observed()` [L1033–1039]: Observed survival rows (blank rows dropped, a blank curve is overall survival)
- `.pex_norm_parameter_groups()` [L1041–1044]: Parameter group rows (rows with both columns blank dropped)
- `.pex_norm_budget()` [L1046–1050]: Budget rows (blank rows dropped)
- `.pex_norm_calibration_targets()` [L1054–1058] / `.pex_norm_calibration_parameters()` [L1060–1064]: Calibration rows (blank rows dropped; D101)
- `.pex_norm_patient_data()` [L1066–1069]: Patient data rows of a simulation (blank rows dropped)
- `.pex_norm_subgroups()` [L1000–1011] / `.pex_norm_subgroup_values()` [L1017–1025]: Subgroup rows (blank rows dropped; a weight given as text that is not a number becomes NaN; values kept as exact text, as scenarios); `.pex_blank_weight()` [L1014–1014]: weights left blank (NA, not NaN)
- `.pex_expand()` [L1072–1092]: Expand matrix sections to every strategy x state combination
- `.pex_as_model()` [L1094–1179]: Normalize a list into a valid-shaped `pex_model` (used by the app and JSON)
- `.pex_checks_df()` / `.pex_new_log()` / `.pex_log_df()` / `.pex_q()` [L1183–1206]: Check log helpers
- `.pex_signed_parameters()` [L1340–1372]: Parameters used, directly or through calculations, inside `exp()` or in an argument of `.pex_signed_args` (spline `gamma`, Gompertz shape, lognormal meanlog, generalized gamma mu and Q), exempt from the warning about normal parameters below 0 (D67, D70, D74)
- `.pex_check_names()` / `.pex_check_identifiers()` / `.pex_check_settings()` / `.pex_check_states()` / `.pex_check_strategies()` / `.pex_check_categories()` / `.pex_check_parameters()` [L1208–1471]: Section checks (errors and warnings; a normal distribution with more than 0.1% below 0 for a value above 0 warns, D67, except parameters where negative values are valid)
- `.pex_check_correlations()` [L1476–1531]: Correlation rows (two different uncertain parameters, -1 < r < 1, each pair once), then each linked group positive definite (Cholesky); `.pex_correlation_matrix()` [L1536–1547] builds the matrix in parameter order
- `.pex_compile()` [L1555–1628]: Parse every formula once; `.pex_calc_order()` [L1725–1744] orders calculations (cycle detection)
- `.pex_calc_depends()` [L1632–1639]: Calculations that depend on given variables, directly or through other calculations; `.pex_state_time_use()` [L1644–1659]: states whose transitions or values, and entry values that, use the time in a state; `.pex_tracked_states()` [L1666–1672]: cycles tracked per state (1 if untracked, else `max_cycle_in_state` capped at the horizon); `.pex_check_psm()` [L1676–1706]: partitioned survival structure (exactly one dead state, alive states, one-off values only on the dead state, no time in state; D62); `.pex_check_state_time()` [L1708–1722]: entry values cannot use the time in a state, a limit on an untracked state warns (D54)
- `.pex_check_tables()` / `.pex_check_links()` [L1746–1792]: Cross-section checks (the names in transitions or curves); `.pex_check_transition_links()` [L1796–1829]: transitions; `.pex_check_curve_links()` [L1833–1860]: one curve per alive state and strategy, none on the dead state; `.pex_check_initial_shares()` [L1866–1900]: starting shares of strategies (unknown names, duplicates, one complement, no time variables directly or through calculations; not used by PSM or DES: warning); `.pex_check_start_values()` [L1906–1919]: values at the start (no time variables; DES: not used, warning; D98); `.pex_uses_time()` [L1924–1934]: which parsed formulas use cycle, time, cycle_in_state or time_in_state, directly or through calculations; `.pex_check_structure()` [L1936–1979]; `.pex_check_unused()` [L1985–2013]: parameters, calculations and tables that no formula of the model's type uses, directly or through calculations (scenario and subgroup formulas count for their calculation), one warning per section, only without errors (D67)
- `.pex_scenario_changes()` [L2019–2107]: One row per scenario change with its kind, value, horizon in cycles, problem and rounding note; `.pex_check_scenarios()` [L2111–2116] logs problems as warnings
- `.pex_input_value_problem()` [L2123–2137]: The problem with a scenario's or a subgroup's value of a parameter or calculation (blank, not a number, a formula outside the whitelist)
- `.pex_subgroup_changes()` [L2146–2229]: Subgroup problems (names, weights; duplicates by `duplicated()`), one row per subgroup value with its kind, number and problem (the columns scenario changes have), subgroups that change nothing, weights (equal when all blank, else scaled to 1)
- `.pex_check_subgroups()` [L2233–2246]: Logs the subgroup problems and unchanged subgroups as warnings (D87)
- `.pex_observed()` [L2252–2285]: Observed survival rows with the curve column each is for (`q`, as in `.pex_survival_curves()`) and why a row cannot be used (`problem`); shared by the checks, the plot and the comparison (D68)
- `.pex_check_observed()` [L2315–2317]: One warning per observed-survival problem, naming its rows as ranges (rows are left out, not errors)
- `.pex_row_groups()` [L2290–2301]: A section's row problems grouped by problem, with the rows as ranges (also the error of `pex_budget_impact()`); `.pex_warn_rows()` [L2307–2313]: one warning per group, ending with what happens to the rows (observed survival, parameter groups, budget)
- `.pex_parameter_groups()` [L2324–2377]: Usable parameter groups (named list of parameters with a distribution, 2 to 4) with per-row and per-group problems
- `.pex_check_parameter_groups()` [L2379–2385]: Warnings about unusable parameter group rows and groups (left out, not errors)
- `.pex_budget()` [L2389–2414]: Problem of each budget row (year, strategy, people in each mix, a second row for a year and strategy); `.pex_budget_too_long()` [L2419–2427]: a budget longer than the time horizon; `.pex_check_budget()` [L2429–2439]: warnings about both (the budget impact waits until they are fixed; D72)
- `.pex_run_diagnostics()` [L2441–2546] / `.pex_check_and_run()` [L2550–2574] (also returns the run's own checks, `run_checks`) / `.pex_join_checks()` [L2577–2580]: Run-time checks (row sums, cohort still alive, curves lowered to a later curve; D67: a dead state with a utility or cost per cycle, a state not dead with utility 0 that people are in after the start, a state no one is ever in, strategies with the same totals, each named once for its strategies)
- `pex_validate()` [L2612–2615] *(exported)*: All checks as a `pex_checks` data frame
- `pex_checklist()` [L2652–2778] *(exported)*: The tasks a model needs before its results are used (name, strategies, parameters' sources and distributions, utilities, costs, errors, warnings, observed data for survival curves), each done/to do/check with message and app step; takes the caller's checks (D79)
- `.pex_assert_model()` [L2780–2784]: Class check (used by `.pex_read_model()` and `.pex_server()`)
- `.pex_read_model()` [L2789–2793]: Every exported function that takes a model reads it with this: class check, `.pex_warn_unknown()`, then `.pex_as_model()` (a normalized model comes back identical; D71)
- `.pex_warn_unknown()` [L2798–2829]: One warning (class `pex_unknown_names`, with `$names`) about elements, settings and columns that are not part of a model; also used by `pex_model()` and `pex_from_json()`
- `.pex_same_results()` [L2835–2839]: Two models that differ at most in their observed survival, parameter groups and budget table (used by `pex_report()` and the app's analysis versions)
- `.pex_stop_on_errors()` / `.pex_stop_on_problems()` [L2841–2852]: Stop with the first ten problems
- `print.pex_model()` [L2857–2939] / `print.pex_checks()` [L2942–2956] / `print.pex_checklist()` [L2959–2974]: print methods (the model counts its observed survival points and budget years; the checklist groups tasks to do, to check and done)

**`R/pex_survival_fit_f.R`** — Survival curves from fitted models (D74)
- Constants [L9–21]: flexsurv's distributions and their survival helpers (`.pex_fit_helpers`), curve labels (`.pex_fit_labels`), the supported fits in words (`.pex_fit_supported`)
- `pex_survival_fit()` [L103–196] *(exported)*: Reads a flexsurv fit (helper, estimates, `cov`, covariates, knots, statistics) and hands it to `.pex_fit_curve()`; reads the fit's elements only (no flexsurv call) and refuses fits it does not recognize
- `.pex_check_curve_args()` [L200–218]: Checks of `name`, `unit` and `clock`, shared with `pex_fit_survival()`
- `.pex_fit_curve()` [L228–314]: A curve's estimates as parameters (lognormal for log-scale estimates, normal otherwise, fixed if fixed in the fit), correlations from the covariance, `surv_`/`tp_` formulas per covariate pattern in the given unit and clock, and the fit's statistics; class `pex_survival_fit`
- `.pex_fit_patterns()` [L321–402]: Covariate patterns (`newdata`, or every combination of factor levels) and their design rows as flexsurv's `form.model.matrix()` builds them, with each coefficient's parameter and column, checked against the fit's coefficient names and `mx`
- `.pex_fit_parameter_text()` [L408–418]: A parameter with its covariates' effects (`scale * exp(b1 + b2 * x)` on the log scale, `mu + b1` otherwise)
- `.pex_fit_data_text()` [L421–424]: "686 people, 299 events"
- `print.pex_survival_fit()` [L427–456]: Print method (data, log-likelihood, AIC, BIC, parameters, number of correlations, formulas per pattern)
- `pex_add_survival_fit()` [L492–512] *(exported)*: Add a curve's parameters (same names replaced in place) and correlations (pairs among them replaced); refuses names of calculations or tables

**`R/pex_fit_survival_f.R`** — Survival curves fitted to data (D75)
- Constants [L11–31]: the distributions' parameters, log scales and location parameter (`.pex_mle_dists`, in the order of the results), the fits that start each (`.pex_mle_starts`) and an order that respects them (`.pex_mle_fit_order`)
- `.pex_log1pexp()` [L34–34]: log(1 + exp(x)) without overflow
- `.pex_gengamma_logf()` [L44–63] / `.pex_gengamma_logS()` [L72–94]: Generalized gamma log density and log survival, exact near Q = 0 (Stirling series of the constant, series of k(e^x - 1 - x), and a second-order series of log S for |Q| < 1e-5)
- `.pex_mle_loglik` [L101–145]: Log-likelihood of each distribution (events and censored rows apart)
- `.pex_num_gradient()` [L148–154]: Central-difference gradient (for BFGS)
- `.pex_num_derivatives()` [L166–193]: Five-point gradient and Hessian with steps of 1e-3 / sqrt(curvature) per axis, rescaled until settled; NULL where a curvature is not positive
- `.pex_mle()` [L204–248]: BFGS, then Newton steps with a final polishing step; converged when the Hessian is positive definite and the decrement is below 1e-8; covariance = inverse Hessian
- `.pex_kaplan_meier()` [L252–258]: Kaplan-Meier estimate at the event times, as `survfit()`
- `.pex_data_hazard()` [L266–276]: The data's hazard, events over time at risk in intervals with equal numbers of events (floor(E / 10) intervals, from 1 to 10; D78)
- `pex_fit_survival()` [L375–499] *(exported)*: Checks the data, fits each distribution (group on the location parameter) and returns the converged curves as `pex_survival_fit` objects (class `pex_survival_fits`, with the table of fits and the data)
- `.pex_mle_start()` [L503–563]: Starting values from the nested fits (closed-form exponential, Weibull to lognormal, lognormal to log-logistic, the best of Weibull, lognormal and gamma for the generalized gamma), with moment fallbacks
- `summary.pex_survival_fits()` [L567–572] / `print.pex_survival_fits()` [L575–598]: Table of fits by AIC (non-converged last, with the reason) and its print with the data and the best fits
- `plot.pex_survival_fits()` [L602–682]: `type = "survival"`: fitted curves over the Kaplan-Meier curve, one panel per group; `"hazard"`: their hazards over the data's (axis to twice the data's largest hazard); `"cloglog"`: `.pex_plot_cloglog()` (D78)
- `.pex_plot_cloglog()` [L688–725]: One panel of each group's Kaplan-Meier cumulative hazard against time, both axes on log scales
- `.pex_fit_survival_values()` [L730–736]: A curve's survival formula evaluated in the sandbox at model times
- `.pex_fit_hazard_values()` [L744–764]: A curve's hazard per unit of the data's times, from the evaluated arguments of its survival formula (closed forms, or exp(log f - log S))

**`R/pex_reconstruct_ipd_f.R`** — Patient data from published Kaplan-Meier curves (D76)
- `pex_reconstruct_ipd()` [L97–238] *(exported)*: Checks the points, numbers at risk and total; cleans the points (order, rises lowered, (0, 1), at-risk times inserted); rebuilds the patient data with `.pex_guyot()`; attributes `points` and `at_risk`; warnings for rebuilt numbers at risk or totals that differ
- `.pex_guyot()` [L247–345]: Guyot et al.'s algorithm as the authors' code computes it (same order of operations, `hist()` counts), with the guards for the code's five failures (events >= 0, none once the estimate is 0, negative at-risk exit redone, last interval of one point, zero span, unreachable total)
- `.pex_guyot_search()` [L355–372]: The code's search for a number censored (count + gap; stop rules of intervals and of the total); a repeated count or 1,000 passes keeps the nearest result

**`R/pex_engine_f.R`** — Cohort engine
- Constants [L16–19]: block size, cells per engine chunk (`.pex_max_cells`, for tunnels), probability tolerances (cell 1e-9, row sum 1e-6)
- `.pex_base_values()` [L21–23] / `.pex_label_fun()` [L25–29]: Parameter vector and run labels
- `.pex_prepare()` [L31–154]: Precompute indices and compiled formulas for the engine; flags formulas that depend on the cycle (`td`) or on the time in a state (`sd`), the transition columns that change with it, and the tracked cycles `L` per state; for a partitioned survival model, the curve of each alive state; the cells of the values at the start (`bv`)
- `.pex_row_error()` [L158–180] / `.pex_finalize_row()` [L183–210]: Complement and check one transition row
- `.pex_engine()` [L212–798]: Trace, costs, QALYs, LYs vectorized over runs, looping over cycles; a state that tracks the time spent in it keeps a runs x cycles-in-state tunnel next to the trace (sums by matrix product), runs chunked to `.pex_max_cells`; without tunnels the arithmetic is the original one; with `budget_years` it adds each run's undiscounted costs into the years after starting; values at the start (D98) start the totals, year 1 and, kept, cycle 1 and `by_state` (`cat_years`, D94); with `keep_cycles` (one run) it also keeps each cost category's cost per cycle and the life years, QALYs and costs of each state (`value_by_state()`, entry values for the state entered); with `keep_trace`, each strategy's runs x boundaries x states shares (`traces`, for calibration). Partitioned survival: `curves_at()` evaluates the curves at cycle boundaries (calculations again at those times) and `psm_shares()` checks them (0 to 1, not going up), lowers a curve above a later one and returns the shares; inflow only into the dead state
- `.pex_make_results()` [L800–854]: Assemble a `pex_results` object (incl. `by_state`, `cycles_by_category`: each category's cost per cycle, undiscounted and discounted, and `start_values`)
- `pex_run()` [L908–913] *(exported)*: Deterministic base-case run
- `print.pex_results()` [L916–933] / `.pex_fmt()` [L935–937]

**`R/pex_des_f.R`** — Patient-level simulations run by WARDEN's `run_sim()` (D86)
- Constants [L11–98]: levels, actions (`release` gives a unit of a resource back), kinds and accruals of the simulation sections, at most 1e6 patients, resources (D90: `.pex_des_resource_kinds`, `.pex_des_resource_funs` with the kind each function takes, `.pex_des_event_only`, `.pex_des_resource_methods`: WARDEN's method each reading function calls), the draws a constrained model warns about (`.pex_des_random_funs`, `.pex_des_seeded`: WARDEN's draws that take a `seed`), `.pex_des_builtins` (PEx Easy's names for WARDEN's: `strategy` = `arm`, `time` = `curtime`, `previous_time` = `prevtime`, `patient` = `i`, `patients` = `npats`, `run` = `simulation`, `psa` = `psa_bool`), `.pex_warden_names` and `.pex_warden_suffixes` (names WARDEN gives its own values)
- `.pex_des_reserved()` [L100–103]: Names a simulation's parameters, calculations, items and events cannot take; `.pex_des_seed_max()` [L107–109]: the largest seed that keeps WARDEN's seeds below R's largest integer
- `.pex_norm_items()` / `.pex_norm_events()` / `.pex_norm_reactions()` / `.pex_norm_outcomes()` [L114–151]: Normalize the four simulation sections (blank rows dropped, blank choices take their defaults); `.pex_norm_resources()` [L127–133]: resources (kind lower case, blank = `"units"`)
- `.pex_check_des_settings()` / `.pex_check_des_names()` / `.pex_check_des_items()` [L155–264]: Settings (patients, seed, accumulation), names (reserved names and endings, two events of at least two characters) and items; `.pex_des_streams()` [L234–240]: the items that are random streams (formula `random_stream(n)`); `.pex_des_row_where()` [L267–273]: where a reaction row is, in messages; `.pex_check_des_reactions()` / `.pex_check_des_outcomes()` [L275–409]: reactions (start rows only `schedule`/`set`/`set_random_n`, streams only as `set_random_n` targets, a value set at the start of an instant outcome warns) and outcomes
- `.pex_check_des_ast()` [L511–699]: A simulation formula against `.pex_des_funs` and the names it may see (no assignment, function definitions, `$`, `[[` or loops; `get_event()`/`has_event()` only in reactions, with an event's name); `.pex_des_compile()` [L745–857]: parses and checks every formula once, with each level's scope; `.pex_check_des_structure()` [L932–973]: the checks of a simulation; `.pex_check_des_resources()` [L865–910]: resources' kinds, and warnings (not constrained, random draws in a constrained model's reactions, seized but never released, unused); `.pex_des_draws()` [L914–923] / `.pex_des_seized()` [L926–930]: the random draws and the resources seized in a formula; `.pex_des_strategy_texts()` [L703–725]: the texts a formula compares with `strategy`, which `.pex_des_compile()` checks against the strategies
- `.pex_des_rename()` [L980–1014]: Built-in names to WARDEN's, `stats::f` and `flexsurv::f` in a checked formula, resource functions to `r$method()` and `shared_add()` to `shared_incr()`; `.pex_des_own_queue()` [L1069–1076]: `next_event()` to `next_event_pt()` (the patient's own next event in the constrained engine's shared queue); `.pex_des_prepare()` [L1081–1243]: what is the same in every run (WARDEN's inputs, start events, reactions, outcome lists); `.pex_des_args()` [L1270–1326]: `run_sim()` arguments for the parameter values of each run (WARDEN's `sens` for one-way and scenario runs with the same patients, `simulation` for PSA samples); `.pex_des_draw()` [L1252–1263]: the statement that draws the run's patients from the patient data with WARDEN's `replicate_profiles()`, last in its common inputs (NULL in order)
- `.pex_des_rename_timed()` [L1024–1063]: `qtimecov()`/`adj_val()` for WARDEN: formulas of `at` become `function(.time)` (with `$tte`) or expressions of `.time` (`vectorized` as `vectorized_f`, the values checked in `.pex_value`: one per time, none missing); `.pex_cycle_items()` [L92–95]: WARDEN's cycle item names of outcomes counted per cycle; `.pex_cycle_ok()`/`.pex_cycle_rule()` [L479–492]: a valid cycle length, start or number, and its rule; `.pex_plain_number()` [L495–501]: the number a formula is, or NULL
- `.pex_warden()` [L1331–1340]: PExEasy's namespace, or WARDEN's in the web version; `.pex_des_call()` [L1348–1390]: calls `run_sim()` (`run_sim_parallel()` with `ncores` for `cores` > 1) from an empty environment, quietly, keeping the session's random numbers, options and future plan stack; `.pex_restore_options()` [L1395–1402]: sets back the options a call changed and removes those it added (kept when a package loaded meanwhile); `.pex_check_cores()` [L1409–1438]: `cores` a whole number up to `future::nbrOfWorkers(future::multisession)`, 1 in the web version, and for simulations PExEasy loaded from its installed copy; `.pex_des_error()` [L1444–1467]: WARDEN's error with its run, strategy, patient and event (on several cores, a hint to run on one)
- `.pex_des_engine()` [L1479–1523]: Runs a simulation for runs x parameters, returning the cohort engine's matrices (and with `keep_patients` the patients' totals, events and outcomes; `psa` or `replicate` seed the runs as PSA samples, `psa` also sets `psa_bool`; `cores` for those runs); `.pex_des_patients()` [L1528–1587]: those from WARDEN's patient-level data; `.pex_des_by_year()` [L1599–1734]: each year's results and costs by category (year k from k - 1 up to k; WARDEN's row values shared by time, discounted time or cycles started; instants in the event's year); `.pex_des_survival()` [L1739–1750]: share whose simulation has not ended, at 0 and each end time; `.pex_des_diagnostics()` [L1754–1765]: WARDEN's warnings and patients whose first event is after time 0 when values accumulate forward
- `.pex_des_results()` [L1769–1789]: The results of a run; `.pex_des_run_inputs()` [L1797–1806]: what a run depends on (the app keeps a simulation's results while it is identical; not the name, description, results-neutral sections, scenarios, correlations, distributions and ranges, threshold, currency or comparator); `.pex_des_mc_se()` [L1811–1826]: Monte Carlo standard errors of the means and of the differences from the comparator (same patients); `.pex_assert_cohort()` [L2035–2040]: stops analyses that need a cohort's results by cycle or many runs
- `pex_replicate()` [L1879–1941]: Repeats the base case `n` times for each number of patients, each run with other patients (Monte Carlo error; WARDEN's `n_sim` with `psa_bool = FALSE`; `cores`); `summary.pex_replicate()` [L1950–1980]: mean, SD and CV over the runs of each strategy's cost, QALYs, LYs and the incremental results, ICER and INMB; `.pex_replicate_values()` [L1986–1993]: each run's outcome of a strategy (incremental ones against the comparator), shared by the summary and `pex_plot_replicate()`; `.pex_replicate_table()` [L2003–2012]: that summary formatted (labels `.pex_replicate_measures`, digits `.pex_replicate_digits`); `print.pex_replicate()` [L2017–2031]
- `pex_event_effects()` [L2085–2099] *(exported)*: What the start and each event of a simulation change, in WARDEN's `extract_from_reactions()` form (by event, type item/event/end, name, definition, condition; start rows and removals included); `.pex_event_summary()` [L2105–2130]: the app's table for a strategy (what each schedules, moves, removes and sets, whether it ends; "(if condition)")
- `.pex_des_code()` [L2137–2161] / `.pex_des_block_code()` [L2163–2168]: Statements of the WARDEN script (numbers that read back exactly; the patient data as a list of vectors); `.pex_des_script()` [L2172–2242]: the WARDEN script of the base case, with the same results as `pex_run()`
- `.pex_example_warden_ssd()` [L2251–2312]: WARDEN's Sick-Sicker-Dead example (inputs, one-way ranges, PSA distributions, scenarios) as a simulation model
- `.pex_example_warden_markov()` [L2321–2376]: WARDEN's Markov article as a one-patient simulation (state membership as items, a yearly event)
- `.pex_example_warden_inputs()` [L2382–2424]: WARDEN's inputs article (one-way ranges, PSA distributions, two scenarios)
- `.pex_example_warden_ssd_stream()` [L2521–2584]: WARDEN's random streams article (two streams per patient, a luck adjustment, one-way ranges, PSA, scenarios)
- `.pex_example_warden_ebc()` [L2597–2824]: WARDEN's early breast cancer article (twelve events, conditional first events, adverse events from a stream, an instant cost); with `uncertainty = TRUE` its uncertainty article (`warden_uncertainty`: run items that draw utilities, costs and coefficients when `psa`)
- `.pex_example_warden_avoiding_cycles()` [L2833–2937]: WARDEN's avoiding cycles article, with a yearly event (`TRUE`) or with `qtimecov()`, `adj_val()` and a cost counted per cycle (`FALSE`)
- `.pex_example_warden_ipd()` [L2945–3073]: WARDEN's IPD article: 500 trial patients' sex and age as patient data (drawn with a fixed seed, the session's random numbers kept), flexsurv Weibull coefficients, seeds from `paste0()`
- `.pex_example_warden_colon()` [L3083–3387]: WARDEN's colon cancer article after Degeling et al.: one to one (`FALSE`: inputs as parameters, luck items, `qllogis()` cure mixtures, events per cycle) or reworked (`TRUE`: run items that draw in a PSA with `mvrnorm()`, costs per cycle with WARDEN's cycle items); `.pex_colon_covariance()` [L3392–3414]: the covariance matrices of its two fitted curves
- `.pex_example_warden_scotcvd()` [L3425–3816]: WARDEN's Scottish CVD article (Lin and Briggs): the workbook's coefficients as run items (`%.15g`, calibration in formulas), tables of each sex as patient items, splines as segment matrices picked by `findInterval()` in `adj_val(vectorized = TRUE)`
- `.pex_example_warden_ssd_constrained()` [L2439–2513]: WARDEN's resource constrained article: 650 beds (units) and a shared counter, `seize()` at sicker, `release` at death resuming sicker, constrained, its one-way ranges, PSA distributions and scenarios
- `.pex_check_des_patient_data()` [L416–476]: Patient data: whole patients from 1 with no gaps or repeats for every variable, numbers, at least as many patients as the setting in order or without replacement; the weights of a draw (finite, at least 0, enough above 0)

**`R/pex_analysis_f.R`** — Incremental analysis, PSA, DSA, thresholds, scenarios
- `.pex_comparator()` [L5–9] (never throws) / `.pex_assert_strategy()` [L11–16]
- `pex_icer()` [L47–113] *(exported)*: Frontier with strong and extended dominance
- `pex_compare()` [L136–161] *(exported)*: Pairwise comparison with quadrants and INMB (no rows for one strategy)
- `pex_horizon()` [L200–242] *(exported)*: Results for every time horizon from the running totals of `results$cycles` (exact: a horizon of k cycles is the first k cycles), incremental results and the optimal strategy per horizon
- `.pex_horizon_sentence()` [L246–270]: The strategy with the highest NMB over each range of horizons, in years
- `pex_budget_impact()` [L369–508] *(exported)*: Budget impact from the model's budget table: each year's starters followed as a cohort from the model's start (each cycle's share of each year, exact for cycles that divide a year), undiscounted costs of each year by strategy and cost category, impact and running total (Sullivan et al. 2014, D72); from a PSA, each sample's budget impact from its `costs_by_year`, means with 95% intervals, `prob_increase` and `samples` (D94); `print.pex_budget_impact()` [L511–526]; `.pex_year_shares()` [L532–540]: the share of each cycle in each year after starting (years x cycles); `.pex_psa_kept_problem()` [L663–674]: why a PSA cannot give the budget impact of a budget of so many years (no yearly costs kept, or too few), or NULL; `.pex_psa_budget_years()` [L679–683]: the years of yearly costs a PSA keeps (0 without a usable budget table); of a scenario analysis, each run's budget impact from its own `costs_by_cycle` (D95): `.pex_budget_people()` [L544–552]: the people who start each strategy in each year with each mix; `.pex_budget_per_person()` [L561–574]: each strategy's cost per person in each year after starting (costs at the start moved to year 1, D98); `.pex_budget_costs()` [L579–589]: each year's costs of a mix (shared with the base case); `.pex_budget_of_scenarios()` [L597–644]: each run's years and totals with the change from the base case (a run shorter than the budget: NA with a note); `print.pex_budget_scenarios()` [L647–659]
- `pex_by_state()` [L720–753] *(exported)*: One outcome (QALYs, life years, costs; discounted or not) by health state for each strategy, increments against the comparator and a Total row (column names made unique)
- `.pex_survival_curves()` [L760–785]: Curves of the base case from the trace (PSM: running sums of the alive states' shares, one matrix product; otherwise the share alive), one data frame per strategy with `time`; `.pex_median_time()` [L789–794]: first time at or below 50%, straight lines between boundaries
- `pex_survival_summary()` [L831–851] *(exported)*: Median, mean over the horizon (model's correction, undiscounted; OS mean = `ly_undisc`) and share at the end of each curve, by curve then strategy (D63)
- `pex_compare_observed()` [L900–930] *(exported)*: Largest difference between each curve (straight lines between boundaries, `approx(rule = 2)`) and its observed points within the horizon, with its time, by curve then strategy (D68)
- `.pex_money()` / `.pex_interpret()` [L932–977]: Plain-language result sentences
- `summary.pex_results()` [L986–1000] / `print.pex_summary()` [L1003–1040]
- `.pex_qtriangle()` / `.pex_quantile()` [L1044–1060]: Inverse CDFs for sampling
- `pex_se_from_ci()` [L1093–1117] *(exported)*: Standard error of a normal, lognormal (log scale), beta or gamma parameter from a confidence interval (D60)
- `.pex_check_n()` [L1119–1130]: Whole-number argument check
- `pex_sample_parameters()` [L1164–1192] / `pex_run_psa()` [L1261–1333] *(exported)*: Seeded PSA in chunks (`cores` for a simulation's samples; `scenario`: the PSA of the scenario's model, with its new warnings, D92; `costs_by_year` of a budget table's years, D94)
- `as.data.frame.pex_psa()` [L1337–1346] *(exported S3)*: a row per sample: parameters, then each strategy's discounted costs, QALYs, life years (the app's *Download samples*)
- `summary.pex_psa()` [L1356–1397] / `print.pex_psa_summary()` [L1400–1430]
- `pex_ceac()` [L1448–1461] / `pex_evpi()` [L1483–1496] *(exported)*
- `pex_expected_loss()` [L1525–1544] *(exported)*: expected loss of each strategy per WTP (mean of each sample's best NMB minus its NMB, the EVPI's arithmetic, so the optimal strategy's loss is the EVPI; D66)
- `.pex_assert_psa()` [L1609–1613]
- `pex_population()` [L1575–1591] *(exported)*: People a decision affects, discounted yearly from year 1 undiscounted (Rothery et al. 2020, D56); `.pex_check_population()` [L1593–1598] / `.pex_voi_population()` [L1602–1607]: multiply per-person EVPI/EVPPI (and an EVPPI's `evpi` attribute) by `population` and set the attribute (also used by the app)
- `pex_evppi()` [L1702–1786] *(exported)*: EVPPI of each parameter, and of groups given as list elements, by regression on the PSA samples (Strong et al. 2014, D50, D69; five or more by Gaussian process, D93), per person or times `population`; `n_parameters` column
- `.pex_evppi_targets()` [L1791–1800]: Default targets of `pex_evppi()`: every parameter with a distribution, then the model's usable groups the PSA has enough samples for; `left_out` lists groups needing more
- `pex_convergence()` [L1839–1872] *(exported)*: Running mean INMB of each strategy against the comparator after 1..n PSA samples with its 95% Monte Carlo interval, from cumulative sums of the centered INMB (D57)
- `.pex_cr_basis()` [L1880–1914]: mgcv's "cr" basis X and penalty S for K knots at evenly spaced distinct values (ranks when knot spacings differ over 1e6 times)
- `.pex_smooth_fit()` [L1924–1963]: mgcv's "cr" cubic regression spline in base R (10 knots, one basis for all strategies, penalty by GCV with factor 1.4 on a 0.001-decade grid) or the straight line, whichever has the lower GCV; ranks when knot spacings differ over 1e6 times; group means below four distinct values
- `.pex_group_knots()` [L1967–1967] / `.pex_group_samples()` [L1972–1975]: Knots per parameter of a group's regression (5, or 4 for four parameters, as voi) and the samples it needs (2 x coefficients: 50, 250, 512; 512 for five or more)
- `.pex_tensor_fit()` [L1990–2067]: Group regression, mgcv's te(..., bs = "cr") in base R: row-wise Kronecker basis, sum-to-zero constraint, one penalty per parameter by GCV x 1.4 between 1e-5 and 1e7 x mean diag(X'X) (common grid, L-BFGS-B, single-penalty sweeps; D69)
- `.pex_gp_fit()` [L2075–2101]: Group of five or more: voi's Gaussian process on the first `max_n` (5,000) samples rescaled to 0-1, hyperparameters of each column from the first min(30d, 250); a plain error when no parameter varies (D93)
- `.pex_gp_hyper()` [L2107–2122]: Correlation lengths and nugget at the posterior mode (voi's `estimate.hyperparameters()`): Nelder-Mead from 0, restarted until the log values move < 0.05 (at most 50)
- `.pex_gp_log_post()` [L2135–2154]: Log posterior of log correlation lengths and log nugget (voi's `post.density()`, Cholesky form; prior as a product, as voi)
- `.pex_gp_fitted()` [L2162–2179]: Gaussian process posterior mean y - nu S^-1 (y - H beta), S built a column at a time, solved by its Cholesky factor
- `pex_run_dsa()` [L2201–2233] / `pex_tornado()` [L2257–2306] / `pex_dsa_fill_ranges()` [L2325–2340] *(exported)*
- `pex_threshold()` [L2381–2460] *(exported)*: Values of one parameter where the INMB is 0 (grid of n runs in one engine call, then `uniroot()` to 1e-14 of the range), with regions; none when the strategies do not differ; `.pex_threshold_sentence()` [L2463–2491] (also used by the app) / `print.pex_threshold()` [L2494–2499]
- `pex_twoway()` [L2536–2614] *(exported)*: Optimal strategy over an n x n grid of two parameters (one engine call in chunks of 5,000 runs, plus the base case; D52); `.pex_twoway_sentence()` [L2617–2639] (also used by the app and report) / `print.pex_twoway()` [L2642–2646]
- `.pex_apply_changes()` [L2654–2675]: Apply one scenario's changes (a calculation's own name in its scenario formula is its base formula)
- `.pex_warning_key()` [L2680–2686]: Warning text with numbers masked, to drop scenario warnings the base case already has
- `pex_apply_scenario()` [L2709–2712] / `pex_run_scenarios()` [L2799–2872] (keeps each cohort run's `costs_by_cycle`, D95, and `costs_at_start`, D98) / `pex_compare_scenarios()` [L2895–2929] *(exported)*; `print.pex_scenarios()` [L2932–2956]
- `.pex_scenario_rows()` [L2717–2731]: The checked changes of one scenario (stops on an unknown name or a change that cannot be applied); `.pex_scenario_warnings()` [L2741–2752]: a scenario's warnings that the base case lacks, with rounding notes (parameter warnings left out, or only those naming the DSA); `.pex_uniform_changes()` [L2757–2763]: a scenario's changes to uniform parameters

**`R/pex_calibrate_f.R`** — Calibration of parameters to targets (D101)
- `pex_calibrate()` [L113–400] *(exported)*: Checks the parameters, method (Brent for one, else Nelder-Mead), bounds (Brent: DSA range, either order), targets and starts; runs only the strategies with targets; each evaluation is one engine run with `keep_trace` (shares joined by straight lines between boundaries); `feasible_shares()`: a point outside the bounds, not allowed by a distribution or where the model stops is infinite (Brent: the largest number, as `optimize()` would) and counted as infeasible; `stats::optim()` per start; warnings for searches that fail or do not converge, for Brent meeting infeasible values, and for values at or near a bound or the edge of the feasible values
- `.pex_by_parameter()` [L404–417]: A value per parameter from NULL, a vector in their order, or one named by some of them
- `.pex_start_values()` [L420–451]: The starts as a matrix with a row per search
- `.pex_calibration_targets()` [L455–473]: Checks the targets (strategy, state, time within the horizon, share 0 to 1, weight >= 0 with one above 0), row messages
- `.pex_value_fits()` [L654–663]: TRUE where a value passes its distribution's value checks that stop the model (beta strictly in (0, 1) with SE^2 < v(1 - v), gamma/lognormal > 0, triangular within min/max)
- `.pex_convergence_text()` [L666–674]: Why `optim()` stopped without converging
- `print.pex_calibration()` [L677–695]: Parameters, targets with the shares at the start and calibrated, the sum and evaluations, a table of the searches when there are several
- `.pex_model_targets()` [L476–483] / `.pex_usable_targets()` [L487–495] / `.pex_target_problems()` [L505–532] / `.pex_row_problems()` [L498–500] / `.pex_join_problems()` [L536–541]: The model's targets for `pex_calibrate()` (a blank weight is 1), each row's problem, row messages; a matrix of problems (a column per kind) joined per row
- `.pex_parse_starts()` [L546–553] / `.pex_calibration_parameters()` [L559–601] / `.pex_section_starts()` [L606–612]: Starts as numbers (blank: none; NULL when not numbers); the parameters to calibrate with each row's problem, problems by kind (parameter, bounds, starts, outside, count: arguments of `pex_calibrate()` replace the last four) and starts; the starts as a matrix (a row per search, one start repeated)
- `.pex_calibration_sections`: the sections of the calibration's warnings, which scenario, scenario PSA and subgroup runs leave out
- `.pex_check_calibration()` [L620–637] / `.pex_target_cells()` [L642–648]: `pex_validate()`'s warnings about calibration rows and about no target weighing above 0 (cohort models); the cycle boundaries and weights joining a target's share
- `.pex_calibration_tables()` [L701–727] / `.pex_calibration_align()` [L731–734] / `.pex_calibration_sentence()` [L738–756]: A calibration's tables (parameters, targets, searches; infinite bounds "none") and sentence, shared by print, the app, the report and the methods
- `.pex_calibration_matches()` [L762–771] / `.pex_uses_calibration()` [L774–777] / `.pex_calibration_use_sentence()` [L779–786]: A calibration of this version of the model, the calibrated values aside and both calibration sections unchanged; whether the base case uses them exactly
- `.pex_targets_table()` [L790–798] / `.pex_targets_sum()` [L800–803] / `.pex_targets_note`: The comparison with the targets as the app and the report show it
- `pex_compare_targets()` [L833–854] / `pex_plot_calibration()` [L874–940] *(exported)*: The base case's shares at the model's usable targets; a panel per state with targets (lines per strategy, dashed at the start of a calibration, targets as ringed points)

**`R/pex_subgroups_f.R`** — Subgroups, each run as its own model and pooled by weights (D87)
- `pex_set_subgroups()` [L36–90] *(exported)*: Both subgroup sections from a table with a row per subgroup and a column per input (numbers as exact text); stops on any problem
- `pex_run_subgroups()` [L129–188] / `pex_compare_subgroups()` [L214–246] *(exported)*: Base case, each subgroup as its own run (no values: the base case's results), population = the subgroups' results weighted by their shares; its ICER from the means; `print.pex_subgroups()` [L271–301] with `.pex_share()` [L249–251] (shares as percentages)
- `.pex_subgroup_table()` [L255–260]: one strategy's comparison by subgroup as the app and the report show it
- `.pex_subgroup_runs_table()` [L264–268]: every run's results per person, shown for a model of one strategy

**`R/pex_io_f.R`** — JSON, links, R script export, examples
- `.pex_need()` [L11–16]: Check a suggested package is installed
- `.pex_version()` [L21–23]: PExEasy's version for script headers and reports (option `pexeasy.version` in the web build)
- `.pex_num_text()` [L27–36]: Shortest text that reads back as the exact double
- `pex_to_json()` [L61–93] / `pex_from_json()` [L111–117] / `pex_write_json()` [L161–165] / `pex_read_json()` [L169–171] *(exported)*: JSON via `jsonlite::parse_json` (never `fromJSON`)
- `.pex_model_from_json()` [L121–157]: JSON text to a model (a null number setting or analysis setting reads back as NA); `fn` names the caller in the unknown-names warning
- `.pex_link_max` [L177–177] / `.pex_link_long` [L178–178]: 50,000 characters of model per link; the app notes links over 8,000 (D73)
- `.pex_link_encode()` [L186–193] / `.pex_link_decode()` [L198–233]: Text to and from a gzip file in URL-safe base64 through a temporary file (`memDecompress()` never returns from cut data); NULL unless whole and unchanged (CRC by `gzfile()`, stored length)
- `.pex_link_payload()` [L236–236]: The part of a model's link after `#model=`
- `pex_to_link()` [L267–283] / `pex_from_link()` [L287–312] *(exported)*: Links that hold a model, for the web version
- `.pex_r_str()` / `.pex_r_value()` / `.pex_r_vector()` / `.pex_r_df()` [L318–366]: R code writers
- `pex_to_r_script()` [L388–400] *(exported)*: Standalone R script that rebuilds the model (only the changed analysis settings), or for a simulation a WARDEN script (`.pex_des_script()`); `.pex_model_script()` [L404–455]: the cohort model's script; `.pex_script_analyses()` [L459–536]: its commented analyses with the saved analysis settings (D83)
- `pex_example()` [L722–749] *(exported)*: `"hiv"`, `"thr"`, `"sick_sicker"`, `"sick_sicker_time"` (progression by time spent Sick, D54), `"cancer_psm"` (partitioned survival, made-up inputs, D62), each with illustrative scenarios; builders [L336–699]

**`R/pex_changes_f.R`** — The changes between two versions of a model (D80)
- `.pex_change_keys` [L6–19]: The columns that identify a row of each section (a correlation's pair in either order); `.pex_change_sections` [L21–33] / `.pex_change_fields` [L37–45] / `.pex_change_settings` [L46–56]: the app's names of sections, fields and settings
- `.pex_change_text()` [L76–87]: Values as text: numbers with 15 significant digits, never scientific; yes/no; missing values blank
- `pex_changes()` [L136–288] *(exported)*: Model and settings changes, then per section rows matched by key and occurrence (numbers exact, `%.17g`): changed fields, removed rows, added rows; 17 digits where 15 would show two numbers alike; `print.pex_changes()` [L291–312]

**`R/pex_plot_f.R`** — Base graphics plots and SVG diagram
- Palette and inks [L8–11]; `.pex_series_col()` / `.pex_series_lty()` [L15–16]
- `.pex_tick_labels()` / `.pex_par()` / `.pex_widen()` / `.pex_frame()` [L18–79]: Shared plot styling (`.pex_frame(ylog = TRUE)` / `xlog = TRUE`: log axes, `axTicks()` ticks each labeled on its own scale; `xat`: given x ticks, `xlabels` their labels); `.pex_num_label(x, digits = 3)` [L66–68]: numbers in full (also used by threshold sentences and the app's DSA table)
- `.pex_legend_grid()` [L88–93] / `.pex_legend()` [L98–103]: Legends that wrap to the device width
- `.pex_outcome_label()` [L839–846] / `.pex_outcome_bars()` [L852–865]: Axis title of an incremental outcome; one bar per row of a comparison with a gray reference row and dashed line (scenario and subgroup plots); `.pex_bars()` [L870–903]: the bars, with notes in place of missing values and the axis widened to fit the notes
- `pex_plot_trace()` [L238–281] / `pex_plot_survival()` [L285–344] (observed survival as points, legend key not merged) / `pex_plot_tornado()` [L348–396] / `pex_plot_ce_plane()` [L400–438] / `pex_plot_frontier()` [L442–503] / `pex_plot_ceac()` [L507–537] / `pex_plot_expected_loss()` [L541–578] / `pex_plot_evpi()` [L582–599] / `pex_plot_evppi()` [L603–645] / `pex_plot_convergence()` [L649–696] / `pex_plot_replicate()` [L700–784] (each run's result per number of patients spread in run order, mean line, ±1 SD bar and CV from `summary()`) / `pex_plot_horizon()` [L788–836] / `pex_plot_scenarios()` [L907–922] / `pex_plot_subgroups()` [L926–989] (bars as scenarios, the population as reference; above 30 subgroups a histogram weighted by the shares) / `pex_plot_threshold()` [L993–1036] / `pex_plot_twoway()` [L1040–1129] / `pex_plot_budget_impact()` [L1133–1176] (paired bars of each year's costs with both mixes, the impact above them; of a PSA: `.pex_plot_budget_psa()` [L1181–1212], each year's mean impact as a bar with its 95% interval as a whisker; of scenarios: `.pex_plot_budget_scenarios()` [L1216–1223], each run's total as a bar, the base case as reference) *(exported, `?pex_plots`; the two-way map interpolates each strategy's NMB bilinearly on 201 x 201 points for drawing, white contour lines where the optimal strategy changes, names placed where they fit by window sums)*
- `.pex_xml()` / `.pex_svg_text()` [L1227–1241] / `pex_diagram_svg()` [L1284–1326] *(exported)*: State diagram as SVG text; a simulation's event diagram through `.pex_event_diagram_svg()` [L1506–1569] (start, events, End; arrows per pair: schedule, "changes time", "removes", end; dashed when every row has a condition; hover texts)
- `.pex_svg_note()` [L1329–1334]: grey text in place of a diagram; `.pex_diagram_rows()` [L1338–1344]: boxes in centered rows of five; `.pex_svg_diagram()` [L1353–1501]: boxes and arrows as SVG for both diagrams (loops, arcs over a row that widen the image, two-way pairs, labels, dashed class `ec`, triangle arrowheads without ids, `width`/`height` = natural size; D96)

**`R/pex_report_f.R`** — Model report (one self-contained HTML page, D48)
- `pex_report()` [L57–115] *(exported)*: Report of the model, checks, checklist, results, the repeated runs of a simulation (`replicate`) and the DSA/threshold(s)/two-way/scenario/PSA results it is given (refuses results of another model version); content security policy forbids scripts and loading
- `.pex_report_css` [L186–206]: Page and print styles
- `.pex_check_analyses()` [L121–154] / `.pex_wtp_grid()` [L174–184]: Analyses given to the report or the methods checked (results of this version only, `replicate` last; messages name the calling function) and the thresholds of the curves (default 101 from 0 to 5 x WTP)
- `.pex_summary_tables()` [L268–304] / `.pex_cycle_text()` [L307–311] / `.pex_states_table()` [L315–326] / `.pex_uncertainty_text()` [L329–334] / `.pex_formula_table()` [L337–340]: Shared with the methods: results, pairwise and full incremental tables; "1 year"; states (time in state column with tunnels, no share at start in a PSM); a parameter's uncertainty; a strategy's formulas
- `.pex_html_table()` [L210–230] / `.pex_html_plot()` [L233–242] / `.pex_report_num()` [L245–250]: Escaped tables, plots as base64 PNG, numbers to 7 digits in full
- `.pex_observed_table()` [L786–791] / `.pex_observed_note`: The comparison with observed survival as shown in the app and the report
- `.pex_check_calibration_result()` [L159–169]: A calibration given to the report or the methods: a `pex_calibration` of this version of the model, the calibrated values aside
- `.pex_report_targets()` [L816–828] / `.pex_calibration_plot_height()` [L832–835] / `.pex_report_calibration()` [L837–861]: The comparison with the targets in the results; plot height by states; the Calibration section (sentence, use, warnings, tables, plot)
- `.pex_budget_table()` / `.pex_budget_strategy_table()` / `.pex_budget_category_table()` [L865–886] / `.pex_budget_note`: Budget impact tables as shown in the app and the report; `.pex_report_budget()` [L977–1000]: report section (or why the budget impact cannot be shown); `.pex_budget_psa_table()` [L895–909] / `.pex_budget_psa_note`: the budget impact of a PSA's samples as a table; `.pex_analysis_budget()` [L947–954]: the budget impact of a PSA or a scenario analysis with the model's current budget table (or the sentence that says why not); `.pex_report_psa_budget()` [L959–975]: its part of the report's PSA section; `.pex_budget_scenarios_table()` [L920–927] / `.pex_budget_scenarios_notes()` [L930–934] / `.pex_budget_scenarios_note`: the budget impact of each scenario as a table, the runs not computed, the note (app and report); `.pex_report_scenarios_budget()` [L1141–1160]: its part of the report's scenario section (D95); `.pex_scenario_checks_shown()` [L1134–1136]: the scenarios' warnings without the budget table's, which may be stale (report and app)
- `.pex_budget_problem()` [L1004–1013]: Why the budget impact cannot be computed (`see`: where the checks are, "Checks" in the report), or NULL
- `.pex_evppi_note()` [L1332–1374]: Note under the EVPPI: groups left out for want of samples, estimates more than 1% above the EVPI and groups more than 1% below one of their parameters
- `.pex_report_subgroups()` [L1165–1209]: the report's Subgroups section (subgroups, changes, each strategy's plot and table, or the results per person with one strategy, warnings)
- `.pex_report_summary()` [L252–262] / `.pex_report_model()` [L343–433] (incl. the observed survival table) / `.pex_report_replicate()` [L705–729] (Monte Carlo error: table and ICER plots) / `.pex_report_results()` [L731–753] / `.pex_report_by_state()` [L755–768] / `.pex_report_survival()` [L798–812] / `.pex_report_horizon()` [L1015–1024] / `.pex_report_dsa()` [L1026–1053] / `.pex_report_threshold()` [L1055–1070] / `.pex_report_twoway()` [L1072–1085] / `.pex_report_scenarios()` [L1091–1128] / `.pex_report_psa()` [L1213–1306] (`.pex_report_psa_scenario()` [L1309–1326]: the scenario's changes and warnings) / `.pex_report_convergence()` [L1376–1396]: Report sections (`.pex_survival_table()` and `.pex_survival_note` are shared with the app; the PSA section ranks parameters by EVPPI, per person or for a population, and ends with the convergence plot and Monte Carlo standard errors)
- `.pex_report_inputs()` [L437–510]: Inputs part of the model section (parameters, correlations, calculations, tables, scenarios; observed survival and budget only for cohort models); `.pex_des_settings_table()` [L514–540] / `.pex_des_tables()` [L542–572]: a simulation's settings and its events, items, reactions and outcomes as display tables; `.pex_report_des_model()` [L609–649] / `.pex_report_des_results()` [L679–700]: a simulation's model and results sections (undiscounted results, outcomes, events per patient); `.pex_report_patient_data()` [L652–677]: patient data summarized per variable; `.pex_des_resources_note()` [L575–590]: what the resources were and how the patients shared them (constrained or not; report and methods); `.pex_event_diagram_note` [L593–598]: how to read the event diagram (app and report; the report draws it once, or per strategy when a reaction is for one)

**`R/pex_methods_f.R`** — Methods file in fixed sentences and equations (D84)
- `pex_methods()` [L71–112] *(exported)*: The methods of a model and of the analyses given, as Markdown with LaTeX equations or a web page (format from the file name or `format`); the report's checks; nothing written freely, only the date line changes between runs
- `.pex_doc_code()` / `.pex_doc_math()` / `.pex_doc_url()` / `.pex_doc_text()` [L122–138]: Pieces of text (formulas; symbols with their TeX and HTML; addresses); lists spliced in at any depth, NULLs left out
- `.pex_doc_h()` / `.pex_doc_p()` / `.pex_doc_note()` / `.pex_doc_eq()` / `.pex_doc_ul()` / `.pex_doc_table()` / `.pex_doc_where()` [L140–157]: Blocks of a document
- `.pex_md_text()` [L164–173] / `.pex_md_code()` [L178–184] / `.pex_md_inline()` [L186–201] / `.pex_md_table()` [L206–223] / `.pex_doc_md()` [L225–237]: Markdown (markup characters escaped, no line starts a block, code spans with a longer fence, pipe tables with `|` escaped)
- `.pex_html_inline()` [L239–251] / `.pex_methods_css` / `.pex_doc_html()` [L270–289]: The web page (CSP, no scripts, the report's style)
- `.pex_and()` [L292–296] / `.pex_methods_cycles()` [L317–322] / `.pex_methods_rate()` [L324]: "a, b and c"; cycles and horizon; a rate in percent
- `.pex_uses_own_name()` [L1282–1287]: which scenario or subgroup changes give a calculation a formula with its own name
- `.pex_methods_subgroup_point()` [L1290–1295]: the key point of a subgroup analysis
- `.pex_methods_subgroups()` [L1299–1358]: the methods' Subgroups section (its own, not a sensitivity analysis: runs, pooling equation, Zaric 2003, tables, own-name and simulation notes)
- `.pex_methods_calibration()` [L1081–1173]: the methods' Calibration section, before the sensitivity analyses (parameters, measure of fit, search and its settings, tables, result, use, PSA note; Vanni 2011, Alarid-Escudero 2018 for several searches)
- `.pex_methods_head()` [L300–314] / `.pex_methods_key_points()` [L333–398] / `.pex_methods_structure()` [L400–448] / `.pex_methods_calculations()` [L451–705] / `.pex_methods_inputs()` [L970–1014] / `.pex_methods_formulas()` [L1029–1078] (`.pex_methods_start()` [L1017–1026]: where m_0 comes from when strategies have starting shares) / `.pex_methods_analyses()` [L1176–1278] (repeated runs and subgroups left out of "No sensitivity analysis was run") / `.pex_methods_replicate()` [L1361–1403] (Monte Carlo error, CV equation) / `.pex_methods_psa()` [L1405–1586] (`.pex_methods_psa_label()` [L327–331]: "probabilistic" with the scenario; `.pex_methods_psa_scenario()` [L1590–1612]: its changes) / `.pex_methods_budget()` [L1614–1687] / `.pex_methods_results()` [L1689–1694] / `.pex_methods_references()` [L1696–1764]: Sections (equations chosen by the model type, correction, discount timing, one-off values and tunnels; analyses from their own settings, a PSA of one strategy up to its sampling; EVPPI groups as used; references only for the methods used)
- `.pex_methods_des_key_points()` [L709–772] / `.pex_methods_des_structure()` [L774–783] / `.pex_methods_des_formulas()` [L785–838] / `.pex_methods_des_calculations()` [L840–921]: A simulation's sections (WARDEN credit, events and strategies, items, reactions and outcomes, continuous discounting, instant values, accumulation, Monte Carlo standard errors); `.pex_methods_comparison()` [L925–968]: the comparison equations shared by both kinds of model

**`R/pex_app_fit_f.R`** — App step 6a, fitting survival curves (D77)
- `.pex_read_pasted()` [L11–60]: Two pasted columns (points: time, survival; numbers at risk: time, n): tab, semicolon, comma or spaces, the first that splits every line in two; blank lines skipped; a first line with no number is a header; refusals name the line; attribute `lines`
- `.pex_file_lines()` [L65–72]: A file's lines in UTF-8 (byte-order mark removed by its bytes, Latin-1 lines converted, all marked UTF-8)
- `.pex_read_data_file()` [L81–123]: A CSV, semicolon, tab or space separated file with names in its first line, read with `read.table()` without its blank lines; refusals for empty files, field counts, unclosed quotes, one column, missing or repeated names
- `.pex_place_formula()` [L129–162]: A formula into a strategy's curve of an alive state (PSM) or its transition (Markov), replaced in place or added
- `.pex_fit_message()` / `.pex_rebuild_message()` [L167–192]: The fit's and the rebuild's messages in the page's words (no function name, the file's or pasted line, the boxes' names)
- `.pex_fit_note()` [L196–209]: A note under a button: what was done, then warnings or the error (`pex-check` styling)
- `.pex_fit_ui()` [L211–343]: The nav panel: Data (file or published curves), Fit (name, groups, distributions, clock, table, plot with *Plot* `fit_plot_type`: survival, hazard or log cumulative hazard), Add to the model
- `.pex_fit_server()` [L349–702]: The page's logic (file and line numbers, a bad file clears the last one, time or event columns of numbers with commas refused, groups that keep the user's ticks, rebuilds, fits, adding parameters or placing a formula in one undo step, selects kept in step with the model); returns `data`, `rebuilt`, `fits`

**`R/pex_app_guided_f.R`** — The guided view, an adaptation of the expert view (D85)
- `.pex_guided_text` [L14–169]: The guided notes, paragraphs per step or page (16 keys: start ... export)
- `.pex_guided()` [L172–178]: A guided note `div.pex-guided[data-pex-guide]`, title then paragraphs; text only (no input, button or link); unknown key = error
- `.pex_expert_options` [L181–189]: The four expert-only options (discount_timing, correlations, value_of_information, r_script) with reasons
- `.pex_expert()` [L193–198]: Marks a tag expert-only (class `pex-expert`, `data-pex-option`): hidden in the guided view, never removed
- `.pex_expert_options_used()` [L202–223]: The expert-only options a model uses, with where they are, for the Status panel
- `.pex_view_switch()` / `.pex_welcome()` [L227–262]: The Guided/Expert switch (plain buttons, `data-pex-view`) and the first-visit dialog `#pex-welcome`; `pex-app.js` sets the view from the cookie `pexeasy_view`

**`R/pex_app_grid_f.R`** — Grid data for the app
- `.pex_named_sections` / `.pex_formula_name_sections` / `.pex_des_name_sections` / `.pex_id_sections` / `.pex_matrix_sections` [L16–22]; `.pex_formula_columns` [L25–30]: the formula columns that renames rewrite
- `.pex_col()` / `.pex_grid_columns()` / `.pex_grid_values()` [L36–194]: Column specs (selects with `labels` for stored values, `counts` (a choice that keeps a row) and `initial` (a new row's choice); simulation grids: events, resources (kind units/shared), items, reactions (release targets: resources of units), outcomes; the scenario settings of a simulation are the discount rates; the states grid of a partitioned survival model has no share at start or time tracking; the scenario *Change* column offers parameters, calculations and settings; the correlation columns offer parameters with a distribution; the observed survival grid offers the strategies and "Overall survival" plus the alive states but the last; the budget grid offers the strategies); `.pex_grid_states()` [L200–205]: rows of a matrix grid (curves: alive states, plus a dead state that has a curve)
- `.pex_grid_get()` [L207–217] / `.pex_grid_get_matrix()` [L219–253]: Model section to grid rows (`.id` column for `.pex_id_sections`)
- `.pex_grid_rows()` / `.pex_grid_fail()` [L256–262]
- `.pex_optional_numbers` [L273] / `.pex_grid_bad_number()` [L277–290]: Refuse text in optional number cells (SE, min, max, DSA low/high, time limit), in observed survival's time and survival and in the budget's year and people
- `.pex_grid_bad_starts()` [L294–302]: Refuse starts of the parameters to calibrate that are not numbers separated by spaces or semicolons
- `.pex_grid_set_subgroups()` [L590–624]: subgroups grid edits by row id (names given and unique; renamed subgroups keep their value rows, deleted ones lose them)
- `.pex_grid_set()` [L304–332] / `.pex_grid_set_named()` [L334–468] (`follow()`: observed survival follows renamed states and strategies and goes with deleted ones, the budget renamed and deleted strategies) / `.pex_grid_set_formula_names()` [L510–584] / `.pex_grid_set_matrix()` [L685–721]: Grid edits to the model (renames cascade by row id; the states columns a partitioned survival grid hides keep their values; clean parameter/calculation/table renames rewrite formulas, scenarios and subgroup values and return `changed` sections, names moved between rows do not; reserved cost category names refused)
- `.pex_grid_renames()` [L476–488]: the clean renames of a named section (shared); `.pex_grid_row_ids()` [L491–496]; `.pex_grid_reserved()` [L500–502]: reserved names by type; `.pex_grid_set_des_names()` [L635–683]: items, events and resources (renames reach item and reaction formulas, reaction targets and events, outcome items, and event names in `get_event()`/`has_event()`; a resource reaches formulas and release targets); strategy renames also rename reactions' strategy and the names compared with `strategy`, deletions remove a strategy's reactions
- `.pex_copy_strategy()` [L727–738]: Adds a strategy as a copy of another (description and all its matrix rows, curves included; D61)
- `.pex_grid_input()` [L741–744]: Parse the JSON sent by the grid

**`R/pex_app_f.R`** — Shiny app
- `run_pexeasy()` [L36–39] / `pexeasy_app()` [L43–52] *(exported)*: Launch or build the app (needs shiny >= 1.11.0, bslib, jsonlite)
- `.pex_app_model()` [L56–63]: the web version refuses patient-level simulations (D86); `.pex_new_model()` [L67–125]: Starter template; `.pex_lines()` [L130–134]: names in a text box, one per line; `.pex_skeleton_model()` [L140–179]: outline of a new model from the dialog's answers (stops with plain messages; Markov: transitions to themselves; PSM: no curves; D64); `.pex_stop_repeated()` [L182–188]; `.pex_skeleton_des()` [L195–239]: outline of a new simulation (first event at 0, the last one, death, at a formula to enter and ending it; utility and cost outcomes); `.pex_parse_matrix()` [L249–309]: a covariance or correlation matrix pasted as text (tabs, else semicolons, commas or spaces; names in the first row and column, a top-left label ignored; rows put in the column order; D65);
- `.pex_table_cells()` [L317–350]: the cells of a pasted line (CSV quoting only for a cell that starts with a quote; other quotes kept)
- `.pex_read_subgroups()` [L362–429]: a pasted table of subgroups as the arguments of `pex_set_subgroups()` (inputs by name first, then name/subgroup, weight/share, description columns; lines named in errors; D87)
- `.pex_glossary` [L483–629]; `.pex_des_glossary` [L633–658] (desktop only); `.pex_des_formula_help()` [L661–768]: what simulation formulas can use (resource functions included); `.pex_help_table()` [L857–868]: two columns, the example under the meaning
- `.pex_ci_note()` [L437–479]: Standard error from a confidence interval for a parameter, with a sentence giving the interval its distribution then has, or why there is none (D60)
- `.pex_formula_help()` / `.pex_grid_div()` / `.pex_intro()` / `.pex_plot_output()` / `.pex_table_div()` [L770–881]: UI helpers; `.pex_cores_input()` [L895–899]: the *Cores* box of a simulation's PSA and repeated runs (NULL in the web version); `.pex_weight_choices()` [L905–909]: the choices of the weight of each patient in a draw (equal weights, the patient data's variables and the weight set); `.pex_psa_scenario_choices()` [L914–918]: the PSA's *Scenario* choices ("Base case" first); `.pex_psa_samples_file()` [L923–930]: the samples file's name, with the scenario; `.pex_diagram_html()` [L885–891]: a diagram's box, between 80% and 125% of the SVG's `width` (D96)
- `.pex_parse_patients()` [L936–956]: Numbers of patients typed for repeated runs (spaces, semicolons or ", "; blank = default; "1,000" and "1.000" refused; whole numbers from 1 to the patient limit)
- `.pex_ui()` [L958–1913]: `page_navbar(fillable = FALSE)` with Build (Start has *Model type*; step 6 is *Transitions* or *Survival curves*, nav values `transitions`/`curves`, the curves step plots the curves (`cv_plot`); step 6a *Fit survival curves* is `.pex_fit_ui()`; the Strategies page has *Add a copy*; the Parameters page has a *Standard error from a confidence interval* panel), Results (incl. *Cohort trace*, *Survival* (`res_survival`, `res_survival_table`; accordion *Compare with observed survival*: `grid_observed`, `res_observed`) *Results by time horizon* and *Budget impact* (`grid_budget`, `budget_categories`, `res_budget`, `res_budget_plot`; accordion by strategy and by cost category) cards), Sensitivity (`sensitivity_tab`: DSA (`dsa`) with a *Threshold* card, Two-way (`twoway`), Scenarios, PSA); desktop only: type *Patient-level simulation*, example `warden_ssd`, steps *3. Events*, *6. Items*, *7. Reactions and outcomes* (nav values `events`, `items`, `reactions`; the cohort steps `states`, `values`), a *Simulation* settings card, `run_sim` in the sidebar, a *Simulated patients* card (`res_des_note`, `res_des_mc`, `res_des_events`, `res_des_outcomes`, `dl_patients`); cohort-only and simulation-only parts are conditional panels on `input.set_type`; Save and export (JSON, R script, CSV, report, methods: `dl_methods_html`, `dl_methods_md`; a full-width *Changes* card: `chg_file`, `chg_opened`, `chg_note`, `chg_table`; web only: *Share as a link*, `share_create`, `share_note`, an id-less `.pex-share-url` box); the PSA tab has an EVPPI card, Help, the Guided/Expert switch, Undo/Redo buttons and a *Save* button (`dl_json_nav`; it and *Save model* have class `pex-save`); guided notes on every step and analysis page and four expert-only elements (`.pex_expert()`); footer `.pex_welcome()`; loads `pex-app.js`; web only (option `pexeasy.web`): loads `pex-web.js` and a *Guide* link (`data-pex-site`)
- `.pex_max_undo` [L1918]: 100 undo steps; `.pex_long_run_seconds` [L1921]: 120; `.pex_calibration_methods` [L1925]: the Calibration card's methods; `.pex_duration()` [L1931–1934]: minutes or hours in words
- `.pex_grid_payload()` [L1937–1953]: Grid message with exact number text
- `.pex_server()` [L1955–4018]: Model state (`model()` with default analysis settings and `analysis()` apart, joined by `full_model()` for saving, sharing, comparing and exports; `set_full_model()` after grid renames; `saved_model()` and `unsaved()`, sent as custom message `pex-unsaved`; D83), version counters (`version` for every change, `results_version` for changes that can change results; analyses store and compare the latter, so editing observed survival keeps them; `count_change()`), undo/redo stacks (`set_model()` pushes, `load_model()` clears, `step_to()`), the fit page (`fit_page <- .pex_fit_server(...)`), the model type (`type_pages` and `show_type()`: the steps of each type, the step in the place of a hidden one opened, no two-way for simulations; the `set_type` observer, D62), simulations (D86: `sim_res()` keeps a run with `.pex_des_run_inputs()`, `base_run()` makes results from a current one (`ran`, `stale`), `simulate()` runs when needed, `run_sim`; `start_analysis(runs, run, size, cores)` runs the base case first and asks before analyses estimated over `.pex_long_run_seconds` (`size`: patients per run over the base case's; the time divided by `cores`; `pending_analysis()`, `confirm_analysis`); `chosen_cores()` checks `psa_cores`/`rep_cores`; `dl_patients`; repeated runs (`rep_res()`, `run_rep`, `replicate_run()`, `res_rep_table`, `res_rep_plot`; reset by `load_model()`, in the downloads when fresh); what each event changes (`rx_strategy`, `event_diagram`, `event_table` on step 7); the dialog's `nm_patients` and `.pex_skeleton_des()`), the *Start a new model* dialog (`nm_*` inputs, `nm_error`; `replace_model()` closes it when it opens the model at once; D64), replace-model modal (only with unsaved changes), grid and settings observers, DSA/threshold/scenario/PSA results (blank threshold range ends take the DSA values), the value-of-information population (`voi()`: blank people = per person, blank rate = the model's cost rate; D56), the PSA convergence card (`psa_conv()`, D57), results by time horizon (`res_horizon()`, D58), results by health state (`res_by_state`, D59), calibration (D101: `targets_cmp()`, `cal_res()` with the sections at the run, `cal_current()`, `output$cal_can_use`, `run_cal`, `cal_use` one undo step; reset by `load_model()`, in the downloads while current), the budget impact (`budget_run()`; `update_category_input()` sets the category boxes, kept while the categories stay the same and shown only for two or more (`output$budget_several_categories`), `analysis()$budget_categories` NULL = all through `.pex_budget_choice()`; D72), the analysis settings (`choose()` shows the saved choice in the selects, `update_analysis_inputs()` the numbers on opening, `shown_choice` keeps reported-back values from being stored; each change is stored by `store_analysis()` without an undo step; D83), the standard error calculator (`ci()`, D60), the *Paste a matrix* dialog (`mx_*` inputs, `mx_error`; one undoable `pex_set_covariance()`, D65), copying a strategy (D61), the *Changes* card (`changes()` from `chg_file_model()` or else `opened_model()`, both set by `load_model()`; `read_model_file()` is shared with *Open*; D80), the checklist (`checklist()`: *Next steps* in `output$status` without step 8's tasks, also for a model with errors; `output$checklist` at step 8; D79), the guided view's note in `output$status` on the expert-only options a model uses (`.pex_expert_options_used()`, D85), outputs, downloads (`fresh()`: only analyses whose version is current go in the report and the methods; `failed_download()`: a file that says why, with a notification; `methods_download()`) Links (web, D73): `share_payload()` set by `share_create`, cleared on any model change, sent to the page as custom message `pex-share-link`; `input$shared_model` (from `pex-web.js`) opens a model once through `replace_model()`.

**`inst/pexeasy/`**: `app.R` (deploy entry), `www/pex-grid.js` (grid input binding `pexeasy.grid`; a pasted block can start in any cell, lists and check boxes included), `www/pex-app.js` (both versions: the view, a class on `<html>` from the cookie `pexeasy_view` (saved again at each visit), the switch and the first-visit dialog, Shiny's `shown`/`hidden` sent to `.pex-expert` after a switch for shiny < 1.14, D85; marks `.pex-save` buttons and asks before closing while `pex-unsaved` is true; D83), `www/pex-web.js` (web version only: downloads through the service worker; resolves `data-pex-site` links against the top page), `www/pex.css` (the guided view hides `.pex-expert` and the expert view `.pex-guided`)
**`tools/pex_crossvalidate.R`**: Cross-validation (dev only): published HIV/THR/DARTH, WARDEN `run_sim()` cohort + microsimulation, heemod (incl. open cohorts for the budget impact), hesim, dampack, BCEA; skips missing packages; writes `vignettes/articles/pexeasy-validation.csv` (read by `pexeasy_validation.Rmd`); stops on any disagreement
**`tools/build_pexeasy_web.R`**: Static Shinylive web app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse` (default `docs/app`; run by the pkgdown workflow)
