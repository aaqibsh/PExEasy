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
### PEx Easy (Markov cohort and partitioned survival models, browser app)

**`R/pex_expr_f.R`** — Formula sandbox and conversion helpers
- Constants [L9–30]: allowed operators, math, HE and survival functions (`.pex_survival_funs`: the `tp_` functions; `.pex_curve_funs`: the `surv_` functions), time variables (`cycle`, `time`, `cycle_length`, and the time in the current state `cycle_in_state`, `time_in_state` in `.pex_state_vars`), 5,000-character formula limit
- `.pex_check_num()` [L41–56]: Shared argument checks for the conversion helpers
- `rate_to_prob()` [L103–107] / `prob_to_rate()` [L111–115] / `rescale_prob()` [L119–124] *(exported, `?pex_conversions`)*: Rate/probability conversion and rescaling to another time span
- `prob_to_odds()` [L128–132] / `odds_to_prob()` [L136–141] / `apply_hr()` [L145–149] / `apply_rr()` [L153–157] / `apply_or()` [L161–168] *(exported)*: Apply relative effects to probabilities
- `.pex_check_tp()` [L293–297] / `.pex_check_positive()` [L299–301] / `.pex_check_finite()` [L303–305]: Argument checks shared by the survival helpers
- `tp_exponential()` [L309–314] / `tp_weibull()` [L318–324] / `tp_weibull_ph()` [L328–334] / `tp_gompertz()` [L338–349] / `tp_loglogistic()` [L353–359] / `tp_lognormal()` [L363–371] / `tp_gamma()` [L375–384] / `tp_gengamma()` [L388–410] *(exported, `?pex_survival`)*: Per-cycle probability 1 - S(t + h) / S(t) from a flexsurv-parametrized survival curve
- `.pex_check_time()` [L412–414]: Time argument of the `surv_` functions; `surv_exponential()` [L418–422] / `surv_weibull()` [L426–431] / `surv_weibull_ph()` [L435–440] / `surv_gompertz()` [L444–454] / `surv_loglogistic()` [L458–463] / `surv_lognormal()` [L467–472] / `surv_gamma()` [L476–481] / `surv_gengamma()` [L485–503] *(exported, `?pex_survival`)*: S(t) of the same curves, for the curves of partitioned survival models (D62)
- `.pex_ifelse()` [L511–523]: Recycling `ifelse` used inside formulas
- `.pex_table()` [L525–540] / `.pex_lookup()` [L542–556]: Lookup tables in formulas (exact or interpolated by `time`/`cycle`)
- `.pex_sandbox()` [L558–593]: Evaluation environment (parent `emptyenv()`), min/max mapped to pmin/pmax
- `.pex_parse()` [L595–618] / `.pex_check_ast()` [L650–693]: Parse a formula and reject anything outside the AST whitelist
- `.pex_rename_symbols()` [L625–648]: Rename whole names in formulas via parse data (argument names, quoted text, longer names and layout untouched; swaps work)
- `.pex_eval()` [L701–728]: Evaluate a compiled formula vectorized over runs

