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
### PEx Easy (Markov cohort models, browser app)

**`R/pex_expr_f.R`** — Formula sandbox and conversion helpers
- Constants [L9–22]: allowed operators, math and HE functions, time variables (`cycle`, `time`, `cycle_length`), 5,000-character formula limit
- `.pex_check_num()` [L28–43]: Shared argument checks for the conversion helpers
- `rate_to_prob()` [L90–94] / `prob_to_rate()` [L98–102] / `rescale_prob()` [L106–111] *(exported, `?pex_conversions`)*: Rate/probability conversion and rescaling to another time span
- `prob_to_odds()` [L115–119] / `odds_to_prob()` [L123–128] / `apply_hr()` [L132–136] / `apply_rr()` [L140–144] / `apply_or()` [L148–155] *(exported)*: Apply relative effects to probabilities
- `.pex_ifelse()` [L163–175]: Recycling `ifelse` used inside formulas
- `.pex_table()` [L177–192] / `.pex_lookup()` [L194–208]: Lookup tables in formulas (exact or interpolated by `time`/`cycle`)
- `.pex_sandbox()` [L210–229]: Evaluation environment (parent `emptyenv()`), min/max mapped to pmin/pmax
- `.pex_parse()` [L231–254] / `.pex_check_ast()` [L286–329]: Parse a formula and reject anything outside the AST whitelist
- `.pex_rename_symbols()` [L261–284]: Rename whole names in formulas via parse data (argument names, quoted text, longer names and layout untouched; swaps work)
- `.pex_eval()` [L335–362]: Evaluate a compiled formula vectorized over runs

**`R/pex_model_f.R`** — Model object, normalization and validation
- Constants [L3–47]: spec version, choices, cycle units per year, limits, reserved names, column specs (`.pex_cols`), settings a scenario can change (`.pex_scenario_settings`), `.pex_base_label` ("Base case")
- `pex_settings()` [L81–118] *(exported)*: Build settings (cycle, horizon, discounting, correction, WTP, comparator)
- `.pex_match_arg()` [L121–129] / `.pex_as_count()` [L131–138]: Argument helpers
- `pex_model()` [L233–249] *(exported)*: Build a `pex_model` from states, strategies, parameters, correlations, transitions, values, scenarios
- `.pex_text()` / `.pex_number()` / `.pex_flag()` / `.pex_df()` / `.pex_named_df()` [L253–298]: Coerce columns to their types
- `.pex_norm_states()` / `.pex_norm_parameters()` / `.pex_norm_tables()` [L300–327] / `.pex_norm_scenarios()` [L331–341] / `.pex_norm_correlations()` [L343–349]: Normalize sections (scenario values kept as exact text; blank correlation rows dropped)
- `.pex_expand()` [L352–374]: Expand matrix sections to every strategy x state combination
- `.pex_as_model()` [L376–426]: Normalize a list into a valid-shaped `pex_model` (used by the app and JSON)
- `.pex_checks_df()` / `.pex_new_log()` / `.pex_log_df()` / `.pex_q()` [L430–453]: Check log helpers
- `.pex_check_names()` / `.pex_check_identifiers()` / `.pex_check_settings()` / `.pex_check_states()` / `.pex_check_strategies()` / `.pex_check_categories()` / `.pex_check_parameters()` [L455–652]: Section checks (errors and warnings)
- `.pex_check_correlations()` [L657–712]: Correlation rows (two different uncertain parameters, -1 < r < 1, each pair once), then each linked group positive definite (Cholesky); `.pex_correlation_matrix()` [L717–728] builds the matrix in parameter order
- `.pex_compile()` [L734–781]: Parse every formula once; `.pex_calc_order()` [L784–803] orders calculations (cycle detection)
- `.pex_check_tables()` / `.pex_check_links()` / `.pex_check_structure()` [L805–902]: Cross-section checks
- `.pex_scenario_changes()` [L908–994]: One row per scenario change with its kind, value, horizon in cycles, problem and rounding note; `.pex_check_scenarios()` [L998–1003] logs problems as warnings
- `.pex_run_diagnostics()` [L1005–1030] / `.pex_check_and_run()` [L1034–1053]: Run-time checks (row sums, cohort still alive)
- `pex_validate()` [L1070–1073] *(exported)*: All checks as a `pex_checks` data frame
- `.pex_assert_model()` / `.pex_stop_on_errors()` / `.pex_stop_on_problems()` [L1075–1092]: Guards used by `pex_run()` etc.
- `print.pex_model()` [L1097–1121] / `print.pex_checks()` [L1124–1138]

**`R/pex_engine_f.R`** — Cohort engine
- Constants [L9–11]: block size, probability tolerances (cell 1e-9, row sum 1e-6)
- `.pex_base_values()` [L13–15] / `.pex_label_fun()` [L17–21]: Parameter vector and run labels
- `.pex_prepare()` [L23–92]: Precompute indices and compiled formulas for the engine
- `.pex_row_error()` [L94–109] / `.pex_finalize_row()` [L112–139]: Complement and check one transition row
- `.pex_engine()` [L141–346]: Trace, costs, QALYs, LYs vectorized over runs, looping over cycles
- `.pex_make_results()` [L348–373]: Assemble a `pex_results` object
- `pex_run()` [L403–408] *(exported)*: Deterministic base-case run
- `print.pex_results()` [L411–423] / `.pex_fmt()` [L425–427]