**`R/pex_model_f.R`** — Model object, normalization and validation
- Constants [L3–47]: spec version, choices, cycle units per year, limits, reserved names, column specs (`.pex_cols`), settings a scenario can change (`.pex_scenario_settings`), `.pex_base_label` ("Base case")
- `pex_settings()` [L84–121] *(exported)*: Build settings (cycle, horizon, discounting, correction, WTP, comparator)
- `.pex_match_arg()` [L124–132] / `.pex_as_count()` [L134–141]: Argument helpers
- `pex_model()` [L296–313] *(exported)*: Build a `pex_model` from states, strategies, parameters, correlations, transitions, values, scenarios; `type` `"markov"` or `"psm"` (partitioned survival, with `curves`; D62)
- `pex_set_covariance()` [L359–445] *(exported)*: Standard errors and correlations of a group of parameters from a covariance matrix (`stats::cov2cor()`), or correlations from a correlation matrix; pairs among them replaced, zeros dropped, plain errors (D65)
- `.pex_text()` / `.pex_number()` / `.pex_flag()` / `.pex_df()` / `.pex_named_df()` [L449–494]: Coerce columns to their types
- `.pex_norm_states()` / `.pex_norm_parameters()` / `.pex_norm_tables()` [L496–523] / `.pex_norm_scenarios()` [L527–537] / `.pex_norm_correlations()` [L539–545]: Normalize sections (scenario values kept as exact text; blank correlation rows dropped)
- `.pex_expand()` [L548–570]: Expand matrix sections to every strategy x state combination
- `.pex_as_model()` [L572–624]: Normalize a list into a valid-shaped `pex_model` (used by the app and JSON)
- `.pex_checks_df()` / `.pex_new_log()` / `.pex_log_df()` / `.pex_q()` [L628–651]: Check log helpers
- `.pex_check_names()` / `.pex_check_identifiers()` / `.pex_check_settings()` / `.pex_check_states()` / `.pex_check_strategies()` / `.pex_check_categories()` / `.pex_check_parameters()` [L653–868]: Section checks (errors and warnings; a normal distribution with more than 0.1% below 0 for a value above 0 warns, D67)
- `.pex_check_correlations()` [L873–928]: Correlation rows (two different uncertain parameters, -1 < r < 1, each pair once), then each linked group positive definite (Cholesky); `.pex_correlation_matrix()` [L933–944] builds the matrix in parameter order
- `.pex_compile()` [L952–1006]: Parse every formula once; `.pex_calc_order()` [L1103–1122] orders calculations (cycle detection)
- `.pex_calc_depends()` [L1010–1017]: Calculations that depend on given variables, directly or through other calculations; `.pex_state_time_use()` [L1022–1037]: states whose transitions or values, and entry values that, use the time in a state; `.pex_tracked_states()` [L1044–1050]: cycles tracked per state (1 if untracked, else `max_cycle_in_state` capped at the horizon); `.pex_check_psm()` [L1054–1084]: partitioned survival structure (exactly one dead state, alive states, one-off values only on the dead state, no time in state; D62); `.pex_check_state_time()` [L1086–1100]: entry values cannot use the time in a state, a limit on an untracked state warns (D54)
- `.pex_check_tables()` / `.pex_check_links()` [L1124–1169]: Cross-section checks (the names in transitions or curves); `.pex_check_transition_links()` [L1173–1206]: transitions; `.pex_check_curve_links()` [L1210–1237]: one curve per alive state and strategy, none on the dead state; `.pex_check_structure()` [L1239–1270]; `.pex_check_unused()` [L1275–1304]: parameters, calculations and tables that no formula of the model's type uses, directly or through calculations (scenario formulas count for their calculation), one warning per section, only without errors (D67)
- `.pex_scenario_changes()` [L1310–1396]: One row per scenario change with its kind, value, horizon in cycles, problem and rounding note; `.pex_check_scenarios()` [L1400–1405] logs problems as warnings
- `.pex_run_diagnostics()` [L1407–1512] / `.pex_check_and_run()` [L1516–1535]: Run-time checks (row sums, cohort still alive, curves lowered to a later curve; D67: a dead state with a utility or cost per cycle, a state not dead with utility 0 that people are in after the start, a state no one is ever in, strategies with the same totals, each named once for its strategies)
- `pex_validate()` [L1561–1564] *(exported)*: All checks as a `pex_checks` data frame
- `.pex_assert_model()` / `.pex_stop_on_errors()` / `.pex_stop_on_problems()` [L1566–1583]: Guards used by `pex_run()` etc.
- `print.pex_model()` [L1588–1620] / `print.pex_checks()` [L1623–1637]

**`R/pex_engine_f.R`** — Cohort engine
- Constants [L16–19]: block size, cells per engine chunk (`.pex_max_cells`, for tunnels), probability tolerances (cell 1e-9, row sum 1e-6)
- `.pex_base_values()` [L21–23] / `.pex_label_fun()` [L25–29]: Parameter vector and run labels
- `.pex_prepare()` [L31–126]: Precompute indices and compiled formulas for the engine; flags formulas that depend on the cycle (`td`) or on the time in a state (`sd`), the transition columns that change with it, and the tracked cycles `L` per state; for a partitioned survival model, the curve of each alive state
- `.pex_row_error()` [L128–143] / `.pex_finalize_row()` [L146–173]: Complement and check one transition row
- `.pex_engine()` [L175–681]: Trace, costs, QALYs, LYs vectorized over runs, looping over cycles; a state that tracks the time spent in it keeps a runs x cycles-in-state tunnel next to the trace (sums by matrix product), runs chunked to `.pex_max_cells`; without tunnels the arithmetic is the original one; with `keep_cycles` (one run) it also keeps the life years, QALYs and costs of each state (`value_by_state()`, entry values for the state entered). Partitioned survival: `curves_at()` evaluates the curves at cycle boundaries (calculations again at those times) and `psm_shares()` checks them (0 to 1, not going up), lowers a curve above a later one and returns the shares; inflow only into the dead state
- `.pex_make_results()` [L683–714]: Assemble a `pex_results` object (incl. `by_state`)
- `pex_run()` [L746–751] *(exported)*: Deterministic base-case run
- `print.pex_results()` [L754–766] / `.pex_fmt()` [L768–770]