**`R/pex_analysis_f.R`** — Incremental analysis, PSA, DSA, thresholds, scenarios
- `.pex_comparator()` [L5–9] (never throws) / `.pex_assert_strategy()` [L11–16]
- `pex_icer()` [L47–113] *(exported)*: Frontier with strong and extended dominance
- `pex_compare()` [L136–160] *(exported)*: Pairwise comparison with quadrants and INMB
- `.pex_money()` / `.pex_interpret()` [L162–207]: Plain-language result sentences
- `summary.pex_results()` [L216–229] / `print.pex_summary()` [L232–258]
- `.pex_qtriangle()` / `.pex_quantile()` [L262–278]: Inverse CDFs for sampling
- `.pex_check_n()` [L280–291]: Whole-number argument check
- `pex_sample_parameters()` [L325–353] / `pex_run_psa()` [L378–404] *(exported)*: Seeded PSA in chunks
- `summary.pex_psa()` [L414–454] / `print.pex_psa_summary()` [L457–481]
- `pex_ceac()` [L499–512] / `pex_evpi()` [L528–540] *(exported)*; `.pex_assert_psa()` [L542–546]
- `pex_evppi()` [L591–627] *(exported)*: Per-person EVPPI of each parameter by regression on the PSA samples (Strong et al. 2014, D50)
- `.pex_smooth_fit()` [L637–708]: mgcv's "cr" cubic regression spline in base R (10 knots, one basis for all strategies, penalty by GCV with factor 1.4 on a 0.001-decade grid) or the straight line, whichever has the lower GCV; ranks when knot spacings differ over 1e6 times; group means below four distinct values
- `pex_run_dsa()` [L730–762] / `pex_tornado()` [L786–835] / `pex_dsa_fill_ranges()` [L854–869] *(exported)*
- `pex_threshold()` [L910–987] *(exported)*: Values of one parameter where the INMB is 0 (grid of n runs in one engine call, then `uniroot()` to 1e-14 of the range), with regions; none when the strategies do not differ; `.pex_threshold_sentence()` [L990–1018] (also used by the app) / `print.pex_threshold()` [L1021–1026]
- `pex_twoway()` [L1063–1139] *(exported)*: Optimal strategy over an n x n grid of two parameters (one engine call in chunks of 5,000 runs, plus the base case; D52); `.pex_twoway_sentence()` [L1142–1164] (also used by the app and report) / `print.pex_twoway()` [L1167–1171]
- `.pex_apply_changes()` [L1179–1200]: Apply one scenario's changes (a calculation's own name in its scenario formula is its base formula)
- `.pex_warning_key()` [L1205–1211]: Warning text with numbers masked, to drop scenario warnings the base case already has
- `pex_apply_scenario()` [L1233–1245] / `pex_run_scenarios()` [L1273–1326] / `pex_compare_scenarios()` [L1349–1383] *(exported)*; `print.pex_scenarios()` [L1386–1410]

**`R/pex_io_f.R`** — JSON, R script export, examples
- `.pex_need()` [L7–12]: Check a suggested package is installed
- `.pex_warden_version()` [L17–19]: WARDEN version for script headers (option `pexeasy.warden_version` in the web build)
- `.pex_num_text()` [L23–32]: Shortest text that reads back as the exact double
- `pex_to_json()` [L57–82] / `pex_from_json()` [L100–121] / `pex_write_json()` [L125–129] / `pex_read_json()` [L133–135] *(exported)*: JSON via `jsonlite::parse_json` (never `fromJSON`)
- `.pex_r_str()` / `.pex_r_value()` / `.pex_r_vector()` / `.pex_r_df()` [L141–189]: R code writers
- `pex_to_r_script()` [L205–254] *(exported)*: Standalone R script that rebuilds the model
- `pex_example()` [L312–319] *(exported)*: `"hiv"`, `"thr"`, `"sick_sicker"`, each with illustrative scenarios; builders [L314–597]

**`R/pex_plot_f.R`** — Base graphics plots and SVG diagram
- Palette and inks [L8–11]; `.pex_series_col()` / `.pex_series_lty()` [L15–16]
- `.pex_tick_labels()` / `.pex_par()` / `.pex_widen()` / `.pex_frame()` [L18–63]: Shared plot styling; `.pex_num_label(x, digits = 3)` [L66–68]: numbers in full (also used by threshold sentences and the app's DSA table)
- `.pex_legend_grid()` [L72–77] / `.pex_legend()` [L82–87]: Legends that wrap to the device width
- `pex_plot_trace()` [L155–194] / `pex_plot_tornado()` [L198–246] / `pex_plot_ce_plane()` [L250–288] / `pex_plot_frontier()` [L292–353] / `pex_plot_ceac()` [L357–383] / `pex_plot_evpi()` [L387–400] / `pex_plot_evppi()` [L404–437] / `pex_plot_scenarios()` [L441–502] / `pex_plot_threshold()` [L506–549] / `pex_plot_twoway()` [L553–642] *(exported, `?pex_plots`; the two-way map interpolates each strategy's NMB bilinearly on 201 x 201 points for drawing, white contour lines where the optimal strategy changes, names placed where they fit by window sums)*
- `.pex_xml()` / `.pex_svg_text()` [L646–660] / `pex_diagram_svg()` [L678–809] *(exported)*: State diagram as SVG text

**`R/pex_report_f.R`** — Model report (one self-contained HTML page, D48)
- `pex_report()` [L35–116] *(exported)*: Report of the model, checks, results and the DSA/threshold(s)/two-way/scenario/PSA results it is given (refuses results of another model version); content security policy forbids scripts and loading
- `.pex_report_css` [L112–132]: Page and print styles
- `.pex_html_table()` [L142–162] / `.pex_html_plot()` [L165–174] / `.pex_report_num()` [L177–182]: Escaped tables, plots as base64 PNG, numbers to 7 digits in full
- `.pex_report_summary()` [L184–216] / `.pex_report_model()` [L219–316] / `.pex_report_results()` [L318–334] / `.pex_report_dsa()` [L336–363] / `.pex_report_threshold()` [L365–380] / `.pex_report_twoway()` [L382–395] / `.pex_report_scenarios()` [L397–432] / `.pex_report_psa()` [L434–494]: Report sections (the PSA section ranks parameters by EVPPI)

**`R/pex_app_grid_f.R`** — Grid data for the app
- `.pex_named_sections` / `.pex_formula_name_sections` / `.pex_id_sections` / `.pex_matrix_sections` [L11–14]
- `.pex_col()` / `.pex_grid_columns()` / `.pex_grid_values()` [L16–69]: Column specs (the scenario *Change* column offers parameters, calculations and settings; the correlation columns offer parameters with a distribution)
- `.pex_grid_get()` [L71–81] / `.pex_grid_get_matrix()` [L83–112]: Model section to grid rows (`.id` column for `.pex_id_sections`)
- `.pex_grid_rows()` / `.pex_grid_fail()` [L115–121]
- `.pex_optional_numbers` [L121] / `.pex_grid_bad_number()` [L129–142]: Refuse text in optional number cells (SE, min, max, DSA low/high)
- `.pex_grid_set()` [L144–162] / `.pex_grid_set_named()` [L164–250] / `.pex_grid_set_formula_names()` [L261–325] / `.pex_grid_set_matrix()` [L327–362]: Grid edits to the model (renames cascade by row id; clean parameter/calculation/table renames rewrite formulas and scenarios and return `changed` sections, names moved between rows do not; reserved cost category names refused)
- `.pex_grid_input()` [L365–368]: Parse the JSON sent by the grid

**`R/pex_app_f.R`** — Shiny app
- `run_pexeasy()` [L27–30] / `pexeasy_app()` [L34–43] *(exported)*: Launch or build the app (needs shiny >= 1.11.0, bslib, jsonlite)
- `.pex_new_model()` [L47–105]: Starter template; `.pex_glossary` [L109–189]
- `.pex_formula_help()` / `.pex_grid_div()` / `.pex_intro()` / `.pex_plot_output()` / `.pex_table_div()` [L195–240]: UI helpers
- `.pex_ui()` [L242–598]: `page_navbar(fillable = FALSE)` with Build, Results, Sensitivity (DSA with a *Threshold* card, Scenarios, PSA), Save and export (JSON, R script, CSV, report); the PSA tab has an EVPPI card, Help, Undo/Redo buttons; web only (option `pexeasy.web`): loads `pex-web.js` and a *Guide* link (`data-pex-site`)
- `.pex_max_undo` [L562]: 100 undo steps
- `.pex_grid_payload()` [L606–622]: Grid message with exact number text
- `.pex_server()` [L624–1348]: Model state, version counter, undo/redo stacks (`set_model()` pushes, `load_model()` clears, `step_to()`), replace-model modal, grid and settings observers, DSA/threshold/scenario/PSA results (blank threshold range ends take the DSA values), outputs, downloads (the report holds analyses whose version is current)

**`inst/pexeasy/`**: `app.R` (deploy entry), `www/pex-grid.js` (grid input binding `pexeasy.grid`), `www/pex-web.js` (web version only: downloads through the service worker; resolves `data-pex-site` links against the top page), `www/pex.css`
**`tools/pex_crossvalidate.R`**: Cross-validation (dev only): published HIV/THR/DARTH, WARDEN `run_sim()` cohort + microsimulation, heemod, hesim, dampack, BCEA; skips missing packages; writes `vignettes/articles/pexeasy-validation.csv` (read by `pexeasy_validation.Rmd`); stops on any disagreement
**`tools/build_pexeasy_web.R`**: Static Shinylive web app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse` (default `docs/app`; run by the pkgdown workflow)