**`R/pex_analysis_f.R`** — Incremental analysis, PSA, DSA, thresholds, scenarios
- `.pex_comparator()` [L5–9] (never throws) / `.pex_assert_strategy()` [L11–16]
- `pex_icer()` [L47–113] *(exported)*: Frontier with strong and extended dominance
- `pex_compare()` [L136–161] *(exported)*: Pairwise comparison with quadrants and INMB (no rows for one strategy)
- `pex_horizon()` [L198–239] *(exported)*: Results for every time horizon from the running totals of `results$cycles` (exact: a horizon of k cycles is the first k cycles), incremental results and the optimal strategy per horizon
- `.pex_horizon_sentence()` [L243–267]: The strategy with the highest NMB over each range of horizons, in years
- `pex_by_state()` [L303–334] *(exported)*: One outcome (QALYs, life years, costs; discounted or not) by health state for each strategy, increments against the comparator and a Total row (column names made unique)
- `.pex_survival_curves()` [L341–365]: Curves of the base case from the trace (PSM: running sums of the alive states' shares, one matrix product; otherwise the share alive), one data frame per strategy with `time`; `.pex_median_time()` [L369–374]: first time at or below 50%, straight lines between boundaries
- `pex_survival_summary()` [L411–431] *(exported)*: Median, mean over the horizon (model's correction, undiscounted; OS mean = `ly_undisc`) and share at the end of each curve, by curve then strategy (D63)
- `.pex_money()` / `.pex_interpret()` [L433–478]: Plain-language result sentences
- `summary.pex_results()` [L487–500] / `print.pex_summary()` [L503–529]
- `.pex_qtriangle()` / `.pex_quantile()` [L533–549]: Inverse CDFs for sampling
- `pex_se_from_ci()` [L582–606] *(exported)*: Standard error of a normal, lognormal (log scale), beta or gamma parameter from a confidence interval (D60)
- `.pex_check_n()` [L608–619]: Whole-number argument check
- `pex_sample_parameters()` [L653–681] / `pex_run_psa()` [L706–732] *(exported)*: Seeded PSA in chunks
- `summary.pex_psa()` [L742–782] / `print.pex_psa_summary()` [L785–809]
- `pex_ceac()` [L827–840] / `pex_evpi()` [L862–875] *(exported)*
- `pex_expected_loss()` [L904–923] *(exported)*: expected loss of each strategy per WTP (mean of each sample's best NMB minus its NMB, the EVPI's arithmetic, so the optimal strategy's loss is the EVPI; D66)
- `.pex_assert_psa()` [L988–992]
- `pex_population()` [L954–970] *(exported)*: People a decision affects, discounted yearly from year 1 undiscounted (Rothery et al. 2020, D56); `.pex_check_population()` [L972–977] / `.pex_voi_population()` [L981–986]: multiply per-person EVPI/EVPPI (and an EVPPI's `evpi` attribute) by `population` and set the attribute (also used by the app)
- `pex_evppi()` [L1039–1076] *(exported)*: EVPPI of each parameter by regression on the PSA samples (Strong et al. 2014, D50), per person or times `population`
- `pex_convergence()` [L1115–1148] *(exported)*: Running mean INMB of each strategy against the comparator after 1..n PSA samples with its 95% Monte Carlo interval, from cumulative sums of the centred INMB (D57)
- `.pex_smooth_fit()` [L1158–1229]: mgcv's "cr" cubic regression spline in base R (10 knots, one basis for all strategies, penalty by GCV with factor 1.4 on a 0.001-decade grid) or the straight line, whichever has the lower GCV; ranks when knot spacings differ over 1e6 times; group means below four distinct values
- `pex_run_dsa()` [L1251–1283] / `pex_tornado()` [L1307–1356] / `pex_dsa_fill_ranges()` [L1375–1390] *(exported)*
- `pex_threshold()` [L1431–1508] *(exported)*: Values of one parameter where the INMB is 0 (grid of n runs in one engine call, then `uniroot()` to 1e-14 of the range), with regions; none when the strategies do not differ; `.pex_threshold_sentence()` [L1511–1539] (also used by the app) / `print.pex_threshold()` [L1542–1547]
- `pex_twoway()` [L1584–1660] *(exported)*: Optimal strategy over an n x n grid of two parameters (one engine call in chunks of 5,000 runs, plus the base case; D52); `.pex_twoway_sentence()` [L1663–1685] (also used by the app and report) / `print.pex_twoway()` [L1688–1692]
- `.pex_apply_changes()` [L1700–1721]: Apply one scenario's changes (a calculation's own name in its scenario formula is its base formula)
- `.pex_warning_key()` [L1726–1732]: Warning text with numbers masked, to drop scenario warnings the base case already has
- `pex_apply_scenario()` [L1754–1766] / `pex_run_scenarios()` [L1794–1847] / `pex_compare_scenarios()` [L1870–1904] *(exported)*; `print.pex_scenarios()` [L1907–1931]

**`R/pex_io_f.R`** — JSON, R script export, examples
- `.pex_need()` [L7–12]: Check a suggested package is installed
- `.pex_warden_version()` [L17–19]: WARDEN version for script headers (option `pexeasy.warden_version` in the web build)
- `.pex_num_text()` [L23–32]: Shortest text that reads back as the exact double
- `pex_to_json()` [L57–82] / `pex_from_json()` [L100–121] / `pex_write_json()` [L125–129] / `pex_read_json()` [L133–135] *(exported)*: JSON via `jsonlite::parse_json` (never `fromJSON`)
- `.pex_r_str()` / `.pex_r_value()` / `.pex_r_vector()` / `.pex_r_df()` [L141–189]: R code writers
- `pex_to_r_script()` [L205–255] *(exported)*: Standalone R script that rebuilds the model
- `pex_example()` [L333–343] *(exported)*: `"hiv"`, `"thr"`, `"sick_sicker"`, `"sick_sicker_time"` (progression by time spent Sick, D54), `"cancer_psm"` (partitioned survival, made-up inputs, D62), each with illustrative scenarios; builders [L336–699]

**`R/pex_plot_f.R`** — Base graphics plots and SVG diagram
- Palette and inks [L8–11]; `.pex_series_col()` / `.pex_series_lty()` [L15–16]
- `.pex_tick_labels()` / `.pex_par()` / `.pex_widen()` / `.pex_frame()` [L18–73]: Shared plot styling (`.pex_frame(ylog = TRUE)`: log vertical axis, `axTicks()` ticks each labelled on its own scale); `.pex_num_label(x, digits = 3)` [L66–68]: numbers in full (also used by threshold sentences and the app's DSA table)
- `.pex_legend_grid()` [L82–87] / `.pex_legend()` [L92–97]: Legends that wrap to the device width
- `pex_plot_trace()` [L192–231] / `pex_plot_survival()` [L235–272] / `pex_plot_tornado()` [L276–324] / `pex_plot_ce_plane()` [L328–366] / `pex_plot_frontier()` [L370–431] / `pex_plot_ceac()` [L435–461] / `pex_plot_expected_loss()` [L465–498] / `pex_plot_evpi()` [L502–516] / `pex_plot_evppi()` [L520–555] / `pex_plot_convergence()` [L559–606] / `pex_plot_horizon()` [L610–658] / `pex_plot_scenarios()` [L662–723] / `pex_plot_threshold()` [L727–770] / `pex_plot_twoway()` [L774–863] *(exported, `?pex_plots`; the two-way map interpolates each strategy's NMB bilinearly on 201 x 201 points for drawing, white contour lines where the optimal strategy changes, names placed where they fit by window sums)*
- `.pex_xml()` / `.pex_svg_text()` [L867–881] / `pex_diagram_svg()` [L904–1056] *(exported)*: State diagram as SVG text

**`R/pex_report_f.R`** — Model report (one self-contained HTML page, D48)
- `pex_report()` [L38–120] *(exported)*: Report of the model, checks, results and the DSA/threshold(s)/two-way/scenario/PSA results it is given (refuses results of another model version); content security policy forbids scripts and loading
- `.pex_report_css` [L122–142]: Page and print styles
- `.pex_html_table()` [L146–166] / `.pex_html_plot()` [L169–178] / `.pex_report_num()` [L181–186]: Escaped tables, plots as base64 PNG, numbers to 7 digits in full
- `.pex_report_summary()` [L188–220] / `.pex_report_model()` [L223–343] / `.pex_report_results()` [L345–364] / `.pex_report_by_state()` [L366–379] / `.pex_report_survival()` [L396–404] / `.pex_report_horizon()` [L406–415] / `.pex_report_dsa()` [L417–444] / `.pex_report_threshold()` [L446–461] / `.pex_report_twoway()` [L463–476] / `.pex_report_scenarios()` [L478–513] / `.pex_report_psa()` [L515–597] / `.pex_report_convergence()` [L599–619]: Report sections (`.pex_survival_table()` and `.pex_survival_note` are shared with the app; the PSA section ranks parameters by EVPPI, per person or for a population, and ends with the convergence plot and Monte Carlo standard errors)

**`R/pex_app_grid_f.R`** — Grid data for the app
- `.pex_named_sections` / `.pex_formula_name_sections` / `.pex_id_sections` / `.pex_matrix_sections` [L11–14]
- `.pex_col()` / `.pex_grid_columns()` / `.pex_grid_values()` [L16–77]: Column specs (the states grid of a partitioned survival model has no share at start or time tracking; the scenario *Change* column offers parameters, calculations and settings; the correlation columns offer parameters with a distribution); `.pex_grid_states()` [L83–88]: rows of a matrix grid (curves: alive states, plus a dead state that has a curve)
- `.pex_grid_get()` [L90–100] / `.pex_grid_get_matrix()` [L102–132]: Model section to grid rows (`.id` column for `.pex_id_sections`)
- `.pex_grid_rows()` / `.pex_grid_fail()` [L135–141]
- `.pex_optional_numbers` [L147] / `.pex_grid_bad_number()` [L149–162]: Refuse text in optional number cells (SE, min, max, DSA low/high)
- `.pex_grid_set()` [L164–182] / `.pex_grid_set_named()` [L184–279] / `.pex_grid_set_formula_names()` [L290–354] / `.pex_grid_set_matrix()` [L356–391]: Grid edits to the model (renames cascade by row id; the states columns a partitioned survival grid hides keep their values; clean parameter/calculation/table renames rewrite formulas and scenarios and return `changed` sections, names moved between rows do not; reserved cost category names refused)
- `.pex_copy_strategy()` [L397–408]: Adds a strategy as a copy of another (description and all its matrix rows, curves included; D61)
- `.pex_grid_input()` [L411–414]: Parse the JSON sent by the grid

**`R/pex_app_f.R`** — Shiny app
- `run_pexeasy()` [L27–30] / `pexeasy_app()` [L34–43] *(exported)*: Launch or build the app (needs shiny >= 1.11.0, bslib, jsonlite)
- `.pex_new_model()` [L47–105]: Starter template; `.pex_lines()` [L110–114]: names in a text box, one per line; `.pex_skeleton_model()` [L120–165]: outline of a new model from the dialog's answers (stops with plain messages; Markov: transitions to themselves; PSM: no curves; D64); `.pex_parse_matrix()` [L175–235]: a covariance or correlation matrix pasted as text (tabs, else semicolons, commas or spaces; names in the first row and column, a top-left label ignored; rows put in the column order; D65); `.pex_glossary` [L289–405]
- `.pex_ci_note()` [L243–285]: Standard error from a confidence interval for a parameter, with a sentence giving the interval its distribution then has, or why there is none (D60)
- `.pex_formula_help()` / `.pex_grid_div()` / `.pex_intro()` / `.pex_plot_output()` / `.pex_table_div()` [L407–491]: UI helpers
- `.pex_ui()` [L493–969]: `page_navbar(fillable = FALSE)` with Build (Start has *Model type*; step 6 is *Transitions* or *Survival curves*, nav values `transitions`/`curves`, the curves step plots the curves (`cv_plot`); the Strategies page has *Add a copy*; the Parameters page has a *Standard error from a confidence interval* panel), Results (incl. *Cohort trace*, *Survival* (`res_survival`, `res_survival_table`) and *Results by time horizon* cards), Sensitivity (DSA with a *Threshold* card, Scenarios, PSA), Save and export (JSON, R script, CSV, report); the PSA tab has an EVPPI card, Help, Undo/Redo buttons; web only (option `pexeasy.web`): loads `pex-web.js` and a *Guide* link (`data-pex-site`)
- `.pex_max_undo` [L974]: 100 undo steps
- `.pex_grid_payload()` [L977–993]: Grid message with exact number text
- `.pex_server()` [L995–2009]: Model state, version counter, undo/redo stacks (`set_model()` pushes, `load_model()` clears, `step_to()`), the model type (`show_type()` shows the build step of the type; the `set_type` observer, D62), the *Start a new model* dialog (`nm_*` inputs, `nm_error`; `replace_model()` closes it when it opens the model at once; D64), replace-model modal, grid and settings observers, DSA/threshold/scenario/PSA results (blank threshold range ends take the DSA values), the value-of-information population (`voi()`: blank people = per person, blank rate = the model's cost rate; D56), the PSA convergence card (`psa_conv()`, D57), results by time horizon (`res_horizon()`, D58), results by health state (`res_by_state`, D59), the standard error calculator (`ci()`, D60), the *Paste a matrix* dialog (`mx_*` inputs, `mx_error`; one undoable `pex_set_covariance()`, D65), copying a strategy (D61), outputs, downloads (the report holds analyses whose version is current)

**`inst/pexeasy/`**: `app.R` (deploy entry), `www/pex-grid.js` (grid input binding `pexeasy.grid`), `www/pex-web.js` (web version only: downloads through the service worker; resolves `data-pex-site` links against the top page), `www/pex.css`
**`tools/pex_crossvalidate.R`**: Cross-validation (dev only): published HIV/THR/DARTH, WARDEN `run_sim()` cohort + microsimulation, heemod, hesim, dampack, BCEA; skips missing packages; writes `vignettes/articles/pexeasy-validation.csv` (read by `pexeasy_validation.Rmd`); stops on any disagreement
**`tools/build_pexeasy_web.R`**: Static Shinylive web app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse` (default `docs/app`; run by the pkgdown workflow)
