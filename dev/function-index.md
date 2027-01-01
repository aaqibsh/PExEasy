### Function index by file

**`R/run_sim.R`** — Main user-facing simulation runner
- `run_sim()` [L174–644]: Run a DES (standard or constrained) across arms/sensitivities/PSA; `simulations` runs only those PSA samples, each with its own random numbers (the website's workers, D331)
- `rng_states()` [L663–678]: Random number states where each simulation's own draws and its first patient's stream start (D103)
- `rng_jump_matrices()` [L710–724] / `rng_jump()` [L731–744]: The matrices that move an L'Ecuyer-CMRG state n streams on (`rng_stream_matrices` to the power n modulo `rng_modulus`, by squaring with `rng_mat_mul_mod()` and the exact `rng_mul_mod()`; NULL for no move) / the state they move, as n calls of `nextRNGStream()` give (11.9)
- `rng_mul_mod()` [L696–699]: a * b modulo m for whole numbers a, b below 2^32, exact in doubles: a is split into its high and low 16 bits, so that no product reaches 2^53
- `rng_mat_mul_mod()` [L702–706]: The product of two 3 x 3 matrices modulo m

**`R/run_sim_parallel.R`** — Parallel simulation runner
- `run_sim_parallel()` [L179–648]: Like `run_sim()` but uses `future`/`doFuture` for parallel execution

**`R/run_engine.R`** — Internal standard DES engine
- `run_engine()` [L31–44]: Internal engine processing events per patient per arm
- `engine_pt_new()` [L54–125] / `engine_pt_step()` [L351–387] / `engine_pt_output()` [L480–495]: the engine as a run that steps (items 254, 260): its state in an environment, events up to a number or before a patient, the results; `run_engine()` is the three in a row
- `engine_pt_patient()` [L129–194] / `engine_pt_arm()` [L198–346] / `engine_pt_events()` [L392–477]: a patient's start (stream kept before it), a strategy's start, and its events up to a number
- `stop_max_events()` [L506–510]: Stops a run past `.max_events` (100,000) events of a patient in a strategy, in both engines, naming the likely causes (D150)

**`R/run_engine_constrained.R`** — Internal constrained DES engine
- `run_engine_constrained()` [L59–79]: Internal engine for resource-constrained DES; applies a run's `.pex_capacity_plan` before the events at its times (D347)
- `engine_run_new()` [L87–180] / `engine_run_step()` [L423–442] / `engine_run_output()` [L579–593]: the shared clock's run that steps (items 254, 260): its state, events up to a number or a time (`cross_arms` goes on to the next strategy), the results; `run_engine_constrained()` is the three in a row
- `engine_arm_setup()` [L183–416]: a strategy's patients loaded with their streams, the capacity plan and `run$patient_envs` (the patients' environments for linked patients, item 252); `engine_arm_events()` [L447–576]: its events up to a number or a time

**`R/engine_helper_f.R`** — Internal engine utilities
- `load_inputs()` [L41–44]: Evaluate and load unevaluated input expressions into environment
- `debug_inputs()` [L60–91]: Compare old vs new inputs for debug logging
- `initiate_evt()` [L109–130]: Initialise events for a patient at arm start
- `react_evt()` [L153–187]: Process the next event and apply reactions
- `eval_reactevt()` [L209–269]: Evaluate reaction list for a given event
- `get_input()` [L292–324]: Retrieve input value with type coercion
- `interval_out()` [L348–357]: Format simulation output as confidence interval string
- `.set_last_ctx()` [L359–385]: Internal — update error context beacon
- `log_add()` [L388–394]: Append an entry to the debug log
- `on_error_check()` [L396–408]: Wrap expression for error handling/continue-on-error
- `with_write_flags_lang()` [L459–504] *(exported)*: Track assignments in expression for debug mode
- `transform_debug()` [L519–534]: Reshape raw debug data into display format
- `export_log()` [L549–605]: Write debug log to file
- `expand_evts_bwd()` [L619–675]: Expand event data to fill time points (backward accumulation)
- `expand_evts_fwd()` [L689–745]: Expand event data to fill time points (forward accumulation)
- `compute_outputs_timseq()` [L777–961]: Compute timed-frequency outputs
- `compute_outputs()` [L1000–1339]: Compute all discounted outputs for a patient
- `engine_event_streams()` [L1345–1356]: The start of each event's own random number stream for a patient (PExEasy, D397): substream 1 + n_arms + k of the patient's stream for the k-th name, from its first substream `evt_stream` (substrea..

**`R/input_f.R`** — Input construction, event queue wrappers, and utilities
- `replicate_profiles()` [L35–51]: Replicate patient profiles across arms
- `create_indicators()` [L71–98]: Create sensitivity/scenario indicator variables
- `sens_iterator()` [L119–124]: Iterate through DSA/scenario combinations
- `pick_psa()` [L196–207]: Draw PSA samples from a distribution function
- `pick_val_v()` [L269–374]: Select values across base/sensitivity/PSA with a vector of options
- `input_block()` [L475–608]: Build a `{}` block calling `pick_val_v`; `binary=TRUE` = 0/1 indicators per param, `binary=FALSE` (default) = grouped integer DSA labels via `dsa_indicators`
- `add_item()` [L665–740]: Add named items to the input list (does not support native pipe `|>`)
- `add_item2()` [L758–772] *(deprecated)*: Older item-adding variant (now merged into `add_item()`)
- `modify_item()` [L804–819] *(deprecated)*: Modify items in input list (no longer needed)
- `modify_item_seq()` [L855–880] *(deprecated)*: Sequential item modification (no longer needed)
- `queue_create()` [L893–895]: Create Rcpp-backed priority event queue
- `new_event()` [L922–958]: Add event(s) for a patient to the queue
- `next_event()` [L969–972]: Peek at the next event(s) in the queue
- `next_event_pt()` [L984–989]: Peek at next event(s) for a specific patient
- `pop_event()` [L999–1002]: Remove the top event from the queue
- `pop_and_return_event()` [L1011–1014]: Remove and return the top event (creates new named list)
- `pop_into()` [L1016–1018]: Internal — pop into a pre-allocated 3-element list buffer (avoids list allocation)
- `remove_event()` [L1030–1066]: Remove named event(s) for a patient
- `modify_event()` [L1093–1135]: Modify event time/name for a patient (creates if missing by default)
- `queue_empty()` [L1144–1147]: Check if queue is empty
- `queue_size()` [L1156–1159]: Get number of events in queue
- `has_event()` [L1170–1174]: Check if a patient has a named event
- `get_event()` [L1185–1189]: Get time of a named event for a patient
- `resource_discrete()` [L1290–1469]: Create Rcpp-backed discrete resource; accepts `discipline`, `max_queue`, `allow_multiple_queue`; indivisible `attempt_free(amount)` matching; methods: `queue_wait_time`, `had_to_queue`, `time_in_use`, `utilization`, `n_using`, `total_patients_blocked`, `total_patients_queued`, `batch_seize`
- `print.resource_discrete()` [L1478–1485]: Print method for `resource_discrete`
- `seize()` [L1507–1523]: Acquire a resource for current patient; returns TRUE/FALSE/NA
- `release()` [L1541–1552]: Free a resource (indivisible; NULL = 1) + auto-trigger next queued patient via `resume_event`
- `release_if_using()` [L1569–1575]: Free a resource for current patient only if using; no error, no queue removal if not using
- `seize_all()` [L1603–1636]: Atomically seize multiple resources (all_or_none or sequential); queues ALL bottlenecks; `force_unblock` argument for deadlock resolution; duplicate resource check
- `release_all()` [L1659–1717]: All-or-none release of multiple resources; NULL amounts = release all + purge queue; specific amounts = indivisible matching, no queue purge; emits message if not using all
- `release_all_if_using()` [L1732–1770]: All-or-none release of multiple resources only if using all; never touches queues; emits message if not using all
- `shared_incr()` [L1783–1786]: Increment a `shared_input` counter, return new value
- `shared_decr()` [L1799–1802]: Decrement a `shared_input` counter, return new value
- `shared_input()` [L1898–1964]: Create shared input object for constrained DES
- `add_reactevt()` [L2003–2033]: Add reactions (event-triggered logic) to the model
- `random_stream()` [L2075–2106]: Create a random number stream object for reproducibility
- `add_tte()` [L2135–2168]: Add time-to-event draws to the input list
- `adj_val()` [L2222–2262]: Integrate a value over a time interval (supports discounting)
- `disc_ongoing()` [L2284–2300]: Discount ongoing (flow) value between two time points
- `disc_instant()` [L2320–2330]: Discount an instantaneous value at a single time point
- `disc_cycle()` [L2358–2413]: Discount a cycle-based value
- `extract_from_reactions()` [L2448–2454]: Extract item/event references from reaction list
- `ast_as_list()` [L2510–2531]: Convert R AST expression to a nested list
- `extract_elements_from_list()` [L2656–2766]: Extract assignments/references from AST list
- `.node_head_name()` [L2771–2786]: Return a single operator/name for the "head" of a node, or NULL
- `.is_call_named()` [L2789–2792]: Predicate to test if node is a call with a given name (or one of names)
- `expr_from_list()` [L2795–2815]: Rebuild a language object from the list-form AST
- `clean_output()` [L2818–2824]: Compact deparse + tidy up quotes/backticks/spaces for stable string output
- `.lhs_to_name()` [L2828–2834]: Convert a (possibly list-form) LHS node into a printable "target name"
- `extract_defs()` [L2844–2860]: Extract relevant definitions from sublist
- `extract_assignment_targets()` [L2899–2992]: Extract assignments from expression for debug mode

**`R/calculator_f.R`** — Statistical/distributional utilities
- `draw_tte()` [L60–92]: Draw time-to-event from common parametric distributions (flexsurv's, from `R/distributions_f.R`)
- `rdirichlet()` [L112–140]: Sample from a Dirichlet distribution
- `rdirichlet_prob()` [L173–201]: Sample Dirichlet with SE-based parameterisation
- `rbeta_mse()` [L223–243] / `qbeta_mse()` [L262–275]: Beta distribution parameterised by mean and SE
- `rgamma_mse()` [L296–310] / `qgamma_mse()` [L330–344]: Gamma distribution parameterised by mean and SE
- `rcond_gompertz_lu()` [L367–380] / `rcond_gompertz()` [L402–415] / `pcond_gompertz()` [L437–445]: Conditional Gompertz functions
- `rpoisgamma()` [L488–571]: Draw from Poisson-Gamma (negative binomial) distribution
- `cond_mvn()` [L599–641]: Conditional multivariate normal distribution
- `cond_dirichlet()` [L668–696]: Conditional Dirichlet distribution
- `discrete_resource_clone()` [L861–870]: Clone a `resource_discrete` object
- `.resource_discrete_from_xptr()` [L705–849]: Creates a discrete resource from an external pointer

**`R/distributions_f.R`** — flexsurv 2.4.0's distributions in base R, unexported, same values and draws (D180)
- `pgompertz()` [L13–44]: Gompertz distribution function (flexsurv's shape, rate)
- `qgompertz()` [L46–62]: Gompertz quantiles; Inf for those a negative shape never lets have the event
- `rgompertz()` [L64–69]: Gompertz draws (uniform numbers through `qgompertz()`)
- `pllogis()` [L71–85] / `qllogis()` [L87–92] / `rllogis()` [L94–99]: Log-logistic (shape, scale); `log.p` corrected in `qllogis()`
- `pweibullPH()` [L101–104] / `qweibullPH()` [L106–109] / `rweibullPH()` [L111–113]: Weibull, proportional hazards form (shape, scale)
- `pgengamma()` [L115–140] / `qgengamma()` [L142–157] / `rgengamma()` [L159–177]: Generalised gamma (mu, sigma, Q); mixed Q draws corrected
- `pgenf()` [L185–206] / `qgenf()` [L208–223] / `rgenf()` [L225–243]: Generalised F (mu, sigma, Q, P) as flexsurv's, the generalised gamma at P = 0 (item 141)
- `.pex_dist_prep()` [L249–262]: flexsurv's dbase()/rbase(): arguments recycled, NaN and NA marked, the valid positions
- `.pex_dist_p()` [L264–268] / `.pex_dist_below()` [L270–273] / `.pex_dist_numeric()` [L275–282]: Probability on the lower tail, value below 0, numeric check
- `.pex_gompertz_ok()` [L286–290] / `.pex_llogis_ok()` [L292–296] / `.pex_gengamma_ok()` [L298–302]: The parameters each accepts, with flexsurv's warnings
- `.pex_genf_ok()` [L304–310]: the generalised F's parameters, sigma and P not negative

**`R/RcppExports.R`** — Auto-generated Rcpp wrappers (do not edit manually)
- `luck_adj()` [L77–79]: Luck adjustment for correlated survival draws
- `qcond_exp()` [L94–96] / `qcond_weibull()` [L111–113] / `qcond_weibullPH()` [L128–130] / `qcond_llogis()` [L145–147] / `qcond_gompertz()` [L165–167] / `qcond_lnorm()` [L186–188] / `qcond_norm()` [L207–209] / `qcond_gamma()` [L228–230]: Vectorised conditional quantile functions
- `qtimecov()` [L409–411]: Time-to-event with time-varying covariates
- `disc_cycle_v()` [L453–455] / `disc_instant_v()` [L470–472] / `disc_ongoing_v()` [L488–490]: Vectorised Rcpp discounting functions
- Queue/resource C++ wrappers [L461–631, but for L513–519]: `queue_create_cpp`, `new_event_cpp`, etc.
- `pex_ignore_sigpipe_cpp()` [L548–550] / `pex_sigpipe_ignored_cpp()` [L552–554]: PExEasy's own (`src/pex_signals.cpp`): SIGPIPE ignored, keeping its action, or that action put back; whether SIGPIPE is ignored (never on Windows)
- `pex_pbkdf2_sha256_cpp()` [L544–546]: PExEasy's own (`src/pex_crypto.cpp`): PBKDF2 with HMAC-SHA-256 (SHA-256 per FIPS 180-4), the key of a locked model file (item 251)
- `queue_create_cpp()` [L492–494]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `new_event_cpp()` [L496–498]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `next_event_cpp()` [L500–502]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `next_event_pt_cpp()` [L504–506]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `pop_event_cpp()` [L508–510]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `pop_and_return_event_cpp()` [L512–514]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `pop_into_cpp()` [L516–518]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `remove_event_cpp()` [L520–522]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `modify_event_cpp()` [L524–526]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `queue_empty_cpp()` [L528–530]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `queue_size_cpp()` [L532–534]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `has_event_cpp()` [L536–538]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `get_event_cpp()` [L540–542]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `create_discrete_resource_cpp()` [L556–558]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_size_cpp()` [L560–562]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_queue_size_cpp()` [L564–566]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_n_free_cpp()` [L568–570]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_patients_using_cpp()` [L572–574]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_patients_using_times_cpp()` [L576–578]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_is_patient_in_queue_cpp()` [L580–582]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_is_patient_using_cpp()` [L584–586]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_attempt_block_cpp()` [L588–590]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_attempt_free_cpp()` [L592–594]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_attempt_free_if_using_cpp()` [L596–598]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_next_patient_in_line_cpp()` [L600–602]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_queue_priorities_cpp()` [L604–606]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_queue_start_times_cpp()` [L608–610]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_modify_priority_cpp()` [L612–614]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_add_resource_cpp()` [L616–618]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_remove_resource_cpp()` [L620–622]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_queue_wait_time_cpp()` [L624–626]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_queue_elapsed_time_cpp()` [L628–630]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_had_to_queue_cpp()` [L632–634]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_get_patient_using_start_time_cpp()` [L636–638]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_total_patients_blocked_cpp()` [L640–642]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_total_patients_queued_cpp()` [L644–646]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_batch_seize_cpp()` [L648–650]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_seize_all_cpp()` [L652–654]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_release_all_cpp()` [L656–658]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_release_all_if_using_cpp()` [L660–662]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_export_state_cpp()` [L664–666]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_import_state_cpp()` [L668–670]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `discrete_resource_clone_xptrs_cpp()` [L672–674]: Generated by Rcpp::compileAttributes(): calls the compiled function of src/
- `rpoisgamma_rcpp()` [L699–701]: Draw time to event (tte) from a Poisson or Poisson-Gamma (PG) Mixture/Negative Binomial (NB) Process using C++

**`R/results_summary_f.R`** — Results summarisation (corrected for PExEasy, D116/D172)
- `.detect_results_level()` [L29–37]: Internal helper to detect results nesting level, past simulations that did not run
- `.first_ran()` [L41–44]: First simulation that ran (not NULL) of a simulation list, or of a list of analyses (`nested = TRUE`)
- `.summary_arm_ref()` [L47–56]: Place of the reference arm; refuses an arm not in the results, naming the arms
- `.ratio_out()` [L61–68]: PSA ICER/ICUR cell: ratio of the mean increments over the simulations where both are known, the ratio alone (no "(NA; NA)", 11.102), NA for the reference
- `.need_dplyr()` [L74–79]: Stops ceac_des()/evpi_des() with a clear message where dplyr is not installed (11.102)
- `.psa_nmb()` [L81–103]: Net benefits of the simulations that ran by threshold and arm, long format, for ceac_des()/evpi_des(); checks arms
- `summary_results_det()` [L150–245]: Summarise deterministic simulation results (auto-unwraps; says a simulation did not run)
- `summary_results_sim()` [L289–380]: Summarise PSA simulation results (auto-unwraps)
- `summary_results_sens()` [L418–525]: Summarise sensitivity/scenario analysis results, each over its own simulations
- `extract_psa_result()` [L559–567]: Extract a specific element from PSA results list (rows numbered by the simulations' places)
- `ceac_des()` [L611–626]: Compute cost-effectiveness acceptability curve (CEAC) data
- `evpi_des()` [L664–678]: Compute expected value of perfect information (EVPI), one row per threshold
- `print.warden_results()` [L692–711]: Print method for warden_results objects

**`R/utilities.R`** — HTA utility functions
- `waning_hr()` [L19–30]: Compute effective HR under linear/exponential/instant waning
- `draw_categorical()` [L43–49]: Return 1-based index from uniform draw and probability vector
- `qcategorical()` [L61–63]: Alias for draw_categorical() with quantile naming
- `scale_remaining_time()` [L76–82]: Rescale remaining time to an event by a hazard ratio

**`R/validate.R`** — Model validation
- `validate_model()` [L30–140]: Static checks on model inputs before run_sim()

**`R/old_R_nowincpp.R`** — Legacy R implementations (superseded by Rcpp, kept for reference)
- `luck_adj_old()` [L74–98] / `disc_ongoing_v_old()` [L117–130] / `disc_instant_v_old()` [L146–152] / `disc_cycle_v_old()` [L196–243]: Old vectorised R versions
- `qcond_gompertz_old()` [L260–268] / `qcond_exp_old()` [L285–291] / `qcond_weibull_old()` [L308–314] / `qcond_weibullPH_old()` [L330–340] / `qcond_llogis_old()` [L357–363] / `qcond_lnorm_old()` [L383–389] / `qcond_norm_old()` [L410–416] / `qcond_gamma_old()` [L437–443]: Old conditional quantile functions
- `qtimecov_old()` [L601–697]: Old time-varying covariate TTE function

**`R/data.R`** — Dataset documentation
- `tte.df`: Example time-to-event data frame for package examples

**`R/PExEasy-package.R`** — Package help page `?PExEasy` (credits), `useDynLib(PExEasy)`
- `.onUnload()` [L50–52]: Unloads the compiled code
### PExEasy (Markov cohort, partitioned survival and patient-level simulation models, browser app)

**`R/pex_exercise_f.R`** — Exercises for courses (D310)
- `.pex_exercise_checks` / `.pex_answer_measures` / `.pex_exercise_sections` / `.pex_exercises` [L6–56]: the kinds of check, answers, sections and the built-in exercises
- `pex_exercises()` [L84–89] / `pex_exercise()` [L93–115] / `pex_check_step()` [L174–232] *(exported)*: list, read (built-in or JSON file) and check a step
- `.pex_exercise_valid()` [L120–164]: an exercise file checked field by field; `.pex_check_answer()` [L237–267]: a number against the model's result

**`R/pex_trial_f.R`** — Trial-based analyses (D313, D314)
- `pex_qaly_auc()` [L40–82] *(exported)*: QALYs as the area under each patient's utilities; by group, plain and baseline-adjusted differences
- `.pex_adjusted_means()` [L88–107]: group means and differences from the first group, by least squares, with and without the centred baseline
- `pex_trial_cea()` [L156–222] / `print.pex_trial_cea()` [L225–242] *(exported)*: arm means, bootstrap within arms, increments with percentile intervals, ICER, the bootstrap as a `pex_psa()`


**`R/pex_priority_f.R`** — Choices across programmes (D315, D316)
- `pex_league_table()` [L39–111] *(exported)*: WHO-CHOICE's expansion path over groups of alternatives, with a budget
- `pex_mcda()` [L146–217] *(exported)*: linear value functions, weights, ranks and each weight's range that keeps the best option
- `pex_smaa()` [L277–433] *(exported)* / `print.pex_smaa()` [L436–446] / `plot.pex_smaa()` [L449–467]: stochastic multicriteria acceptability analysis: rank acceptabilities, central weights and confidence factors with uncertain weights and performance (item 234)

**`R/pex_app_priority_f.R`** — The app's panel for choices across programmes (D315, D316)
- `.pex_read_table_text()` [L8–25]: a typed or pasted table, names first
- `.pex_priority_panel()` [L27–90] / `.pex_priority_server()` [L92–197]: the Results page's accordion and its server


**`R/pex_checklists_f.R`** — Quality checklists beside CHEERS 2022 (D319)
- `pex_philips()` [L34–67] / `pex_advishe()` [L71–103] *(exported)*: the Philips framework and AdViSHE's 13 questions, each item with what the model gives
- `.pex_quality_checklist()` [L105–110] / `print.pex_quality_checklist()` [L113–120] / `.pex_checklist_facts()` [L123–234]: the table, its print, and the sentences about the model


**`R/pex_lay_f.R`** — A summary in plain words (D320)
- `pex_lay_summary()` [L28–49] *(exported)*: the summary as Markdown, HTML or Word
- `.pex_lay_money()` [L53–57] / `.pex_lay_time()` [L60–67] / `.pex_lay_blocks()` [L69–151]: amounts and times in words, and the summary's blocks


**`R/pex_slides_f.R`** — PowerPoint slides of the key results, base R only (D323)
- `pex_slides()` [L28–37] *(exported)*: writes the .pptx
- `.pex_slides_raw()` [L41–113] / `.pex_slide_rows()` [L116–119]: the slides' content, tables in parts of 12 rows
- `.pex_emu()` [L122–122] / `.pex_pptx_title()` [L125–128] / `.pex_pptx_text()` [L131–150] / `.pex_pptx_rect()` [L153–158] / `.pex_pptx_xfrm()` [L160–163] / `.pex_pptx_table()` [L167–209] / `.pex_pptx_picture()` [L212–219] / `.pex_plot_png()` [L223–232] / `.pex_pptx_slide()` [L236–259] / `.pex_pptx_sld()` [L271–275] / `.pex_pptx()` [L279–378]: shapes, slides and the package; `.pex_pptx_ns`, `.pex_pptx_group`, `.pex_pptx_theme`


**`R/pex_submission_f.R`** — Results tables laid out as in a NICE company submission (D321)
- `pex_submission_tables()` [L34–203] / `print.pex_submission()` [L206–213] *(exported)*: base case, pairwise, NHB, PSA, one-way, scenarios and variables tables, or a document


**`R/pex_import_f.R`** — Models read from Excel, CSV and heemod's tabular files (D322)
- `pex_read_xlsx()` [L41–46] / `pex_read_csv()` [L50–63] *(exported)*: a model from PExEasy's workbook or its sheets as CSV files
- `.pex_check_paths()` [L66–75] / `.pex_model_from_tables()` [L79–122] / `.pex_list_model()` [L126–129] / `.pex_settings_from_text()` [L136–156] / `.pex_read_csv_file()` [L160–187]: paths, tables to a model, settings from text, a CSV file as text
- `.pex_xlsx_read()` [L198–206] / `.pex_xml_attr()` [L251–256] / `.pex_xml_decode()` [L261–277] / `.pex_sub_each()` [L280–288] / `.pex_xlsx_strings()` [L291–296] / `.pex_xlsx_runs()` [L299–302] / `.pex_xlsx_table()` [L305–327] / `.pex_xlsx_refs()` [L367–387] / `.pex_xlsx_col()` [L390–393] / `.pex_read_table_file()` [L396–407]: the base-R workbook reader
- `pex_read_heemod()` [L457–481] *(exported)* / `.pex_heemod_import()` [L486–869] / `.pex_import_files()` [L880–910]: heemod's tabular files as a model, and the app's import of uploads
- `.pex_heemod_number()` [L914–927] / `.pex_heemod_multinomial()` [L930–937] / `.pex_heemod_psa()` [L941–1007] / `.pex_substitute_symbols()` [L1010–1020] / `.pex_heemod_walk()` [L1031–1092] / `.pex_heemod_lookup()` [L1097–1162]: numbers from literal arithmetic, distributions, formulas and look-ups in PExEasy's terms
- `.pex_xlsx_open()` [L211–248]: A workbook's parts: its sheets' `names` and the `paths` of their XML, its shared `strings`, the XML of `workbook.xml`, and `read()`, which gives the text of any part (NULL for one the workbook does..
- `.pex_xlsx_values()` [L334–363]: A sheet's cells that hold a value: their references (`ref`, such as "C5") and values as text (`value`): numbers as the shortest text that reads back as the same number, the last value a formula com..


**`R/pex_expr_f.R`** — Formula sandbox and conversion helpers
- `.pex_des_group_funs` [L181–181]: the functions of the other patients of a group (item 252), allowed in reactions to events; `level_at`, `time_to_level` and `mean_level` are in `.pex_des_sim_funs` (item 145)
- Constants [L9–177]: allowed operators, math (`.pex_special_funs`: gamma, beta and trigonometric functions, names not reserved, D340), HE and survival functions (`.pex_survival_funs`: the `tp_` functions; `.pex_curve_funs`: the `surv_` functions; `.pex_spline_funs`: the six spline curves, the only calls where `c()` is allowed; `.pex_signed_args`: arguments that can be negative, of the survival helpers, `waning_hr()`'s `time_on_tx` and `start`, and `q` and the mean or location of `pnorm()` and `plogis()`; `.pex_des_signed_args`: the same for simulation-only functions (normal, lognormal and logistic means and locations, flexsurv's Gompertz shape and gengamma `mu` and `Q`, `mvrnorm()`'s `mu`; not WARDEN's conditional Gompertz helpers, D114); `.pex_draw_tte_dists`: for each of `draw_tte()`'s twelve distributions, what each coefficient is and the numbers it takes ("any", "positive", "nonnegative"), those it can do without ("poisgamma"'s `coef2`), the numbers `beta_tx` takes (NA where it is not used) and the other arguments its draw takes, with theirs ("flag", "whole"), 10.47; `.pex_draw_tte_signed`: `draw_tte()`'s by distribution, from that table; `.pex_stats_funs`: `plogis`, `pnorm` of one value, D110; `.pex_he_funs` with `waning_hr` and `surv_from_tp`, `.pex_waning_types`, `.pex_surv_from_tp_only`: the refusal of `surv_from_tp()` outside curves, D129), time variables (`cycle`, `time`, `cycle_length`, and the time in the current state `cycle_in_state`, `time_in_state` in `.pex_state_vars`), 5,000-character formula limit; simulation formulas (D86): `.pex_des_stats_funs` (r/q/p of eleven stats distributions, translated as `stats::f`), `.pex_des_flexsurv_funs` (flexsurv's quantiles and `pgengamma`, which WARDEN does not import: translated as `flexsurv::f`), `.pex_des_sim_funs` (those, WARDEN's flexsurv imports, WARDEN's simulation helpers and MASS's `mvrnorm`; reserved names in simulations), `.pex_des_funs` (the whitelist of simulation formulas, with `unlist()` and `[[` for lists such as the times "poisgamma" draws, D130; base functions such as `c` stay usable as item names)
- `.pex_base_env()` [L2104–2160]: the values a base case's formulas see in given cycles (parameters, tables, time per cycle, calculations); the probe and pex_formula_over_time() use it; `values` gives parameters vectors of values (item 173)
- `.pex_check_num()` [L234–255]: Shared argument checks of the helpers formulas use; returns the values, those within 1e-9 of a closed limit as the limit; others outside refused, shown with 15 digits (D148)
- `test_positive()` [L384–387] / `ppv()` [L391–396] / `npv()` [L400–405] *(exported)*: Bayes' revision by a test (item 106), in every formula; `.pex_bayes_args()` [L409–413] checks their probabilities
- `rate_to_prob()` [L417–421] / `prob_to_rate()` [L425–429] / `rescale_prob()` [L433–438] *(exported, `?pex_conversions`)*: Rate/probability conversion and rescaling to another time span
- `median_to_rate()` [L444–447] *(exported)*: The yearly rate of an exponential curve with this median (D258)
- `prob_to_odds()` [L451–455] / `odds_to_prob()` [L459–464] / `apply_hr()` [L468–472] / `apply_rr()` [L476–480] / `apply_or()` [L484–491] *(exported)*: Apply relative effects to probabilities
- `.pex_check_ways()` [L507–512] / `.pex_recycle()` [L518–524]: Check each way's probability in [0, 1], named by its place, and return the ways; recycle values to the longest, those of full length kept with their names and dims (NULL for a length 0, incompatible lengths refused)
- `competing_prob()` [L528–548] / `rescale_competing()` [L675–709] *(exported, `?pex_conversions`)*: A way's probability in a cycle when two or more ways out compete: from each way's probability alone, by the shares of the cumulative hazards; or from the shares that left by each way over a period (`alone = TRUE`: the way's probability alone)
- `combine_prob()` [L604–617] *(exported, `?pex_conversions`)*: an event's probability from independent probabilities, 1 - prod(1 - p) (item 131)
- `pick_value()` [L552–584] *(exported, `?pex_conversions`)*: the value at a position among values given in order, the last past the end (item 224)
- `.pex_mat_pow()` [L588–600]: a square matrix to a whole power by repeated squaring, injected into simulations as `mat_pow()` (item 208)
- `surv_blend()` [L649–657] / `blend_weight()` [L661–671] *(exported)*: A trial's curve blended into long-term data, S1^(1 - w) S2^w, w a beta distribution function over a window (Che, Green and Baio 2023, eq. 1; D301)
- `.pex_waning_hr()` [L716–740]: WARDEN's `waning_hr()` for formulas, vectorised over runs and cycles with WARDEN's arithmetic (type, `base_hr` at least 0, above 0 for "exponential", `duration` at least 0, numbers checked; D129); `.pex_surv_from_tp()` [L744]: stops, since the engine replaces `surv_from_tp()` in curves
- `.pex_check_tp()` [L969–974] / `.pex_check_positive()` [L976–978] / `.pex_check_finite()` [L980–982]: Argument checks shared by the survival helpers (`.pex_check_tp()` returns the time, D148)
- `.pex_genf_shapes()` [L1095–1102] / `.pex_genf_logS()` [L1109–1119] / `.pex_genf_logf()` [L1121–1129]: the generalised F's delta, s1 and s2 (digits kept for small P), log survival (beta tail) and log density (item 141)
- `tp_exponential()` [L986–991] / `tp_weibull()` [L995–1001] / `tp_weibull_ph()` [L1005–1011] / `tp_gompertz()` [L1015–1026] / `tp_loglogistic()` [L1030–1036] / `tp_lognormal()` [L1040–1048] / `tp_gamma()` [L1052–1061] / `tp_genf()` [L1133–1141] / `tp_gengamma()` [L1065–1087] / `tp_polyweibull()` [L1214–1222] *(exported, `?pex_survival`)*: Per-cycle probability 1 - S(t + h) / S(t) from a flexsurv-parametrised survival curve
- `.pex_weibull_prob_scale()` [L1205–1210]: the scale of the Weibull of a shape whose probability over a period is p (item 212)
- `.pex_spline()` [L1150–1193]: Royston-Parmar spline of log time as flexsurv builds it (checks, matrices with one row per value recycled with `time`); `tp_spline()` [L1226–1230] / `tp_spline_odds()` [L1234–1242] / `tp_spline_normal()` [L1246–1253] *(exported, `?pex_survival`)*: probability from the difference of log S on the hazard, odds and normal scales (D70)
- `.pex_pwexp_cumhaz()` [L1363–1392]: Cumulative hazard of a piecewise exponential curve (D269)
- `tp_pwexp()` / `surv_pwexp()` [L1399–1410] *(exported)*: Piecewise exponential transition probability and survival (D269)
- `tp_fp()` [L1457–1460] / `surv_fp()` [L1464–1467] *(exported)*: fractional polynomial curves, the hazard summed by steps (item 159); `.pex_fp_cumhaz()` [L1418–1447]
- `apply_or_surv()` [L497–503] *(exported)*: an odds ratio on the odds of the event of a reference curve (item 165)
- `.pex_check_time()` [L1255–1257]: Time argument of the `surv_` functions, returned (D148); `surv_exponential()` [L1261–1265] / `surv_weibull()` [L1269–1274] / `surv_weibull_ph()` [L1278–1283] / `surv_gompertz()` [L1287–1297] / `surv_loglogistic()` [L1301–1306] / `surv_lognormal()` [L1310–1315] / `surv_gamma()` [L1319–1324] / `surv_genf()` [L1350–1357] / `surv_gengamma()` [L1328–1346] / `surv_spline()` [L1489–1492] / `surv_spline_odds()` [L1496–1499] / `surv_spline_normal()` [L1503–1506] / `surv_weibull_prob()` [L1471–1474] / `surv_polyweibull()` [L1478–1485] *(exported, `?pex_survival`)*: S(t) of the same curves, for the curves of partitioned survival models (D62, D70)
- `.pex_ifelse()` [L1514–1526]: Recycling `ifelse` used inside formulas
- `.pex_formula_c()` [L1532–1540]: `c()` in formulas, a matrix with one row per run (only for the coefficients and knots of a spline curve)
- `.pex_table()` [L1542–1568] / `.pex_lookup()` [L1570–1587]: Lookup tables in formulas (the largest key at or below the value)
- `.pex_lookup_linear()` [L1591–1608]: `lookup_linear()`, a table read between its keys by straight lines (item 94)
- `.pex_lookup_by()` [L1612–1638]: a table with a second key read at each value of `by` (item 195)
- `.pex_sandbox()` [L1640–1707]: Evaluation environment (parent `emptyenv()`), min/max mapped to pmin/pmax
- `.pex_formula_probe()` [L2167–2207]: A formula's mistake or its first-cycle value at the base values, for the grid's box (D308); `.pex_formula_functions()` [L2211–2214]: names suggested after the model's
- `.pex_parse()` [L1709–1739] / `.pex_check_ast()` [L1903–2050]: Parse a formula and reject anything outside the AST whitelist (spline curves: `gamma` and `knots` as `c()` of the same number of values, matched with `match.call()`; `waning_hr()`'s four values needed and its type one of three in quotes; `surv_from_tp()` only with `curve = TRUE`, one value, not nested; D129; `competing_prob()` and `rescale_competing()` with two or more ways, `from` and `to` by name, `alone` written as TRUE or FALSE; D142)
- `.pex_rename_symbols()` [L1773–1780]: Rename whole names in formulas via parse data (argument names, quoted text, longer names and layout untouched; swaps work; `event_calls = TRUE` also renames the event named in `get_event()`/`has_event()`); `.pex_rename_strategy_strings()` [L1785–1790]: strategy names compared with `strategy` (`==`, `!=`, `%in%`); `.pex_rename_tokens()` [L1795–1819]: the shared token replacement; `.pex_rename_texts()` [L1823–1834]: renamed text constants, with their quote kept and escaped; `.pex_pd_children()` ... `.pex_pd_strategy_texts()` [L1880–1899]: parse-data helpers (children, symbol, call name, parent; the texts named in `get_event()`/`has_event()` and those compared with `strategy`)
- `.pex_eval()` [L2061–2096]: Evaluate a compiled formula vectorised over runs
- `.pex_timer` [L2053–2053]: the times of the formulas while pex_profile() runs (item 242)
- `.pex_muffle_warning()` [L225–225]: A calling handler that silences a warning (with `withCallingHandlers()`)
- `tp_weibull_prob()` [L1197–1201]: Weibull transition probability whose scale makes the probability over `period` equal `p`, for a given shape
- `.pex_pd_children()` [L1838–1841]: The rows of parse data `pd` directly under the expression `id`, in the order they are written
- `.pex_pd_is_symbol()` [L1844–1847]: Whether the expression `id` is the symbol `name` and nothing else
- `.pex_pd_call_name()` [L1851–1856]: The function the expression `id` calls by name ("" if it is not such a call)
- `.pex_pd_parent()` [L1859–1859]: The expression that holds the expression `id` (0 at the top)
- `.pex_pd_event_texts()` [L1863–1876]: The text tokens that name an event: the first argument of get_event() and has_event()
- `.pex_expr_depth()` [L1744–1763]: The depth of a formula, walked without recursion

**`R/pex_model_f.R`** — Settings, HTA presets, the columns of each section, and `pex_model()` with its covariance and sample sets
- Constants [L3–64]: spec version, choices, cycle units per year, limits, reserved names, column specs (`.pex_cols`, incl. `observed`, `subgroups`, `subgroup_values` and the simulation sections `items`, `events`, `reactions`, `outcomes`), settings a scenario can change (`.pex_scenario_settings`; those whose values are words, `.pex_scenario_words`), `.pex_base_label` ("Base case"), `.pex_population_label` ("Population"), `.pex_os_curve` ("Overall survival", the observed curve that is overall survival in every model)
- `.pex_par_scale()` [L140–152]: The factors of parameters typed in days, weeks or months, or per day, week or month (D262)
- `pex_settings()` [L405–594] *(exported)*: Build settings (cycle, horizon, discounting from a cycle's start, middle or end, by cycle or by whole years (D09), correction, transitions as probabilities or yearly rates (D186), WTP, comparator; for simulations patients, seed and accumulation; `mortality_table` and `start_age`, the general population's risk of death as the lowest, D225; `utility_norms`, utilities that fall with age, D226); a comparator or patient weight that is not a vector is refused with no warning from `is.na()` (D134)
- `pex_hta_presets()` [L770–770] / `pex_apply_preset()` [L774–799] *(exported)*: reference cases of seven HTA bodies (table `.pex_hta_presets`: rates, currency, threshold or NA, scenario rates, source); applying one sets the rates, currency and a stated threshold (D190)
- `.pex_match_arg()` [L802–810] / `.pex_as_count()` [L812–819]: Argument helpers
- `pex_analysis_settings()` [L899–986] *(exported)*: Choices of the app's analysis pages saved with the model (PSA samples, seed, highest WTP and scenario; threshold and two-way parameters, strategy, ranges, grid; VOI population; budget categories, NULL = all; a simulation's repeated runs and numbers of patients, NULL = the model's, a file's list unlisted); NA = the app's default; change no result (D83); `.pex_budget_choice()` [L1019–1023]: the budget impact's categories from the saved ones; `.pex_cost_units()` [L1046–1050]: each cost category's unit, "year" or "cycle" (blank or missing column; D178); `.pex_cost_names()` [L1054–1060]: the budget's categories, a simulation's cost outcomes or the cost categories (D168); `decimal_mark` (item 135) and `.pex_decimal_text()` [L1004–1013]: text with a decimal comma read with a point
- `.pex_cat_weights()` [L1029–1040]: Each cost category's weight in the perspective chosen (D278)
- `pex_model()` [L1777–1819] *(exported)*: Build a `pex_model` from states, strategies, parameters, correlations, transitions, values, scenarios; `type` `"markov"`, `"psm"` (partitioned survival, with `curves`; D62) or `"des"` (patient-level simulation with `items`, `events`, `reactions`, `outcomes`, run by WARDEN; D86); `observed` survival to compare with (D68); `budget` table of the people who start each strategy in each year (D72); `analysis_settings` (D83); `subgroups` and `subgroup_values` (D87); warns about columns and settings it ignores (D71)
- `pex_set_covariance()` [L1865–1955] *(exported)*: Standard errors and correlations of a group of parameters from a covariance matrix (`stats::cov2cor()`), or correlations from a correlation matrix; pairs among them replaced, zeros dropped, plain errors (D65)
- `pex_set_samples()` [L1998–2080] *(exported)*: A table of samples (a row per sample, a column per parameter) as a set of the `samples` section, in the place of a set of that name (parameters it drops become fixed); its parameters get the distribution "samples", lose their correlations and keep their values or take the samples' mean or median; NULL removes a set and fixes its parameters (D127)
- `.pex_reserved_names()` [L40–43]: Names a parameter, calculation or table may not take: the time variables, `C` and the functions formulas allow
- `.pex_curves_max()` [L993–999]: The highest threshold of the acceptability curves that shows the model's threshold: `wtp_max` when it reaches the threshold, otherwise a round number at least twice the threshold (curves that stopp..

**`R/pex_model_read_f.R`** — A model's sections read and normalised: numbers, text, tables, functions
- `.pex_norm_functions()` [L455–458] / `.pex_function_defs()` [L463–475] / `.pex_function_args()` [L479–484]: the model's functions (item 99), read and parsed
- `.pex_expand_functions()` [L491–524]: a formula with each call to a model function replaced by its formula, arguments in brackets; refuses recursion
- `.pex_check_functions()` [L533–578]: names, arguments and formulas of the model's functions
- `.pex_number_pattern` / `.pex_number_padded` [L50–55]: A number as written (R's decimal numbers with an optional exponent; no hexadecimal, Inf or separators; the grid's `NUMBER` in pex-grid.js is the same text, D133), and the same with the spaces, tabs and line ends `trimws()` trims around it
- `.pex_as_number()` [L63–74]: Text read as a number only in decimal notation (PCRE on bytes on the values `as.numeric()` reads; "1e" and "0x1A" are NA), Inf and NaN only in decimal notation or as R's names ("0x1p9999" is NA), values that are not text by `as.numeric()` (D133)
- `.pex_text()` / `.pex_number()` / `.pex_flag()` / `.pex_df()` / `.pex_named_df()` [L5–212]: Coerce columns to their types (`.pex_text()` trims the distinct values only, made UTF-8 by `.pex_utf8()`, and `.pex_number()` reads text by `.pex_as_number()`, text Inf as NA, and leaves numbers as they are, for the million rows of a set of samples; `.pex_df()` builds with `list2DF()`; reads a list of columns by its section's names, NULL no column, one value or one per row; refuses two columns of one name, a column not a vector, a list with an unnamed column, 10.46, and a value neither a list nor a vector, D134; reads the columns of `.pex_optional_numbers` by `.pex_optional_number()`, but a subgroup's weight; `.pex_named_df()` reads text in a vector or one-column matrix as names, a text matrix of more columns by its columns)
- `.pex_utf8()` [L29–45]: Text as UTF-8, marked so (D135): marked latin1 converted from Windows-1252; valid UTF-8 kept; other text in the session's encoding where that is not UTF-8 and holds it, else Windows-1252, or with `guess = FALSE` its bytes left (marked UTF-8) for jsonlite to refuse
- `.pex_optional_numbers` / `.pex_optional_number()` [L102–123]: The columns of numbers whose blank means "not given" (SE, bounds, DSA range, the most cycles in a state, observed survival, budget table, calibration targets and bounds, patients' numbers; the grids refuse text there too), and such a column as numbers: text neither blank, "NA" nor a number refused with its column, section, row and the row's name; only values read as missing are looked at (D134)
- `.pex_list_rows()` [L188–199]: Rows of a section given as a list of columns: the longest column; others as long or of one value, else an error naming both (10.46)
- `.pex_rows()` [L203–203]: Rows of a data frame selected column by column, numbered from 1 (faster than `df[i, , drop = FALSE]`)
- `.pex_norm_states()` / `.pex_norm_parameters()` / `.pex_norm_tables()` [L228–309] / `.pex_norm_scenarios()` [L313–321] / `.pex_norm_correlations()` [L352–360]: Normalise sections (states keep `initial` from a list too, 10.46; scenario values kept as exact text; blank correlation rows dropped; a list of the columns `name`, `x`, `y` is the long form; each table of a list read by its exact columns `x` and `y`, else an error naming it: no such columns, two of them, one that is not a vector, no rows, lengths that differ, two tables of one name, 10.44, 10.45)
- `.pex_norm_natural_outcomes()` [L216–224]: Outcomes counted in their own units (D255): rows without a name or description dropped, a blank unit per cycle, a blank direction "fewer"
- `.pex_norm_timed_changes()` [L408–413]: the rows of *Changes at set times* of a simulation (item 258): time, input, value
- `.pex_table_cols()` [L247–247]: Column names of a table given in a list (data frame, list or matrix; NULL for anything else)
- `.pex_is_column()` [L252–255]: Whether a value can be a column: atomic, not NULL, a vector, one dimension or a matrix of one column
- `.pex_tables_as_columns()` [L261–263]: Whether tables given in a list are the long form as a list of columns (its element `name`, `x` or `y` is a column, not a table)
- `.pex_norm_observed()` [L363–369]: Observed survival rows (blank rows dropped, a blank curve is overall survival)
- `.pex_norm_parameter_groups()` [L385–388]: Parameter group rows (rows with both columns blank dropped)
- `.pex_norm_budget()` [L400–404]: Budget rows (blank rows dropped)
- `.pex_norm_price_changes()` [L580–584], `.pex_norm_budget_scenarios()` [L586–590]: price changes and scenarios of the budget table (D214)
- `.pex_norm_budget_prevalent()` [L592–596]: people already in a state at the start (D222)
- `.pex_norm_calibration_targets()` [L600–604] / `.pex_norm_calibration_parameters()` [L606–610]: Calibration rows (blank rows dropped; D101)
- `.pex_norm_patient_data()` [L612–615]: Patient data rows of a simulation (blank rows dropped)
- `.pex_norm_samples()` [L371–378]: Rows of the sets of samples (blank rows dropped, looked for only when a row has no set; D127)
- `.pex_norm_dirichlet()` [L380–383]: Rows of the Dirichlet groups (blank rows dropped; D183)
- `.pex_norm_subgroups()` [L323–336] / `.pex_norm_subgroup_values()` [L342–350]: Subgroup rows (blank rows dropped; a weight given as text that is not a number becomes NaN, given once or in a text matrix too; values kept as exact text, as scenarios)
- `.pex_blank_weight()` [L339–339]: weights left blank (NA, not NaN)
- `.pex_expand()` [L618–638]: Expand matrix sections to every strategy x state combination
- `.pex_as_model()` [L640–777]: Normalise a list into a valid-shaped `pex_model` (used by the app and JSON); refuses in its own words a version that is not one number, a type, name or description that is not a vector, and settings that `pex_settings()`/`pex_analysis_settings()` refuse (given as values, `quote = TRUE`; messages start "The model's settings: ", D134)
- `.pex_norm_present()` [L422–426], `.pex_norm_sealed()` [L417–420]: the parts present and sealed (items 218, 236)
- `.pex_norm_constraints()` [L390–393]: The PSA constraints' rows normalised; rows with neither limit dropped (D351)
- `.pex_norm_expected()` [L395–398]: The expected results' rows normalised; empty rows dropped (D353)
- `.pex_norm_review_notes()` [L448–453]: The review notes' rows normalised; a note is open unless its status is resolved
- `.pex_norm_dossier()` [L428–432]: The dossier section normalised (D402)
- `.pex_norm_cell_links()` [L440–446]: The links of parameters to cells of a workbook normalised (D403)
- `.pex_norm_front()` [L434–438]: The front section (a tree in front of a Markov model) normalised

**`R/pex_model_checks_f.R`** — The checks of a model's sections, formulas and structure
- `.pex_check_natural_outcomes()` [L347–370]: Their checks: names as cost categories have, none of a cost category or another value, known units and directions; a simulation's are not used (warning)
- `.pex_checks_df()` / `.pex_new_log()` / `.pex_log_df()` / `.pex_q()` [L5–28]: Check log helpers
- `.pex_signed_parameters()` [L382–458]: Parameters used, directly or through calculations (and a simulation's items and the reactions that set them), inside `exp()` or in an argument of `.pex_signed_args`, `.pex_des_signed_args`, `.pex_draw_tte_signed` or `qtimecov()`'s "any" parameters, exempt from the warning about normal parameters below 0; calls matched against the sandbox's functions (the web version has no WARDEN `waning_hr()`), then WARDEN's templates, then stats', MASS's and flexsurv's by name (D67, D70, D74, D129, 10.45)
- `.pex_check_names()` / `.pex_check_identifiers()` / `.pex_check_settings()` / `.pex_check_states()` / `.pex_check_strategies()` / `.pex_check_categories()` / `.pex_check_parameters()` [L30–626]: Section checks (errors and warnings; a normal distribution with more than 0.1% below 0 for a value above 0 warns, D67, except parameters where negative values are valid)
- `.pex_reserved_categories()` [L322–324]: The names a cost category cannot have (`utility`, `qaly`; a decision tree's also `probability`, `ly`; D119), for the checks and the cost categories grid
- `.pex_check_correlations()` [L830–908]: Correlation rows (two different uncertain parameters, -1 < r < 1, kind normal or rank (D208), each pair once), then each linked group positive definite (Cholesky); `.pex_correlation_matrix()` (rank correlations as 2 sin(pi rho / 6), D208) [L3705–3723] builds the matrix in parameter order; a parameter drawn from samples is refused (D127)
- `.pex_check_constraints()` [L985–1018]: constraints between parameters: two different parameters of the model, none from sets of samples, kept by the base case (item 123)
- `.pex_check_present()` [L920–958]: warnings of the Present page's design (kinds, parameters, ranges, buttons)
- `.pex_check_dirichlet()` [L635–699]: The Dirichlet groups, from `.pex_check_parameters()` (D183): a dirichlet parameter needs a row; blank, unknown or repeated rows and counts not above 0 are errors, rows of other distributions warnings; a group needs two or more parameters whose values add up to 1 (within 0.001), and a value far from its count's share warns
- `.pex_dirichlet_groups()` [L709–724]: The usable Dirichlet groups (name, parameters, their columns, values, counts, alpha = value share x total count), used by the checks, the PSA, the ranges and the engine (D183)
- `.pex_check_samples()` [L732–825]: The sets of samples, from `.pex_check_parameters()` (D127): a samples parameter needs samples; one error per kind of bad row ("Samples row k (and n more rows)"), then a parameter in one set only and one value for each sample of its set; warnings of samples the PSA does not use and of a value outside its samples' range; sets and parameters numbered, each row looked at only to find a problem (a set can have a million rows)
- `.pex_compile()` [L1049–1147]: Parse every formula once (`age_expr`: the age at the start, parameters only, D225)
- `.pex_age_where` [L1149]: its label
- `.pex_calc_order()` [L1295–1314] orders calculations (cycle detection)
- `.pex_calc_depends()` [L1189–1196]: Calculations that depend on given variables, directly or through other calculations
- `.pex_state_time_use()` [L1201–1216]: states whose transitions or values, and entry values that, use the time in a state
- `.pex_tracked_states()` [L1223–1229]: cycles tracked per state (1 if untracked, else `max_cycle_in_state` capped at the horizon)
- `.pex_check_psm()` [L1233–1263]: partitioned survival structure (exactly one dead state, alive states, one-off values only on the dead state, no time in state; D62)
- `.pex_check_state_time()` [L1265–1292]: entry values cannot use the time in a state, nor any formula with transitions as yearly rates (D186), a limit on an untracked state warns (D54)
- `.pex_check_tables()` / `.pex_check_links()` [L1316–1363]: Cross-section checks (the names in transitions or curves)
- `.pex_check_transition_links()` [L1367–1403]: transitions
- `.pex_rates_model()` [L1406–1408]: a Markov model with transitions as yearly rates (D186)
- `.pex_floor_text()` [L1412–1417] / `.pex_floor_sentence()` [L1418–1431]: the general population's risk of death as the lowest in the report's settings and the methods (D225)
- `.pex_norms_text()` [L1449–1454] / `.pex_norms_sentence()` [L1455–1463]: the same for utilities that fall with age (D226)
- `.pex_check_rates()` [L1468–1480]: with rates, the move to itself is C, no other move is
- `.pex_competing_ways()` [L1485–1499]: the sorted ways that each `competing_prob()` call of a formula names
- `.pex_check_competing_ways()` [L1506–1519]: warn of a strategy's moves out of a state whose `competing_prob()` calls name different sets of ways (D179)
- `.pex_check_curve_links()` [L1523–1550]: one curve per alive state and strategy, none on the dead state
- `.pex_check_initial_shares()` [L1556–1590]: starting shares of strategies (unknown names, duplicates, one complement, no time variables directly or through calculations; not used by PSM or DES: warning)
- `.pex_check_start_values()` [L1596–1609]: values at the start (no time variables; DES: not used, warning; D98)
- `.pex_uses_time()` [L1614–1624]: which parsed formulas use cycle, time, cycle_in_state or time_in_state, directly or through calculations
- `.pex_check_structure()` [L1626–1683]; `.pex_check_unused()` [L1690–1707]: parameters, calculations and tables that no formula of the model's type uses, directly or through calculations (scenario and subgroup formulas count for their calculation), one warning per section, only without errors (D67)
- `.pex_used_names()` [L1713–1738] / `.pex_used_parameters()` [L1743–1751]: names the formulas use, through calculations; the parameters that can change a cohort model's results (item 125)
- `.pex_check_expected()` [L960–983]: `pex_validate()`'s checks of the expected results: a known strategy and outcome, a number, no repeats (D353)
- `.pex_correlation_matrix()` [L1023–1041]: The correlation matrix of the parameters in `correlations`, in the order of the parameters table, or NULL without correlations
- `.pex_formula_where()` [L1043–1043]: Where a formula is, for messages: its section and row
- `.pex_parse_shares()` [L1156–1185]: The cohort's shares at the start (D393) from their text, "key: share" pairs separated by ";", each share a formula of the parameters `par` (with the tables `tbl` and the model's functions `defs`): ..
- `.pex_shares_sentence()` [L1435–1445]: How the groups of a general population's table with a second key were mixed (D393), for the methods

**`R/pex_validate_f.R`** — Checks of scenarios, subgroups and budgets; `pex_validate()`, `pex_checklist()`, printing
- `pex_thresholds()` [L1317–1328] *(exported)*: Thresholds per QALY by country with notes and sources (D273)
- `.pex_add_state()` [L1334–1344] / `.pex_set_transition()` [L1346–1360]: the edits of the model drawn with the mouse: a state through the states grid's path, a transition's formula in some strategies (D312)
- `.pex_scenario_changes()` [L7–104]: One row per scenario change with its kind, value, horizon in cycles, problem and rounding note
- `.pex_check_scenarios()` [L108–113] logs problems as warnings; `.pex_horizon_problem()` [L117–129] and `.pex_horizon_note()` [L133–141]: a scenario's or subgroup's time horizon that cannot be used, and the note of its rounding to whole cycles
- `.pex_input_value_problem()` [L148–163]: The problem with a scenario's or a subgroup's value of a parameter or calculation (blank, not a number, a formula outside the whitelist)
- `.pex_subgroup_changes()` [L174–280]: Subgroup problems (names, weights; duplicates by `duplicated()`), one row per subgroup value with its kind, number, horizon in cycles, problem and rounding note (`time_horizon` a setting in models with cycles, D220), subgroups that change nothing, weights (equal when all blank, else scaled to 1)
- `.pex_check_subgroups()` [L284–297]: Logs the subgroup problems and unchanged subgroups as warnings (D87)
- `.pex_observed()` [L304–343]: Observed survival rows with the curve column each is for (`q`, as in `.pex_survival_curves()`) and why a row cannot be used (`problem`); shared by the checks, the plot and the comparison (D68)
- `.pex_check_observed()` [L373–375]: One warning per observed-survival problem, naming its rows as ranges (rows are left out, not errors)
- `.pex_row_groups()` [L348–359]: A section's row problems grouped by problem, with the rows as ranges (also the error of `pex_budget_impact()`)
- `.pex_warn_rows()` [L365–371]: one warning per group, ending with what happens to the rows (observed survival, parameter groups, budget)
- `.pex_parameter_groups()` [L383–436]: Usable parameter groups (named list of parameters with a distribution, 2 to 4) with per-row and per-group problems
- `.pex_check_parameter_groups()` [L438–444]: Warnings about unusable parameter group rows and groups (left out, not errors)
- `.pex_budget()` [L448–452]: Problem of each budget row (year, strategy, people in each mix, a second row for a year and strategy)
- `.pex_budget_too_long()` [L567–576]: a budget longer than the time horizon
- `.pex_check_budget()` [L578–597]: warnings about both (the budget impact waits until they are fixed; D72)
- `.pex_budget_row_problems()` [L457–471]: each row's problem (year, strategy, people, a repeated year and strategy within its group)
- `.pex_budget_scenario_rows()` [L485–499]: scenario rows with their problems (a missing or reserved name, a year after the table's last)
- `.pex_price_change_rows()` [L534–559]: price changes with their problems (strategy, cost category or outcome, year, multiplier, a repeated row; D214)
- `.pex_budget_people_problem()` [L475–480]: why a number of people with one mix cannot be used
- `.pex_budget_prevalent_rows()` [L504–531]: people already in a state with their problems (not Markov, strategy, state or a state of death, people, a repeated pair; D222)
- `.pex_run_diagnostics()` [L599–687] / `.pex_check_and_run()` [L712–738] (also returns the run's own checks, `run_checks`) / `.pex_join_checks()` [L741–744]: Run-time checks (row sums, cohort still alive, curves lowered to a later curve; D67: a dead state with a utility or cost per cycle, a state not dead with utility 0 that people are in after the start, a state no one is ever in, strategies with the same totals, each named once for its strategies)
- `.pex_warn_same_strategies()` [L691–708]: Warns once per group of strategies whose base-case costs, QALYs and life years (discounted and not) agree
- `pex_validate()` [L785–788] *(exported)*: All checks as a `pex_checks` data frame
- `pex_checklist()` [L827–971] *(exported)*: The tasks a model needs before its results are used (name, strategies, parameters' sources and distributions, utilities, costs, errors, warnings, observed data for survival curves), each done/to do/check with message and app step; takes the caller's checks (D79)
- `.pex_assert_model()` [L973–977]: Class check (used by `.pex_read_model()` and `.pex_server()`)
- `.pex_read_model()` [L982–988]: Every exported function that takes a model reads it with this: class check, `.pex_warn_unknown()`, then `.pex_as_model()` (a normalised model comes back identical; D71)
- `.pex_without_excluded()` [L993–1015]: the model an analysis runs, without the strategies left out and their rows (item 126)
- `.pex_warn_unknown()` [L1020–1075]: One warning (class `pex_unknown_names`, with `$names`) about elements, settings and columns that are not part of a model (with the columns other than `x` and `y` of tables given in a list, or the other columns of tables given as a list of columns, and the columns of a section given as a matrix, or its columns without names, but for text in one column of a section given by names, 10.47); also used by `pex_model()` and `pex_from_json()`
- `.pex_same_results()` [L1082–1094]: Two models that differ at most in their observed survival, parameter groups and budget table (used by `pex_report()` and the app's analysis versions)
- `.pex_stop_on_errors()` / `.pex_stop_on_problems()` [L1096–1107]: Stop with the first ten problems
- `.pex_warnings_note` [L1205]: the line on reading warnings in the light of the model (D67), shown with any warning in the app's Check step, the report and the printed checks
- `print.pex_model()` [L1112–1201] / `print.pex_checks()` [L1209–1227] / `print.pex_checklist()` [L1230–1245]: print methods (the model counts its observed survival points and budget years; checks without their severity, section or message columns print as a data frame; the checklist groups tasks to do, to check and done)

**`R/pex_life_table_f.R`** — Life tables of countries, UN World Population Prospects 2024, 2023 (D191)
- `.pex_data_cache` [L5]: environment holding the data files read
- `.pex_data()` [L11–28]: reads a data file of `inst/pexeasy` once (the folder of option `pexeasy.data` on the web); a missing file stops, naming `what`
- `.pex_life_tables()` [L30]: `.pex_data("life_tables.rds", "life tables")`
- `.pex_life_table_choices()` [L33–37]: the app's select (codes named by country; none if missing)
- `.pex_life_table_column()` [L40–53]: column of a country given by code or name, any case
- `pex_life_table()` [L114–138] *(exported)*: data frame `age`, `q` (yearly probability of death) from `start_age` to 100 for men, women or both (survivors' mix from `male_share` at `start_age`)
- `.pex_delete_cause()` [L142–160]: A cause-deleted life table: each hazard times one less the cause's share (D286)
- `pex_general_qalys()` [L221–252] *(exported)*: the general population's expected QALYs from `age` (men and women followed to 150 with the table's q, years lived per year of age times the utility, discounted at the start, middle or end of each year; D223); `.pex_general_utility()` [L256–303]: the utilities by age for men and women (a source of `pex_utility_norms()` (D226), one number, one column or one per sex; steps from each row's age)
- `pex_life_table_countries()` [L164–164] *(exported)*: `iso3`, `country`
- `pex_add_life_table()` [L168–185] *(exported)*: adds or replaces the model's lookup table `name`
- `.pex_gompertz_from_life_table()` [L195–217]: Gompertz curve fitted to a life table (shape by survivor-weighted least squares on log hazards, level keeping the years lived to 100; NULL if the hazard does not grow), with shares alive by table and curve (D192)

**`R/pex_survival_fit_f.R`** — Survival curves from fitted models (D74) and from published parameters (D121)
- Constants [L9–103]: flexsurv's distributions and their survival helpers (`.pex_fit_helpers`), curve labels (`.pex_fit_labels`), other software's names (`.pex_software_labels`) and parametrisations (`.pex_curve_software`: for survreg and Stata's two metrics, each distribution's helper, estimates, survival in their terms and the signed permutation to flexsurv's scale; D204) with `.pex_software_names()` [L70–80] (survreg's and Stata's names of the estimates, such as `(Intercept)`, `Log(scale)`, `_cons`, `/ln_p`), the supported fits and cure models in words (`.pex_fit_supported`, `.pex_fit_supported_cure`), flexsurvcure's links (`.pex_cure_links`: name prefix, scale, inverse as text and as a function, the link as a function; D110, D111, D121)
- `pex_survival_fit()` [L270–449] *(exported)*: Reads a flexsurv fit or a flexsurvcure cure model (helper, estimates, `cov`, covariates, knots, link, mixture, statistics) and hands it to `.pex_fit_curve()`; reads the fit's elements only (no flexsurv call), refuses fits it does not recognise, warns about background hazards (`curve$relative`) and, but for the identity link, about a cure fraction below 1e-4 (D111); warns of a spline whose survival rises in any covariate pattern (D112); identity-link cure fractions warn through `.pex_fit_curve()` (D122); `standardize`: the mean curve of a data set's people (`.pex_standard_patterns()`, `.pex_standard_curve()`, D219)
- `pex_survival_curve()` [L591–834] *(exported)*: A curve from a distribution (helper or flexsurv name) and its named parameters (with `software`, survreg's or Stata's estimates, checked by their own names, `cov` and `se` too, then converted exactly; the result keeps `software` and `reported`; D204), with a spline's knots, a cure model's `theta` and link, the unit, the clock and an optional covariance on flexsurv's scale (named in any order or unnamed; checked as `pex_set_covariance()` checks); fixed parameters without it, unless `se` gives standard errors (independent draws, with a warning; D143); built by `.pex_fit_curve()` with `curve$source = "parameters"`; refuses a spline's gamma1 of 0 or below and warns of one whose survival rises (D121)
- `.pex_fit_label()` [L838–846]: "Weibull", "mixture cure, Weibull" or "non-mixture cure, Weibull"; with knots, ", 2 internal knots" (D112)
- `.pex_cure_link_ok()` [L851–863]: The cure fraction's transforms in the fit's `dlist` are those of its link (D110)
- `.pex_check_curve_args()` [L867–885]: Checks of `name`, `unit` and `clock`, shared with `pex_fit_survival()` and `pex_survival_curve()`
- `.pex_standard_refuse()` [L904–910]: Refuses a standardised curve whose combinations of covariates make formulas longer than `.pex_max_formula_chars` (D219)
- `.pex_standard_patterns()` [L918–957]: The people of `standardize` for each row of `newdata` (its covariates set for everyone), as their different combinations of covariates with counts; refuses a fit without covariates, missing columns or values, and more combinations than `.pex_max_standard_patterns` (D219)
- `.pex_standard_curve()` [L965–1014]: Each standardised curve's formulas: survival the count-weighted mean of its combinations' curves, probability 1 - S(t + h) / S(t) of that mean (denominator at least 1e-300), a cure model's cure fraction the mean (estimate without interval); `curve$standardized`; refuses formulas over the length limit (D219)
- `.pex_fit_curve()` [L1016–1187]: A curve's estimates as parameters (lognormal for log-scale estimates, normal otherwise, fixed if fixed in the fit), correlations from the covariance, `surv_`/`tp_` formulas per covariate pattern in the given unit and clock (a cure model's mixture or non-mixture survival, probability and `cure_fraction`), and the fit's statistics; a cure model's `cure_fraction` element, each pattern's value with its 95% interval (delta on the link scale); class `pex_survival_fit`; a spline's `curve$knots`; the identity link's warnings (`.pex_warn_identity_cure()`, D122)
- `.pex_warn_identity_cure()` [L1197–1245]: Warnings of identity-link cure fractions from each row's value and PSA standard deviation (D122): below 0 or above 1 (not a survival curve), exactly 0 or 1 with a standard error (a bound where flexsurvcure stops), and draws outside 0 to 1 in more than 0.1% of samples; rows named when there are several
- `.pex_fit_patterns()` [L1253–1357]: Covariate patterns (`newdata`, or every combination of factor levels) and their design rows as flexsurv's `form.model.matrix()` builds them, with each coefficient's parameter and column, checked against the fit's coefficient names and `mx`; covariates or `newdata` columns named `survival`, `probability` or `cure_fraction` refused in every fit, and `estimate`, `lower` or `upper` in a cure model (`cure_model`)
- `.pex_fit_parameter_text()` [L1363–1373]: A parameter with its covariates' effects (`scale * exp(b1 + b2 * x)` on the log scale, `mu + b1` otherwise)
- `.pex_fit_data_text()` [L1376–1384]: "686 people, 299 events"
- `print.pex_survival_fit()` [L1387–1458]: Print method ("fitted in" or, for a curve from parameters, "parameters in" the unit; relative survival, standardised curves' number of people, data, log-likelihood, AIC, BIC, parameters, number of correlations, formulas per pattern with each cure fraction's value and 95% interval, left out when it has no width)
- `pex_km_tail()` [L1546–1744] *(exported)*: A Kaplan-Meier curve with a parametric tail (D184; `fit = "after"`: the distribution fitted again by `pex_fit_survival()` to the people at risk at `at`, in the time since `at`, parameters `<name>_tail_...`, D236): the Kaplan-Meier curve of each group as a lookup table up to `at`, the formulas `ifelse()`/`lookup()` around the fit's own (Markov: the table, the fit's `tp_*()` from `at` on, both in the crossing cycle); curves from `pex_fit_survival()` (their data) or one curve with `data`; refuses `at` beyond follow-up, a curve at 0, relative survival
- `pex_add_survival_fit()` [L1851–1891] *(exported)*: Add a curve's parameters (same names replaced in place), correlations (pairs among them replaced) and the Kaplan-Meier tables of `pex_km_tail()` (same names replaced; parameter or calculation names refused); refuses names of calculations or tables
- `pex_combine_relative()` [L1783–1812] *(exported)*: a relative survival curve's formulas combined with a life table of the model: survival times `surv_from_tp(g)`, probabilities 1 - (1 - p)(1 - g), g the cycle's probability of death at age + time (L43)

**`R/pex_fit_survival_f.R`** — Survival curves fitted to data (D75; cure models D111; splines D112)
- Constants [L11–31]: the distributions' parameters, log scales and location parameter (`.pex_mle_dists`, in the order of the results), the fits that start each (`.pex_mle_starts`) and an order that respects them (`.pex_mle_fit_order`)
- Constants [L37–39]: the spline names (`.pex_spline_fits`: `spline`, `spline_odds`, `spline_normal` with 1 to 5 knots) and the standard fit that starts each scale (`.pex_spline_sources`)
- `.pex_mle_shape` [L55–56] / `.pex_shape_start_factor` [L64–67]: the parameter `on_shape` acts on per distribution, and how effects on the shape carry over between starting fits (E19)
- `.pex_cure_logit()` [L73–82]: a cure fraction's logit from its linear predictor on its link's scale (E16)
- `.pex_interval_loglik()` [L90–110]: interval-censored people's log-likelihood, log(S(lower) - S(upper)), with cure (E21)
- `.pex_fit_values()` [L116–138]: positions and estimation-scale values of `fixed` or `start` (E24)
- `.pex_log1pexp()` [L141–141]: log(1 + exp(x)) without overflow
- `.pex_gengamma_logf()` [L151–170] / `.pex_gengamma_logS()` [L179–201]: Generalised gamma log density and log survival, exact near Q = 0 (Stirling series of the constant, series of k(e^x - 1 - x), and a second-order series of log S for |Q| < 1e-5)
- `.pex_mle_default` [L33–33]: the distributions fitted when none are named (all but the generalised F, item 141)
- `.pex_mle_logfs` [L209–271]: Each distribution's log density at the events and log survival at the rows asked for (one source for the standard and cure likelihoods)
- `.pex_cure_loglik()` [L283–295]: The standard, mixture or non-mixture cure log-likelihood from them, theta = plogis(eta), in logs without overflow
- `.pex_person_loglik()` [L301–341] / `.pex_entry_logS()` [L346–357] / `.pex_sandwich()` [L364–378]: each person's contribution, the log survival at entry and the robust covariance of weighted and left-truncated fits (item 122)
- `.pex_spline_basis()` [L410–427]: The basis of a Royston-Parmar spline of log time and its derivative (B: 1, x, v_j(x); D: 0, 1, v_j'(x)), so that s = B gamma and s' = D gamma
- `.pex_spline_nll()` [L442–544]: A spline's negative log-likelihood on the hazard, odds or normal scale with its exact gradient and Hessian (functions of the gammas and the groups' coefficients on gamma0); infinite where s' is not above 0 at an event
- `.pex_spline_rise()` [L551–564]: The two knots around the first interval where a spline's s' falls below 0 (exact from three values per interval, s' being quadratic there), or NULL
- `.pex_num_gradient()` [L567–573]: Central-difference gradient (for BFGS)
- `.pex_num_derivatives()` [L590–622]: Gradient and Hessian with fourth-order stencils (five-point, Richardson off the axes) over steps of 0.03 / sqrt(curvature) per axis, rescaled until settled; NULL where a curvature is not positive
- `.pex_mle()` [L635–681]: BFGS, then Newton steps with a final polishing step; converged when the Hessian is positive definite and the decrement is below 1e-8; covariance = inverse Hessian; optional exact gradient and Hessian, and BFGS `parscale`
- `.pex_kaplan_meier()` [L685–698]: Kaplan-Meier estimate at the event times, as `survfit()`
- `.pex_risk_sets()` [L703–708]: weighted numbers at risk (from each entry time) and of events at given times (item 122)
- `.pex_data_hazard()` [L716–738]: The data's hazard, events over time at risk in intervals with equal numbers of events (floor(E / 10) intervals, from 1 to 10; D78)
- `.pex_smooth_hazard()` [L746–767]: The data's hazard smoothed with the Epanechnikov kernel (Ramlau-Hansen) at given times, boundary kernels near 0 and the last time, default bandwidth 0.25 × last time × (8 / E)^(1/5) (D216)
- `.pex_boundary_kernel()` [L773–779]: Mueller and Wang's boundary kernel of the Epanechnikov kernel for points q bandwidths from a boundary (D216)
- `pex_fit_survival()` [L1132–1947] *(exported)*: Checks the data, fits each distribution (group on the location parameter; its labels made UTF-8 by `.pex_utf8()`, D135) and returns the converged curves as `pex_survival_fit` objects (class `pex_survival_fits`, with the table of fits and the data); `cure`: mixture or non-mixture cure models, logistic link, group also on the cure fraction, flexsurvcure's order of parameters; a fit whose best values have a cure fraction below 1e-4 is not converged (decided at the end; a `pex_cure_floor` condition stops it early below 1e-8); group columns named as formulas, or in a cure model `estimate`/`lower`/`upper`, refused; splines (`.pex_spline_fits`): flexsurvspline's knots, group on gamma0, the exact likelihood, a rising curve or coinciding knots listed as not converged; no cure model with splines (`standardize = TRUE`: each group's curve the mean over the data's covariate combinations, `.pex_standard_curve()`, L42)
- `.pex_covariate_design()` [L1996–2059]: Design of a fit's covariates: columns, means for centring and the formulas' values (D300)
- `.pex_external_survival()` [L1952–1990]: Checks a fit's external survival and gives each row's group and time (D301)
- `.pex_relative_loglik()` [L385–403]: Log-likelihood of a relative survival fit, standard or cure, with each event's background hazard (D302)
- `.pex_cure_floor_note()` [L2063–2070]: The note of a cure fit whose best values have cure fractions below 1e-4, with the groups
- `.pex_polyweibull_start()` [L2086–2094] / `.pex_polyweibull_starts()` [L2099–2107]: a poly-Weibull's start from a Weibull's shape split in two, each half the cumulative hazard at the median time; the further splits a poly-Weibull fit tries (item 209)
- `.pex_mle_start()` [L2109–2194]: Starting values from the nested fits (closed-form exponential, Weibull to lognormal, lognormal to log-logistic, the best of Weibull, lognormal and gamma for the generalised gamma), with moment fallbacks; for cure fits, the source's cure part, or each group's Kaplan-Meier tail (logits, clamped to 0.05 to 0.95)
- `.pex_spline_start()` [L2208–2229]: A spline's start from its scale's fit with no knot (Weibull, log-logistic, lognormal), the other coefficients 0; fallbacks from the exponential's closed form or the log times' mean and standard deviation

**`R/pex_multistate_f.R`** — Multi-state fits (item 138; D350)
- `pex_fit_multistate()` [L70–166] *(exported)*: every move of mstate-style long data fitted with `pex_fit_survival()`, clock reset (time in state) or forward (delayed entry); states named by `states`
- `.pex_ms_symbol()` [L170–174]: a state's name as part of a curve's name
- `.pex_ms_best()` [L177–183]: each move's converged distribution of lowest AIC
- `print.pex_multistate_fits()` [L186–206] / `plot.pex_multistate_fits()` [L209–217]: the moves with their best curves; one move's fits
- `pex_multistate_model()` [L269–370] *(exported)*: the Markov cohort model of the fitted moves (competing exits via `competing_prob()`, utility 1, curves' parameters added)
- `pex_aalen_johansen()` [L445–474] / `pex_check_multistate()` [L509–541] / `plot.pex_multistate_check()` [L545–567] / `pex_cumulative_incidence()` [L571–605] *(exported)*: the data's state occupancy, a model checked against it, each way out's cumulative incidence (item 169); `.pex_aj()` [L478–505]

**`R/pex_survival_custom_f.R`** — Survival distributions of one's own (item 210; D364)
- `pex_survival_distribution()` [L59–136] *(exported)* / `print.pex_survival_distribution()` [L139–150]: a distribution from its cumulative hazard formula of t, its hazard by `D()` or numerically, checked by the formula sandbox
- `.pex_deparse_one()` [L153–153]: an expression as one line of text
- `.pex_custom_values()` [L158–182]: H and h at times, parameters per person
- `.pex_custom_logfs()` [L186–193] / `.pex_custom_start()` [L197–199] / `.pex_custom_list()` [L203–219]: log f and log S for the fitter; starting values; the `custom` argument checked
- `.pex_custom_formulas()` [L226–238]: survival exp(-H(t)) and probability 1 - exp(H(t) - H(t + h)) with the model's time and each pattern's parameters

**`R/pex_mcmc_f.R`** — MCMC tools (items 147, 216; D364)
- `.pex_metropolis()` [L17–59]: adaptive random-walk Metropolis chains (proposals from the fit's covariance, Robbins-Monro scale to 0.25 acceptance during the burn-in)
- `.pex_rhat()` [L64–75] / `.pex_ess()` [L81–107]: split R-hat; effective sample size by Geyer's initial positive sequence
- `pex_mcmc_diagnostics()` [L136–154] *(exported)*: R-hat and ESS of a Bayesian curve, an MCMC calibration or an array of chains
- `.pex_bayes_settings()` [L158–198] / `.pex_bayes_fit()` [L205–229]: `bayes` checked and completed; a fit's posterior with normal priors, DIC

**`R/pex_competing_fit_f.R`** — Competing risks mixture models (item 226; D364)
- `pex_fit_competing()` [L71–241] *(exported)*: Larson and Dinse's mixture: shares by multinomial logit, a distribution per cause; formulas of each cause's probability in a cycle, cumulative incidence and overall survival
- `.pex_mvrnorm_draws()` [L244–248] / `.pex_cif_observed()` [L254–263]: normal draws by the eigen root; the data's cumulative incidence (Aalen-Johansen)
- `print.pex_competing_fit()` [L266–281] / `plot.pex_competing_fit()` [L284–312]: shares and parameters; data's and fitted cumulative incidences

**`R/pex_copula_f.R`** — Copulas other than the Gaussian (item 227; D366)
- `.pex_frank_tau()` [L17–22] / `.pex_copula_theta()` [L26–34]: Kendall's tau of a Frank copula (Debye function); each Archimedean copula's parameter from tau
- `.pex_archimedean_groups()` [L39–65] / `.pex_archimedean_problems()` [L69–95]: parameters linked by Archimedean pairs as groups (one kind, one tau); what makes them impossible
- `.pex_archimedean_uniforms()` [L99–149]: a group's PSA uniforms made the copula's by Marshall-Olkin frailties (gamma, positive stable, logarithmic), a negative Frank pair by its conditional inverse
- `pex_fit_copula()` [L181–241] *(exported)*: Gaussian, t, Clayton, Gumbel and Frank copulas fitted to two variables by Kendall's tau, ranked by pseudo-likelihood AIC

**`R/pex_inputs_tools_f.R`** — Tables with several value columns and distributions made of others (items 225, 231; D366)
- `pex_add_wide_table()` [L27–58] *(exported)*: one lookup table per value column, named `<name>_<column>`
- `pex_add_combined_distribution()` [L95–186] *(exported)*: a mixture, sum, splice or compound of distributions drawn into a parameter's set of samples

**`R/pex_regression_f.R`** — Regressions fitted to data, statistics and tests of a table (items 214, 228; D368)
- `.pex_regression_calls` [L5–5]: the functions a regression's formula given as text may use
- `.pex_regression_formula()` [L7–31]: reads and checks a regression's formula (text through a whitelist)
- `pex_fit_regression()` [L70–138] *(exported)* / `print.pex_regression()` [L141–151]: linear, logistic or Poisson regression by glm(), with exposure and weights
- `.pex_regression_table()` [L156–172]: coefficients with SEs, 95% intervals, p-values and odds or rate ratios
- `pex_add_regression()` [L211–315] *(exported)*: coefficients as correlated normal parameters, the profile as fixed parameters or formulas, the linear predictor and prediction as calculations
- `pex_describe_data()` [L337–365] *(exported)*: each column's summary and the correlations of the columns of numbers
- `pex_test_data()` [L400–493] *(exported)*: a standard test of one or two columns, chosen from their types with "auto"

**`R/pex_app_data_f.R`** — The app's panel for a table of data (items 214, 228; D368)
- `.pex_data_tests` [L5–11]: the tests the panel offers
- `.pex_data_panel()` [L13–61]: upload or paste, summary, correlations, a test, a regression added to the model
- `.pex_data_server()` [L63–196]: reads the table, runs the test, fits and adds the regression

**`R/pex_profile_f.R`** — Where a model spends its run time (item 242; D369)
- `pex_profile()` [L33–80] *(exported)* / `print.pex_profile()` [L92–116]: each formula's evaluations, calls and share of the base case's time, the rest, and a PSA's time projected to 1,000 samples
- `.pex_memory_mb()` [L84–89]: R's memory in use and the most in use since the last reset, in MB, from gc(), which `reset` resets

**`R/pex_join_f.R`** — Two simulations joined into one (item 223; D369)
- `pex_join_simulations()` [L41–157] *(exported)*: names prefixed and formulas rewritten, sections bound, shared names kept, the product of two ongoing utilities as qaly_joint

**`R/pex_tree_voi_f.R`** — The value of knowing a chance node's outcome (item 217; D367)
- `pex_tree_node_voi()` [L49–110] *(exported)* / `print.pex_tree_voi()` [L113–123]: each outcome made certain in every strategy; the mean of the best net benefit given each outcome less the best expected net benefit

**`R/pex_fit_diagnostics_f.R`** — Diagnostics of fitted survival curves (items 119, 134; D349)
- `pex_fit_estimates()` [L32–58] *(exported)*: each curve's parameters with confidence intervals, on the log scale for positive ones
- `.pex_fit_curve_list()` [L62–72]: the curves of a fit, or one curve, as a named list
- `pex_fit_residuals()` [L102–150] *(exported)*: Cox-Snell residual of each person under each curve (no covariates or background mortality)
- `.pex_nelson_aalen()` [L154–167]: Nelson-Aalen cumulative hazard at the event times
- `.pex_plot_fit_residuals()` [L172–202]: plot type "residuals": each curve's residuals' cumulative hazard against the line of equality
- `.pex_plot_fit_hazard_ratio()` [L208–273]: plot type "hazard_ratio": each group against the first, with the data's ratio in three intervals

**`R/pex_voi_f.R`** — Nested EVPPI, regression checks, individualised care (item 127; D352)
- `pex_evppi_nested()` [L39–113] *(exported)*: EVPPI by nested Monte Carlo (outer draws of the chosen parameters, inner of the others)
- `pex_psa_subset()` [L351–387] / `pex_psa_values()` [L391–412] *(exported)*: part of a PSA, and the samples of an output (item 178)
- `pex_evppi_variance()` [L444–488] *(exported)*: the expected fall in an output's variance from learning inputs (item 172)
- `pex_metamodel()` [L517–543] / `plot.pex_metamodel()` [L547–574] *(exported)*: net benefit against one or two inputs from the PSA's regressions (item 174)
- `pex_voi_check()` [L145–199] / `plot.pex_voi_check()` [L202–227] *(exported)*: the EVPPI's or EVSI's regression: fitted values, residuals, R2, plots
- `pex_evic()` [L253–297] / `print.pex_evic()` [L300–315] *(exported)*: expected value of individualised care across subgroups (Basu and Meltzer)

**`R/pex_cohort_tools_f.R`** — Horizons and footprints (items 187, 191; D362)
- `pex_lifetime_horizon()` [L35–108] *(exported)*: the horizon at which the share alive falls below a threshold in every strategy (a stopping rule); `set = TRUE` writes it
- `pex_carbon_footprint()` [L133–171] *(exported)*: emissions from the costs by emission factors per cost category, with the difference from the comparator


**`R/pex_custom_f.R`** — Charts, text and results of one's own (items 201-203; D363)
- `pex_chart_data()` [L23–54] *(exported)*: tables of results to draw: each cycle, the trace, the totals, a PSA's samples
- `pex_chart()` [L76–141] *(exported)*: any variable against another as lines, points or bars, with readouts
- `.pex_template_value()` [L147–180]: the value a placeholder names
- `pex_fill_template()` [L205–226] *(exported)*: text with placeholders filled with the results
- `pex_precompute()` [L251–296] *(exported)*: results at every combination of chosen values, as a table, CSV or web page
- `.pex_precomputed_html()` [L300–333]: the web page of precomputed results, a section per value of the first parameter, no scripts


**`R/pex_cycles_f.R`** — Cycles that change length (item 137; D353)
- `.pex_varying_cycles()` [L4–7] / `.pex_cycle_times()` [L13–28] / `.pex_varying_times()` [L32–32] / `.pex_horizon_years()` [L35–37] / `.pex_cycles_for_years()` [L41–51]: whether the cycles change length; the boundaries (exact at changes; (0:N)h otherwise); the horizon; cycles for a horizon in years
- `.pex_check_cycle_changes()` [L58–103] / `.pex_check_cycle_values()` [L109–142]: errors (boundaries, Simpson, types) and warnings (probabilities and costs per cycle that ignore the length)

**`R/pex_expected_f.R`** — Results a model is expected to give (item 128; D353)
- `.pex_expected_outcomes()` [L6–9] / `.pex_expected_value()` [L12–29]: the outcomes a row can name; a result's value
- `pex_check_expected()` [L65–90] / `pex_set_expected()` [L94–118] / `print.pex_expected()` [L121–134] *(exported)*: check the expected table; fill it from the results

**`R/pex_results_io_f.R`** — Results kept with the model in its file (item 140; D353)
- `.pex_model_fingerprint()` [L28–44]: MD5 of the model's results-changing parts
- `.pex_results_encode()` [L53–105] / `.pex_results_decode()` [L109–166]: data-only JSON of result objects (each result's model as a model file)
- `.pex_results_part()` [L171–179] / `.pex_results_read()` [L184–195]: the app part's results, written and read for the same model


**`R/pex_present_f.R`** — Inputs from another model, own templates, a presenter view (items 129, 130; D356)
- `pex_import_inputs()` [L30–101] *(exported)*: chosen parameters, calculations and tables of another model, replacing those of the same names; `.pex_fill_row()` [L105–111]: a row filled out with a section's columns
- `.pex_present_range()` [L127–145]: a slider's range for a parameter (DSA range, else 0.5 to 1.5 times; clamped by distribution)
- `.pex_present_ui()` [L147–189] / `.pex_present_server()` [L229–421]: the Present page: sliders, debounced run, sentences, table, frontier; keep or reset
- `.pex_present_design()` [L193–197]: the rows of the model's part present; `.pex_present_element()` [L201–227]: a row's paragraph, slider, button or question (items 218, 238, 239)


**`R/pex_mdp_f.R`** — Best policies of Markov models: Markov decision processes (item 146; D365); helpers shared with `R/pex_pomdp_f.R` (D373)
- `pex_mdp()` [L68–97] *(exported)*: backward induction over the strategies as actions in each state and cycle at a threshold; the policy, its values against each strategy followed throughout, its trace, a check against the engine
- `.pex_mdp_setup()` [L103–130] / `.pex_mdp_pick()` [L134–146]: the checks and the engine's run with per-person rewards and the starting shares; names checked against the states or strategies
- `.pex_mdp_solve()` [L154–182] / `.pex_mdp_evaluate()` [L186–203] / `.pex_mdp_check()` [L208–214] / `.pex_mdp_times()` [L217–219]: backward induction (choice, margin, Q per cycle, values); a policy's cost, QALYs and trace; strategies throughout against the engine; each cycle's start
- `.pex_mdp_runs()` [L222–229] / `print.pex_mdp()` [L232–246] / `plot.pex_mdp()` [L249–252] / `.pex_policy_map()` [L256–285]: runs of a strategy over the cycles as text; the values and each state's runs; the policy map with a readout per tile (NA tiles blank)

**`R/pex_pomdp_f.R`** — Policies when the state is hidden and policies learned by simulation (item 262; D373)
- `pex_pomdp()` [L114–177] *(exported)*: point-based value iteration over beliefs (states, grid, reached beliefs in two rounds), valued as plan plus gains, against the best policy if seen and each strategy
- `pex_rl()` [L259–352] *(exported)*: epsilon-greedy simulation in batches, backward induction over the counts (batch Q-learning), same-choice rule, learning curve, regret and agreement against `pex_mdp()`
- `.pex_policy_whole()` [L355–362] / `.pex_policy_observe()` [L367–432] / `.pex_read_observe_csv()` [L971–981]: whole-number arguments; what is seen per strategy (states x observations, dead states seen); the app's CSV of test results
- `.pex_cum_rows()` [L435–435] / `.pex_draw_rows()` [L439–442] / `.pex_same_rows()` [L445–453]: cumulative rows; a draw per row; numbers of identical rows
- `.pex_pomdp_hidden()` [L457–466] / `.pex_simplex_grid()` [L470–482] / `.pex_pomdp_some()` [L485–489] / `.pex_pomdp_reach()` [L494–518]: states observations confuse; a grid over them; distinct beliefs; beliefs reached by random or policy choices
- `.pex_pomdp_backup()` [L528–589] / `.pex_pomdp_best()` [L592–597] / `.pex_pomdp_plan()` [L601–611] / `.pex_pomdp_act()` [L614–614]: plans per cycle (net benefit, cost, QALYs, next plans), the strategy-throughout plans kept; best column with default ties; best plan and its strategy at beliefs
- `.pex_pomdp_follow()` [L626–724]: the policy's value as the plan at the start plus later gains, exact over merged beliefs then over drawn people, with a direct-sum check; shares and trace
- `.pex_rl_simulate()` [L729–752] / `.pex_rl_solve()` [L760–793] / `.pex_same_moves()` [L797–803] / `.pex_rl_greedy()` [L808–830]: a batch's visits and moves; learned values backward and the same-choice flags; chi-squared homogeneity of next states; the learned or learning policy
- `print.pex_pomdp()` [L833–860] / `plot.pex_pomdp()` [L863–918] / `print.pex_rl()` [L921–943] / `plot.pex_rl()` [L946–967]: values, value of seeing the state, shares by cycle; belief-cycle map or shares; learned values, regret, agreement, runs; learning curve or map

**`R/pex_optimize_f.R`** — A decision variable optimised (item 139; D357)
- `pex_optimize()` [L55–208] / `print.pex_optimum()` [L218–235] / `plot.pex_optimum()` [L243–291] *(exported)*: the best values of one to three parameters for a strategy's NMB, QALYs or cost, within bounds and a budget (grid in one engine pass, then Brent or L-BFGS-B); `.pex_optimum_label()` [L211–215]; `psa` for the mean over samples, the grid's cost-QALY `frontier`, `plot(type = "tradeoff")` (item 181)


**`R/pex_plot_psa_f.R`** — More plots of the PSA and one-way analyses (items 93, 97, 101, 102)
- `pex_plot_psa_distribution()` [L94–188] *(exported)*: histogram of an incremental outcome's samples (counts, density, mean, share above 0) or each strategy's cost or QALY densities
- `pex_plot_psa_scatter()` [L192–242] *(exported)*: a sampled input against an incremental outcome, lowess line, Spearman's correlation
- `pex_psa_extremes()` [L401–441] / `plot.pex_psa_extremes()` [L444–469] *(exported)*: the inputs of the most extreme PSA results against all samples (item 124)
- `pex_plot_net_benefit()` [L246–301] *(exported)*: each strategy's expected net benefit across thresholds, from a PSA or a base case, optimal envelope
- `pex_plot_spider()` [L305–365] *(exported)*: spider diagram from `pex_oneway()`, INMB against the change from base values (or the position in the range)
- `.pex_plot_pair()` [L52–62] / `.pex_psa_incremental()` [L65–69] / `.pex_plot_outcome()` [L72–79] / `.pex_check_wtp_arg()` [L81–86]: the compared strategies, incremental outcomes, outcome and threshold checks

**`R/pex_multiway_f.R`** — Multi-way sensitivity analysis over a grid (item 96)
- `pex_multiway()` [L46–123] *(exported)*: every combination of a few values of several parameters, run as one batch, with the optimal strategy at each; print method
- `.pex_multiway_sentence()` [L128–137]: the share of the combinations where each strategy is optimal, as text (app and print)
- `pex_plot_multiway()` [L167–226] *(exported)*: small multiples of the optimal strategy over the first two parameters, a panel per value of the others
- `print.pex_multiway()` [L140–149]: Print method: each parameter's range of values and the summary sentence

**`R/pex_survival_predict_f.R`** — Predictions from a fitted survival curve (item 98)
- `pex_survival_predict()` [L78–236] *(exported)*: survival, hazard or cumulative hazard of each covariate profile at chosen times, intervals from draws of the fit's parameters; contrasts (difference, ratio, restricted mean difference), restricted means and quantiles (items 163, 170); print method; `.pex_predict_labels`
- `pex_plot_survival_predict()` [L286–341] *(exported)*: each profile's prediction over time with its band
- `print.pex_survival_predict()` [L247–263]: Print method: what was predicted, of which curve, for which profiles, with intervals when simulated

**`R/pex_survival_tools_f.R`** — Tools around survival fits (items 160-166; D359)
- `pex_general_survival()` [L38–57] *(exported)*: a country's general population's survival and hazard from an age and share of men; `.pex_general_values()` [L61–77]
- `pex_hazard_table()` [L102–135] *(exported)*: each interval's hazard from a survival table, raw or smoothed
- `pex_simulate_survival()` [L174–231] *(exported)*: censored data drawn from a curve (accrual, follow-up, loss); `.pex_one_curve()` [L235–254]
- `pex_multistate_data()` [L296–346] / `pex_pfs_os_data()` [L350–377] *(exported)*: progression and death times to multi-state data and back
- `pex_export_curves()` [L405–440] *(exported)*: a curve's survival with parameter draws, as a table, CSV or workbook; `.pex_survival_draws()` [L444–468]

**`R/pex_switching_f.R`** — Two-stage adjustment for treatment switching (L44)
- `pex_two_stage()` [L84–172] *(exported)*: simplified two-stage method: an AFT fit (`pex_fit_survival()`, covariate `switch`) of the control arm's time after the secondary baseline, switchers' times S + (T - S) exp(-beta), recensoring at S + (C - S) min(1, exp(-beta))
- `print.pex_two_stage()` [L178–188] *(exported)*: the time ratio and its interval
- `.pex_cox()` [L197–274]: A Cox model by Newton-Raphson, in base R (L44): Breslow's handling of tied times, case weights, and (start, stop] rows, for people counted from an entry time or whose weights change over time
- `.pex_switch_hr()` [L278–283]: The hazard ratio of the experimental arm in adjusted data (L44), from a Cox model
- `pex_ipcw()` [L378–600] *(exported)*: IPCW for switching (L44, D386): periods per control patient, logistic regressions of switching (apart at eligibility), Kaplan-Meier stabilisation, weighted Cox hazard ratio, weighted rows for fits
- `print.pex_ipcw()` [L606–615] *(exported)*: the hazard ratio, its robust interval and the weights' range
- `pex_switching_bootstrap()` [L654–712] *(exported)*: repeats RPSFTM, two-stage or IPCW on patients resampled within arms; percentile intervals of the hazard ratio and the method's estimate
- `print.pex_switching_bootstrap()` [L717–723] *(exported)*: the method, resamples and table of intervals

**`R/pex_replace_f.R`** — Find and replace in a model's formulas (item 113, D341)
- `.pex_formula_replacements()` [L10–61]: every formula that would change, with section, row, label, before, after and whether it can be read; whole names and numbers by token, other text literally
- `.pex_single_name()` [L64–64]: one name that is not a reserved word (numbers: `.pex_number_pattern`, unsigned)
- `.pex_readable()` [L67–70]: whether a formula can be read
- `.pex_row_labels()` [L74–80]: a label of rows: their name, or their first three text columns
- `pex_replace_in_formulas()` [L108–134] *(exported)*: applies the replacements, refuses unreadable formulas; attribute `"replacements"`

**`R/pex_reconstruct_ipd_f.R`** — Patient data from published Kaplan-Meier curves (D76)
- `pex_reconstruct_ipd()` [L97–238] *(exported)*: Checks the points, numbers at risk and total; cleans the points (order, rises lowered, (0, 1), at-risk times inserted); rebuilds the patient data with `.pex_guyot()`; attributes `points` and `at_risk`; warnings for rebuilt numbers at risk or totals that differ
- `pex_ipd_accuracy()` [L411–449] / `print.pex_ipd_accuracy()` [L455–465] / `plot.pex_ipd_accuracy()` [L469–487] *(exported)*: differences between the rebuilt curve and the points read off, medians, numbers at risk and events (item 120)
- `.pex_guyot()` [L247–345]: Guyot et al.'s algorithm as the authors' code computes it (same order of operations, `hist()` counts), with the guards for the code's five failures (events >= 0, none once the estimate is 0, negative at-risk exit redone, last interval of one point, zero span, unreachable total)
- `.pex_guyot_search()` [L355–372]: The code's search for a number censored (count + gap; stop rules of intervals and of the total); a repeated count or 1,000 passes keeps the nearest result

**`R/pex_engine_f.R`** — Cohort engine
- Constants [L16–19]: block size, cells per engine chunk (`.pex_max_cells`, for tunnels), probability tolerances (cell 1e-9, row sum 1e-6)
- `.pex_base_values()` [L21–23] / `.pex_label_fun()` [L59–63]: Parameter vector and run labels
- `.pex_dirichlet_rescale()` [L31–57]: Runs that set some parameters of a Dirichlet group share what is left of its total among the others in proportion to their base-case values; stops where the set values exceed it (D183)
- `.pex_split_products()` [L69–82]: a curve's formula with each `surv_from_tp()` replaced by the name `surv_from_tp k`, which no input can have, and the arguments kept as `products` (D129)
- `.pex_prepare()` [L87–312]: Precompute indices and compiled formulas for the engine; flags formulas that depend on the cycle (`td`) or on the time in a state (`sd`), the transition columns that change with it, and the tracked cycles `L` per state; for a partitioned survival model, the curve of each alive state (its `surv_from_tp()` arguments as `products`); the cells of the values at the start (`bv`); `floor` (D225), `norms` (the table's ages, values and integrals, D226) and `age`, the formula of the age at the start
- `.pex_discount_by_year()` [L316–318] / `.pex_discount_times()` [L322–338]: Whether cycles are discounted by whole years (asked for, cycles under a year); each cycle's discount time in years: its start, middle or end, or that of the year it starts in (D09)
- `.pex_discount_factors()` [L347–364]: discount factors at given times of a rate that may change after some years (D249)
- `.pex_cycle_weights()` [L373–382]: n x 2 weights of each cycle's start and end: start, end, trapezoid, or Simpson's 1/3 rule shared by cycle (3/8 rule for the last three of an odd number; one cycle the trapezoid) (D193)
- `.pex_row_error()` [L387–415] / `.pex_row_complement()` [L424–448]: Check one row of transition probabilities or starting shares and return its complement
- `.pex_row_rates()` [L453–460]: Check one row of yearly rates (none below 0; D186); `.pex_rates_expm()` [L471–501]: each cycle's probabilities from the rows of yearly rates, exp(Q h) by scaling and squaring with a degree-14 Taylor polynomial, vectorised over runs, skipping columns that are 0 in every run
- `.pex_rates_expm_phi()` [L508–542]: the matrix exponential of rates with phi1, each cycle's share of time in each state, by Taylor series and doubling (item 207)
- `.pex_engine()` [L544–1635]: Trace, costs, QALYs, LYs vectorised over runs, looping over cycles; with `mortality_table` (D225) each cycle's rows raised to the general population's risk of death (`gp_cum()`, `raise_death()`, copies `Pt`/`Tt`; rates raised before the exponential) and each curve kept at most 1 - g of its last value (`psm_shares()`'s `A`); with `utility_norms` (D226) each cycle's state utilities times `u_fac`, the norms' mean over the cycle's ages (`u_cum()`) over their value at the age at the start (`u0`); a state that tracks the time spent in it keeps a runs x cycles-in-state tunnel next to the trace (sums by matrix product), runs chunked to `.pex_max_cells`; without tunnels the arithmetic is the original one; with `budget_years` it adds each run's undiscounted costs into the years after starting; values at the start (D98) start the totals, year 1 and, kept, cycle 1 and `by_state` (`cat_years`, D94); with `keep_cycles` (one run) it also keeps each cost category's cost per cycle and the life years, QALYs and costs of each state (`value_by_state()`, entry values for the state entered); with `keep_trace`, each strategy's runs x boundaries x states shares (`traces`, for calibration); with transitions as yearly rates (D186), `Qrow` keeps the rates and `Prow` the probabilities from `.pex_rates_expm()`, made once or, when rates change, each cycle. Partitioned survival: `built_block()` evaluates each `surv_from_tp()` argument in the block's cycles (`cycle` = u, `time` = (u - 1)h, calculations again via `at_times()`), refuses a probability outside 0 to 1 and multiplies the running products (D129); `curves_at()` evaluates the curves at cycle boundaries (calculations again at those times, the products bound to their names) and `psm_shares()` checks them (0 to 1, not going up), lowers a curve above a later one and returns the shares; inflow only into the dead state; with `keep_cycles`, `psm_medians()` solves each lowered curve for 50% between the bracketing boundaries (`uniroot()`, NA for curves built cycle by cycle or not evaluable; `medians`, D63); with `keep_matrices` (one run, Markov) each cycle's effective matrix (`matrices`, item 128); cycles that change length (item 137): `h_at()`, `time_at()`, `bound_at()`, `cat_ht`/`out_ht`, rates' exponential again when the length changes; `keep_rewards` keeps each strategy's per-cycle matrices and the cycle's discounted cost and QALYs per person starting it in each state, for `pex_mdp()` (item 146)
- `.pex_make_results()` [L1637–1716]: Assemble a `pex_results` object (incl. `by_state`, `cycles_by_category`: each category's cost per cycle, undiscounted and discounted, and `start_values`)
- `pex_run()` [L1782–1787] *(exported)*: Deterministic base-case run
- `print.pex_results()` [L1790–1807] / `.pex_fmt()` [L1809–1813]: a value that rounds to zero shows as 0
- `.pex_small_digits()` [L1821–1826]: decimals for a set of values that are not money: at least `digits`, more when its smallest value (of those at least a hundredth of the largest and 1e-9) needs them for two significant digits (D120); `.pex_fmt_small()` [L1828]: a column formatted with them; `.pex_cost_digits()` [L1834–1837]: decimals for a set of costs, 2 when its largest is above 0 and below 100, else 0 (D120); `.pex_fmt_cost()` [L1839]: a column of costs formatted with them; `.pex_fmt_rows()` [L1844–1850]: a column whose rows hold different outcomes, each `set` of rows with its own decimals; `.pex_fmt_interval()` [L1855–1859]: means with their 95% intervals, "mean (lower to upper)" (PSA and budget tables, the web check)

**`R/pex_des_f.R`** — Patient-level simulations run by the simulation engine's `run_sim()` (adapted from WARDEN; D86): the sections, their names and checks
- Constants [L11–239]: levels, actions (`release` gives a unit of a resource back), kinds and accruals of the simulation sections, at most 1e6 patients, resources (D90: `.pex_des_resource_kinds`, `.pex_des_resource_funs` with the kind each function takes, `.pex_des_event_only`, `.pex_des_resource_methods`: WARDEN's method each reading function calls), the draws a constrained model warns about (`.pex_des_random_funs`, `.pex_des_seeded`: WARDEN's draws that take a `seed`), `.pex_des_builtins` (PExEasy's names for WARDEN's: `strategy` = `arm`, `time` = `curtime`, `previous_time` = `prevtime`, `patient` = `i`, `patients` = `npats`, `run` = `simulation`, `psa` = `psa_bool`), `.pex_warden_names` and `.pex_warden_suffixes` (names WARDEN gives its own values), `.pex_qtimecov_pars` (for each of the eight distributions WARDEN's `qtimecov()` takes, "weibullPH" among them, what `a` and `b` are and their rules: "any", "positive" or "nonnegative", all finite; D115) and `.pex_qtimecov_dists` (its names), `.pex_qtimecov_checks` (the checks of `qtimecov()`'s `.dt`, `.max_time` and `.start_time`: above 0; above 0 and finite; 0 or more and before `max_time`; at most a million steps; D115), `.pex_qtimecov_luck_check` (the check of its `.luck`: a number of 0 or more and below 1), `.pex_des_compiled` (WARDEN's compiled helpers `luck_adj()` and the eight `qcond_*()` with their arguments as WARDEN takes them; those without a default are needed; D125), `.pex_des_value_rules` (the condition on `.value` and the words of a refusal of a random stream's last number, 0 to 1, `shared_add()`'s amount, one finite number or TRUE or FALSE, and `adj_val()`'s `from` and `to`, one finite number, `by`, above 0, and `discount`, 0 or more and below 1; D126)
- `.pex_des_kind_words` / `.pex_des_kind_examples` [L39–43]: the kinds of resources in messages and examples of their names
- `.pex_book_session()` [L52–65]: a place in the first group session at or after the current time that has one, its time returned (item 222)
- `.pex_res_sessions()` [L84–95]: a group sessions' schedule, "interval" or "interval; first", read (item 222)
- `.pex_des_since_arrival()` [L335–367]: A translated formula reading the time since the patient arrived (engine clock, previous event, get_event() less the arrival; D330)

- `.pex_des_reserved()` [L369–372]: Names a simulation's parameters, calculations, items and events cannot take
- `.pex_norm_items()` / `.pex_norm_events()` / `.pex_norm_reactions()` / `.pex_norm_outcomes()` [L377–417]: Normalise the four simulation sections (blank rows dropped, blank choices take their defaults); `.pex_norm_resources()` [L390–396]: resources (kind lower case, blank = `"units"`)
- `.pex_check_des_settings()` / `.pex_check_des_names()` / `.pex_check_des_items()` [L421–594]: Settings (patients, seed, accumulation), names (reserved names and endings, two events of at least two characters) and items; `.pex_des_streams()` [L564–570]: the items that are random streams (formula `random_stream(n)`); `.pex_des_row_where()` [L597–603]: where a reaction row is, in messages; `.pex_check_des_reactions()` / `.pex_check_des_outcomes()` [L605–779]: reactions (start rows only `schedule`/`set`/`set_random_n`, streams only as `set_random_n` targets, a value set at the start of an instant outcome warns) and outcomes
- `.pex_qtimecov_check()` [L271–286]: the code of the before-run check of a number written as `a` or `b`, `is.finite()` and its rule (D238); `.pex_qtimecov_steps()` [L290–298]: the values of `qtimecov()`'s steps for its checks, with WARDEN's defaults, or NULL if one is a formula other than a number; `.pex_cycle_items()` [L322–325]: WARDEN's cycle item names of outcomes counted per cycle; `.pex_cycle_ok()`/`.pex_cycle_rule()` [L849–862]: a valid cycle length, start or number, and its rule; `.pex_plain_number()` [L865–867]: the number a formula is, or NULL; `.pex_number_value()` [L870–875]: the same for a parsed formula; `.pex_draw_tte_refusal()` [L889–996]: the refusal of a call of `draw_tte()` from its matched arguments, or NULL (10.47): `n_chosen` and `dist` needed, a written distribution one of the twelve, the coefficients and `beta_tx` it needs and does not use, a shorter name of `beta_tx` or `seed` or a value without a name after `coef3` (for any distribution), `return_ind_rate`/`return_df` and other names the draw does not take, a name given twice, the values written in the formula by `.pex_draw_tte_dists` (a seed that `set.seed()` takes), and `empirical = TRUE` with one time
- `.pex_check_des_patient_data()` [L786–846]: Patient data: whole patients from 1 with no gaps or repeats for every variable, numbers, at least as many patients as the setting in order or without replacement; the weights of a draw (finite, at least 0, enough above 0)
- `.pex_res_stock()` [L70–80]: A stock's flow (survey C41), "inflow

**`R/pex_des_translate_f.R`** — Simulations: their formulas checked and translated for the simulation engine
- `.pex_des_translate()` [L867–874]: a formula made ready for the engine (names, group functions, arrival clock)
- `.pex_des_with_start_changes()` [L881–888]: the parameters' changes at the start inserted after the arrival statements (item 258)
- `.pex_des_change_expr()` [L546–563]: a change's formula checked through the sandbox
- `.pex_check_timed_changes()` [L569–602]: the rows of *Changes at set times* (item 258)
- `.pex_change_react` [L892–897] / `.pex_change_guard` [L901–902]: the hidden event `.pex_change` (applies the changes due, schedules the next) and its removal when it is a patient's only event left
- `.pex_change_alone()` [L907–911] / `.pex_change_real()` [L915–918]: whether the patient's next event is only it, or a real one
- `.pex_change_apply()` [L928–979]: applies the changes due (modes parameters, items, event), recomputing calculations from the patient's parameters, and gives the next change's time
- `.pex_check_des_ast()` [L11–352]: A simulation formula against `.pex_des_funs` and the names it may see (no assignment, function definitions, `$` or loops; `[[` allowed like `[`, D130; `get_event()`/`has_event()` only in reactions, with an event's name; `qtimecov()`'s luck, `a`, `b` and steps written as numbers checked with `.pex_qtimecov_luck_check`, `.pex_qtimecov_check()` and `.pex_qtimecov_checks`; the compiled helpers' arguments: known, those needed given, none written as text, TRUE, FALSE or NA, `condq` written only as TRUE or FALSE; `draw_tte()` matched to WARDEN's arguments and checked by `.pex_draw_tte_refusal()`; `rpoisgamma()` matched, its `return_ind_rate` and `return_df` refused (D130); `...` and `..1` refused as unknown names before a call is matched (`match_args()`); `shared_add()`'s amount and `adj_val()`'s `from`, `to`, `by` and `discount` written in the formula against `.pex_des_value_rules`, a discount written as TRUE or FALSE with the hint to name `vectorized`)
- `.pex_des_compile()` [L398–541]: parses and checks every formula once, with each level's scope (an event's time written as text, TRUE, FALSE or NA refused, and a random stream's number written outside 0 to 1)
- `.pex_check_des_structure()` [L810–860]: the checks of a simulation
- `.pex_check_des_resources()` [L610–745]: resources' kinds, and warnings (not constrained, random draws in a constrained model's reactions, seized but never released, unused)
- `.pex_des_draws()` [L749–758] / `.pex_des_seized()` [L761–765]: the random draws and the resources seized in a formula
- `.pex_des_has_call()` [L769–776]: whether a formula has a call of a function that a test of its matched arguments picks
- `.pex_check_des_calls()` [L786–808]: warnings about items and reactions with a normal draw of `draw_tte()` without `beta_tx` (1 lower than `coef1`, D114) or a `qtimecov()` other than "exp" with `dt` above 0.1 (D115), and a "poisgamma" draw (written in `draw_tte()`) or `rpoisgamma()` without `obs_time` (D130)
- `.pex_des_strategy_texts()` [L356–378]: the texts a formula compares with `strategy`, which `.pex_des_compile()` checks against the strategies
- `.pex_des_rename()` [L985–1050]: Built-in names to WARDEN's, `stats::f` and `flexsurv::f` in a checked formula, resource functions to `r$method()` and `shared_add()` to `shared_incr()`
- `.pex_des_own_queue()` [L1422–1429]: `next_event()` to `next_event_pt()` (the patient's own next event in the constrained engine's shared queue)
- `.pex_des_rename_timed()` [L1062–1101]: `qtimecov()`/`adj_val()` for WARDEN: formulas of `at` become `function(.time)` (with `$tte`) or expressions of `.time` (`vectorized` as `vectorized_f`, the values checked in `.pex_value`: one per time, none missing; the checks of `qtimecov()`'s values are added by `.pex_qtimecov_checked()`)
- `.pex_qtimecov_checked()` [L1112–1137]: the translated code with the checks of `qtimecov()`'s luck before each call and its steps where one is a formula other than a number, a luck or steps given by such formulas evaluated once in `local()`; `a` and `b` are checked by `qtimecov()` itself at each step (D238)
- `.pex_des_not()` [L1146–1149]: `!x` with the brackets that `deparse()` writes around an x joined by && or ||, so the script reads its code back and writes numbers as typed
- `.pex_des_time_rule()` [L1151–1154]: the rule of an event's time in messages ("the (new) time of event 'x' must be one number, or Inf if it does not happen, not ")
- `.pex_des_time_checked()` [L1180–1189]: a time checked as it runs (D125): at the start the check of the event's name after its row, in a reaction the value without its name or a stop (`evalq(check, list(.value = ...))` for a formula other than a name, which adds no assignment for WARDEN's reading); numbers and plain times keep their plain code
- `.pex_des_time_plain()` [L1159–1168]: whether a time is WARDEN's time plus or minus a finite number (one number, not checked)
- `.pex_compiled_checked()` [L1201–1243]: the translated code with the checks of the compiled helpers' arguments as they run (names checked in a block before the call, other formulas evaluated once by `evalq()` in the order of the arguments)
- `.pex_draws_checked()` [L1353–1416]: the translated code with each draw of `.pex_des_draw_pars` (R's draws, `draw_tte()`, `rpoisgamma()`) checked for the first patient of a run (`i == 1L`), or every time for the run's items (`always`): a function with the draw's arguments stops at a parameter that is not a number, one or one for each draw (`rpoisgamma()` and "poisgamma" one), then draws (D126, 11.34)
- `.pex_des_written()` [L1247–1249]: whether a parsed formula is a value written in it (a number, minus a number, text, TRUE, FALSE or NA)
- `.pex_des_refusal()` [L1255–1261]: the refusal of a value written in a formula that breaks a rule of `.pex_des_value_rules`, or NULL (D126)
- `.pex_des_value_checked()` [L1269–1276]: a translated formula checked as it runs by a rule (a name as it is, another formula bound by `evalq()`), stopping with the rule's words, the value and an ending
- `.pex_helpers_checked()` [L1287–1321]: the translated code with the checks as they run of `adj_val()`'s `from`, `to`, `by` and `discount` (each where `adj_val()` evaluates it; WARDEN's time and previous time, the time plus or minus a number and the settings' rates are not checked; a `to` of `next_event_time()` adds that it gives no time at a patient's last event), `shared_incr()`'s amount and each read of a random stream's last number (D126)

**`R/pex_des_run_f.R`** — Simulations: prepared, run and collected; replications and R scripts
- `.pex_des_engine_current()` [L835–847]: refuses an engine too old for steps or capacity plans
- `.pex_des_collect()` [L852–909]: a run's results as `pex_run()` returns them (shared with the stepper)
- `.pex_des_prepare()` [L6–321]: what is the same in every run (WARDEN's inputs, start events, reactions, outcome lists; formulas renamed for WARDEN, then given the run-time checks of qtimecov's values and of the compiled helpers' arguments; times checked as they run; outcomes one number each, a plain value (`is.atomic()`, so a list stops in PExEasy's words, D130), and items kept for each patient one number, TRUE, FALSE or NA, after the start and the rows of each event that set one or a cycle item, `checks_of()`)
- `.pex_des_args()` [L357–517]: `run_sim()` arguments for the parameter values of each run (WARDEN's `sens` for one-way and scenario runs with the same patients, `simulation` for PSA samples)
- `.pex_des_draw()` [L330–349]: the statement that draws the run's patients from the patient data with WARDEN's `replicate_profiles()`, last in its common inputs (NULL in order)
- `qpiecewise()` [L529–571]: simulation formulas' time from `from` to an event whose yearly rate changes at given times, times `hr` (D237; internal, the engine's namespace)
- `.pex_des_web_refusal` [L622–624]: the safety net's message where a simulation would run in the web version (D86, D146)
- `.pex_warden()` [L630–635]: PExEasy's namespace; stops in the web version with it until the engine is installed (option `pexeasy.web_engine`, D181)
- `.pex_des_call()` [L644–699]: calls `run_sim()` (`run_sim_parallel()` with `ncores` for `cores` > 1, SIGPIPE ignored until the plan's restore has stopped the workers) from an empty environment, quietly, keeping the session's random numbers, options and future plan stack
- `.pex_restore_options()` [L704–711]: sets back the options a call changed and removes those it added (kept when a package loaded meanwhile)
- `.pex_cores_available()` [L719–722]: parallelly's `availableCores(constraints = "connections-16")`, multisession's count, by name (D113), starting no R session
- `.pex_check_cores()` [L730–765]: `cores` a whole number up to the cores available, 1 in the web version, and for simulations PExEasy loaded from its installed copy
- `.pex_des_error()` [L771–794]: WARDEN's error with its run, strategy, patient and event (on several cores, a hint to run on one)
- `.pex_des_engine()` [L806–830]: Runs a simulation for runs x parameters, returning the cohort engine's matrices (and with `keep_patients` the patients' totals, events and outcomes; `psa` or `replicate` seed the runs as PSA samples, `psa` also sets `psa_bool`; `cores` for those runs; `simulations`: only those PSA samples, D331); `.pex_des_worker_job()`: some samples of a PSA in a browser worker (`job`: `prep`, `pm`, `rows`), the rows of `.pex_psa_outcomes` or the simulation's error; `.pex_des_merge_jobs()`: the workers' results as one run of all samples, or an error if a sample is missing or run twice (D331)
- `.pex_des_patients()` [L1007–1085]: those from WARDEN's patient-level data, with the first 50 patients' events, next times, life years and outcomes (
- `.pex_des_histories()` [L1093–1109], D305); `.pex_des_by_year()` [L1121–1280]: each year's results and costs by category (year k from k - 1 up to k; WARDEN's row values shared by time, discounted time or cycles started; instants in the event's year)
- `.pex_des_state_values()` [L1298–1318]: the item that holds the health state checked once (a reason as text, NULL without it), each row's state and the rows ordered by patient and event
- `.pex_des_by_state()` [L1322–1362]: each health state's life years, QALYs and costs, by the item that holds it (`state_item`; time by the state during it, instants by the state after the event; a reason as text without a table; D176)
- `.pex_des_state_trace()` [L1373–1417]: share of each strategy's patients in each state at up to 500 round times before the last end (ended patients in a state no one spends time in, else Dead; D177)
- `.pex_des_survival()` [L1422–1433]: share whose simulation has not ended, at 0 and each end time
- `.pex_des_diagnostics()` [L1437–1449]: WARDEN's warnings and patients whose first event is after time 0 when values accumulate forward
- `.pex_des_clock_years()` [L916–962]: a run's results of a simulation in months, weeks or days in years: times, life years and ongoing QALYs divided by the clock's units per year (item 221)
- `.pex_des_results()` [L1453–1477]: The results of a run
- `.pex_des_run_inputs()` [L1485–1495]: what a run depends on (the app keeps a simulation's results while it is identical; not the name, description, results-neutral sections, scenarios, correlations, distributions and ranges, threshold, currency or comparator)
- `.pex_des_mc_se()` [L1500–1515]: Monte Carlo standard errors of the means and of the differences from the comparator (same patients)
- `.pex_assert_cohort()` [L1720–1725]: stops analyses that need a cohort's results by cycle or many runs
- `pex_replicate()` [L1571–1626]: Repeats the base case `n` times for each number of patients, each run with other patients (Monte Carlo error; WARDEN's `n_sim` with `psa_bool = FALSE`; `cores`)
- `summary.pex_replicate()` [L1635–1665]: mean, SD and CV over the runs of each strategy's cost, QALYs, LYs and the incremental results, ICER and INMB
- `.pex_replicate_values()` [L1671–1678]: each run's outcome of a strategy (incremental ones against the comparator), shared by the summary and `pex_plot_replicate()`
- `.pex_replicate_table()` [L1688–1697]: that summary formatted (labels `.pex_replicate_measures`, digits `.pex_replicate_digits`, QALYs, LYs and incremental QALYs with `.pex_fmt_rows()`)
- `print.pex_replicate()` [L1702–1716]
- `pex_event_effects()` [L1771–1785] *(exported)*: What the start and each event of a simulation change, in WARDEN's `extract_from_reactions()` form (by event, type item/event/end, name, definition, condition; start rows and removals included)
- `.pex_event_summary()` [L1791–1816]: the app's table for a strategy (what each schedules, moves, removes and sets, whether it ends; "(if condition)")
- `.pex_des_code()` [L1823–1847] / `.pex_des_block_code()` [L1849–1854]: Statements of the WARDEN script (numbers that read back exactly; the patient data as a list of vectors)
- `.pex_des_script()` [L1858–1955]: the WARDEN script of the base case, with the same results as `pex_run()`
- `.pex_des_worker_job()` [L970–981]: Some samples of a simulation's PSA, run in a browser worker of its own (D331): `job` holds the run's prepared model (`prep`), its matrix of values (`pm`) and the samples to run (`rows`)
- `.pex_des_merge_jobs()` [L987–1002]: The results of the jobs of .pex_des_worker_job() put together as the run of all `R` samples would give them, or an error if a sample is missing or run twice
- `hpiecewise()` [L580–597]: The cumulative hazard from `from` to `to` of the rates that qpiecewise() takes, times the hazard ratio `hr` (D390): with a life table's ages and rates, that of death between two ages
- `.pex_piecewise_check()` [L600–618]: The checks that qpiecewise() and hpiecewise() (function `fn`) share

**`R/pex_des_examples_f.R`** — The examples of patient-level simulations
- `.pex_example_ssd_sim()` [L10–74]: The Sick-Sicker-Dead simulation of WARDEN's article (inputs, one-way ranges, PSA distributions, scenarios) as a simulation model
- `.pex_example_markov_sim()` [L85–144]: WARDEN's Markov article as a one-patient simulation (state membership as items, a yearly event; counted backward, as the website's corrected copy, D45)
- `.pex_example_ranges_sim()` [L150–194]: WARDEN's inputs article (one-way ranges, PSA distributions, two scenarios)
- `.pex_example_beds_sim()` [L209–285]: WARDEN's resource constrained article: 650 beds (units) and a shared counter, `seize()` at sicker, `release` at death resuming sicker, constrained, its one-way ranges, PSA distributions and scenarios
- `.pex_example_clinic_sim()` [L2024–2093]: a clinic's patient flow: doctors, waits, patients who leave, nurse triage (item 205)
- `.pex_example_ssd_streams_sim()` [L293–358]: WARDEN's random streams article (two streams per patient, a luck adjustment, one-way ranges, PSA, scenarios)
- `.pex_example_ebc_sim()` [L371–602]: WARDEN's early breast cancer article (twelve events, conditional first events, adverse events from a stream, an instant cost); with `uncertainty = TRUE` its uncertainty article (`warden_uncertainty`: run items that draw utilities, costs and coefficients when `psa`)
- `.pex_example_cycles_sim()` [L611–717]: WARDEN's avoiding cycles article, with a yearly event (`TRUE`) or with `qtimecov()`, `adj_val()` and a cost counted per cycle (`FALSE`)
- `.pex_example_ipd_sim()` [L725–854]: WARDEN's IPD article: 500 trial patients' sex and age as patient data (drawn with a fixed seed, the session's random numbers kept), flexsurv Weibull coefficients, seeds from `paste0()`
- `.pex_example_colon_sim()` [L864–1173]: WARDEN's colon cancer article after Degeling et al.: one to one (`FALSE`: inputs as parameters, luck items, `qllogis()` cure mixtures, events per cycle) or reworked (`TRUE`: run items that draw in a PSA with `mvrnorm()`, costs per cycle with WARDEN's cycle items)
- `.pex_colon_covariance()` [L1178–1200]: the covariance matrices of its two fitted curves
- `.pex_example_scotcvd_sim()` [L1211–1604]: WARDEN's Scottish CVD article (Lin and Briggs): the workbook's coefficients as run items (`%.15g`, calibration in formulas), tables of each sex as patient items, splines as segment matrices picked by `findInterval()` in `adj_val(vectorized = TRUE)`
- `.pex_example_exacerbations()` [L1618–1696]: illustrative recurring exacerbations (D131): each patient's rate from a gamma ("poisgamma" times by `unlist()`), fatal ones, deaths from other causes; run items for the shared draws (seed, death, first fatal), `p_fatal` fixed with a one-way range
- `.pex_example_thr_sim()` [L1700–1787]: hesim's hip replacement model patient by patient in continuous time (the cross-check's model, 1,000 patients; D174)
- `.pex_example_cancer_sim()` [L1794–1947]: the oncology example of Incerti and Jansen (2021): Weibull curves per transition fitted to hesim's onc3, clock reset at progression, death at 100, second line's cost by time since progression; each strategy's effect in its own reactions (D175)
- `.pex_example_sick_sicker_microsim()` [L1953–2016]: The Sick-Sicker microsimulation of Krijkamp et al. (2018): each year's state drawn with `sample.int()` from a row of the transition matrix, instant yearly costs and QALYs (D174)

**`R/pex_des_resources_f.R`** — Statistics of the resources the patients share (item 107, D339)
- `.pex_res_inputs()` [L16–21]: the run's inputs that hold `.pex_res_seize`, `.pex_res_release` and the log (NULL outside a base case)
- `.pex_res_entry()` [L26–51]: a strategy's log of a resource, begun at its copy's first change
- `.pex_res_record()` [L56–64]: one change of a log (time, units in use, queue, units)
- `.pex_res_seize()` [L74–116]: the engine's seize() in the reaction's environment; counts joining the queue and the waits; for a scheduled resource, passes the resume event to the next in line while units are free (D347); `priority` in the queue (item 136)
- `.pex_res_rank()` [L122–124]: a priority for the compiled queue, minus twice it (lower first; resumed patients one up; item 246, D371)
- `.pex_res_preempt_events()` [L142–155], `.pex_res_end_event()` [L158–162], `.pex_res_state()` [L168–178]: pre-emptive resources' end events and each copy's priorities and times still needed
- `.pex_res_preempt()` [L183–213]: a first-in-line patient takes the unit of the lowest priority, whose end event is removed; `.pex_res_give()` [L219–249]: free units to the first in line (a pre-empted patient resumes at once)
- `.pex_res_release()` [L256–292]: the engine's release() in the reaction's environment, logged; for a scheduled resource, frees, loses units still due to go, then passes on a free unit (D347)
- `.pex_res_schedule()` [L373–391]: a schedule's "time: units" pairs as times and units, or the reason it cannot be read
- `.pex_res_plan()` [L398–418]: the model's plan of unit changes (times, steps, resume events, apply function), NULL without schedules
- `.pex_res_plan_apply()` [L422–447]: a time's changes in one strategy: rises add units (keeping units due to go first), falls remove free units now and the rest later
- `.pex_res_pending()` [L450–452], `.pex_res_lose()` [L456–463], `.pex_res_pass_on()` [L468–474]: units still to lose; free ones removed; the resume event for the first in line, via the run's environment
- `.pex_res_summary()` [L487–555]: each strategy's resource use over time: mean and most in use, share, queues, waits; with a warm-up and the resources' costs (`warmup`, `costs`, item 136)
- `.pex_res_leave()` [L341–356]: `leave_queue()`, a waiting patient leaves the queue (item 189)
- `.pex_res_changes()` [L560–573]: the logs as one data frame of changes, for the use in each period (item 188)
- `.pex_res_table()` [L577–595]: the summary as a table to read (app, report); `.pex_res_note` its note
- `.pex_batch_join()` [L301–334]: A reaction's action "join" (survey C31): the patient whose reaction it is joins the batch, a shared value of the patients waiting for it

**`R/pex_tree_f.R`** — Decision trees (D119)
- `pex_copy_subtree()` [L1597–1635] *(exported)*: a node and the nodes below it copied under another node, with each strategy's values, names with a suffix (item 105); the app's Copy form on page 3. Tree
- `.pex_tree_expand()` [L42–121]: linked subtrees (nodes `link`, item 106): the template's branches copied under the linked node before checks, runs and diagrams; local values replace the template's
- `pex_insert_node()` [L1658–1692] *(exported)*: a node between a node and its branches (probability C; item 132)
- `pex_risk_profile()` [L1717–1753] / `plot.pex_risk_profile()` [L1756–1774] *(exported)*: each strategy's chance of each payoff from the paths (item 132)
- `pex_tree_policies()` [L1804–1892] *(exported)*: one strategy per combination of options at decision nodes inside a tree (policies; chosen branch probability 1; budget rows, comparator and threshold strategy follow; D346)
- `pex_best_policy()` [L1919–1938] *(exported)*: the best policy of each strategy and its choice at each decision (item 183)
- `pex_decision_rules()` [L1976–2030] *(exported)*: maximin, maximax, minimax regret and certainty equivalents over a tree's paths (item 184)
- `.pex_tree_value_names()` [L13–13]: The values of a node (probability, cost categories, qaly, ly) in the order of `node_values`; `.pex_norm_nodes()` [L16–20]: node rows (blank rows dropped)
- `.pex_tree_parts()` [L129–145] / `.pex_tree()` [L150–157]: The links between nodes (each parent's row, roots, children, a walk from the root that ends even with loops); the usable tree with its root, or NULL
- `.pex_tree_where()` [L160–167]: How a row of `node_values` is named in messages; `.pex_assert_not_tree()` [L170–174]: stops analyses that need time or health states ("fn() is not available for decision trees: why."); `.pex_tree_no_time`
- `.pex_check_tree_structure()` [L182–225] / `.pex_check_tree_nodes()` [L229–286] / `.pex_check_tree_values()` [L291–346]: One root that reaches every node, usable names; known strategies, nodes and values, one row each, C only among probabilities and at most once per parent, no probability for the root
- `.pex_tree_compile()` [L352–379]: Parses and checks the formulas of calculations and node values (time variables are known names, so that `.pex_check_tree_time()` [L383–397] can say a tree cannot use them)
- `.pex_check_tree_missing()` [L401–430]: Nodes without a probability in some strategies (0 there), named once; `.pex_tree_diagnostics()` [L435–456]: base-case mistakes (nodes no one reaches, negative costs, strategies with the same results)
- `.pex_tree_prepare()` [L462–538]: What the engine needs, as `.pex_prepare()` gives it; `.pex_tree_engine()` [L546–667]: every run at once in `.pex_engine()`'s form (no discounting; costs in the first year, `cat_years`; with `keep_cycles` each strategy's `paths`); branches checked by `.pex_row_complement(tree = TRUE)`
- `pex_tree_rollback()` [L711–745] *(exported)*: Each node's probability, reach and expected cost, QALYs and life years (D270)
- `pex_join_tree()` [L1276–1383] *(exported)*: A Markov model started from a tree's end nodes, shares and start values as formulas (D288)
- `pex_diagnostic_tree()` [L1424–1522] *(exported)*: A tree of test strategies from sensitivity, specificity and prevalence (D290)
- `.pex_diagnostic_dialog()` [L1525–1545] / `.pex_diagnostic_from_dialog()` [L1548–1574]: The app's dialogue for test strategies and the tree from it
- `.pex_tree_layout()` [L675–689] / `.pex_tree_diagram_svg()` [L758–931]: Where each node is drawn (depth, row); a strategy's tree from left to right (a square for the decision, circles, triangles; names above branches, probabilities below; dashed where missing or 0; descriptions and values on hover)
- `.pex_example_migraine_tree()` [L938–1031]: Sumatriptan or caffeine/ergotamine for a migraine attack (Briggs et al. Box 2.3 after Evans et al. 1997, as rdecision's DT01); `.pex_example_diet_tree()` [L1034–1079]: diet or exercise (rdecision's DT00, beta probabilities, two scenarios); `.pex_example_tegaderm_tree()` [L1165–1252]: Tegaderm dressings (rdecision's DT02, Jenks et al. 2016; one-way ranges, no PSA distributions) (D174); `.pex_example_screening_tree()` [L1082–1161]: template of a one-off screening test, made-up values (D210)

**`R/pex_sim_tools_f.R`** — Simulation outputs (items 188, 190; D362)
- `pex_resource_use()` [L27–74] *(exported)*: each resource's units in use and queue per period, from the base case's log
- `pex_patient_statistics()` [L105–154] *(exported)*: chosen statistics of the patients' outcomes: percentiles, spread, extremes, shares above or below values


**`R/pex_analysis_f.R`** — ICERs, comparisons, horizons, results by state, survival, summaries, severity
- `.pex_comparator()` [L5–9] (never throws) / `.pex_assert_strategy()` [L11–16]
- `pex_icer()` [L47–113] *(exported)*: Frontier with strong and extended dominance
- `pex_compare()` [L136–161] *(exported)*: Pairwise comparison with quadrants and INMB (no rows for one strategy)
- `pex_severity()` [L898–952] *(exported)* / `print.pex_severity()` [L1019–1028]: absolute and proportional QALY shortfall of the comparator against `general_qalys` (argument or analysis setting), NICE's weight (`.pex_nice_severity`; a cut-off takes the higher weight), weighted incremental QALYs, ICERs and INMBs (D223); `.pex_severity_weights()` [L955–975]: NICE's or the given weights, checked; `.pex_severity_rule()` [L979–987]: the cut-offs in words; `.pex_severity_table()` [L991–998] / `.pex_severity_comparison_table()` [L1000–1007] / `.pex_severity_note()` [L1010–1016]: tables and note of the app, report and print
- `pex_severity_weights()` [L791–803] *(exported)*: NICE's, the Dutch and the Norwegian severity rules as QALY weights (D282)
- `pex_horizon()` [L206–255] *(exported)*: Results for every time horizon from the running totals of `results$cycles` (exact: a horizon of k cycles is the first k cycles), incremental results and the optimal strategy per horizon
- `.pex_horizon_sentence()` [L259–283]: The strategy with the highest NMB over each range of horizons, in years
- `pex_by_state()` [L337–394] *(exported)*: One outcome (QALYs, life years, costs; discounted or not) by health state for each strategy, increments against the comparator and a Total row (column names made unique; `shares`: each state's % of the absolute increments, D197)
- `.pex_survival_curves()` [L403–441]: Curves of the base case from the trace (PSM: running sums of the alive states' shares, one matrix product; otherwise the share alive), one data frame per strategy with `time`; `.pex_median_time()` [L445–450]: first time at or below 50%, straight lines between boundaries
- `pex_survival_summary()` [L503–546] *(exported)*: Median, mean over the horizon (model's correction, undiscounted; OS mean = `ly_undisc`) and share at the end of each curve, by curve then strategy (D63; a partitioned survival model's medians from the results' `medians`, else straight lines)
- `pex_compare_observed()` [L599–638] *(exported)*: Largest difference between each curve (straight lines between boundaries, `approx(rule = 2)`) and its observed points within the horizon, with its time, by curve then strategy (D68)
- `.pex_money()` / `.pex_interpret()` [L640–690]: Plain-language result sentences (increments with the decimals of `.pex_small_digits()` of the comparison's increments; the cost difference with those of `.pex_cost_digits()`, ICERs and thresholds whole)
- `summary.pex_results()` [L699–715] / `print.pex_summary()` [L718–755]

- `%||%()` [L3–3]: `a` unless it is NULL, else `b`

**`R/pex_budget_f.R`** — Budget impact: the table, its people, costs, outcomes and scenarios
- `pex_budget_impact()` [L168–414] *(exported)*: Budget impact from the model's budget table: each year's starters followed as a cohort from the model's start (each cycle's share of each year, exact for cycles that divide a year), undiscounted costs of each year by strategy and cost category, impact and running total (Sullivan et al. 2014, D72); from a PSA, each sample's budget impact from its `costs_by_year`, means with 95% intervals, `prob_increase` and `samples` (D94)
- `print.pex_budget_impact()` [L480–509]; `.pex_year_shares()` [L516–536]: the share of each cycle in each year after starting (years x cycles)
- `.pex_psa_kept_problem()` [L940–951]: why a PSA cannot give the budget impact of a budget of so many years (no yearly costs kept, or too few), or NULL
- `.pex_psa_budget_years()` [L956–960]: the years of yearly costs a PSA keeps (0 without a usable budget table); of a scenario analysis, each run's budget impact from its own `costs_by_cycle` (D95):
- `.pex_budget_people()` [L540–548]: the people who start each strategy in each year with each mix
- `.pex_budget_per_person()` [L557–570]: each strategy's cost per person in each year after starting (costs at the start moved to year 1, D98)
- `.pex_budget_costs()` [L575–585]: each year's costs of a mix (shared with the base case)
- `.pex_budget_of_scenarios()` [L867–921]: each run's years and totals with the change from the base case (a run shorter than the budget: NA with a note)
- `print.pex_budget_scenarios()` [L924–936]; `outcomes` (life years, QALYs per year) and, for cohort models with cycles, `states` (people in each state at each year's end), not for a PSA (D206); price changes (D214):
- `.pex_budget_multipliers()` [L421–430]: each year's multiplier of each strategy and category (years x strategies x categories); scenarios of the budget table for a base-case run:
- `.pex_budget_table_scenarios()` [L440–477]; people already in a state at the start (D222, base case of Markov models; a PSA or scenario analysis refuses them):
- `.pex_budget_cohort_costs()` [L591–610]: a cohort model's cost per person in each year after starting
- `.pex_budget_prevalent()` [L619–644]: their costs, outcomes and states with each mix, from one run per state with every cohort starting there and no values at the start
- `.pex_budget_has_prevalent()` [L648–651]: whether usable rows have people
- `.pex_budget_outcomes_per_person()` [L659–688] / `.pex_budget_state_shares()` [L694–712]: QALYs and life years per person in each year after starting (tree: year 1; simulation: its years; cohort: cycles shared as the costs, start QALYs in year 1); each cohort's state shares at each year's end, linear between cycles (D206)
- `pex_set_budget()` [L765–858] *(exported)*: The budget table from eligible people per year and market shares (named vectors or matrices with a row per year; fractions adding up to 1 within 0.001; lists of 1 or Y values) (D206)
- `pex_eligible()` [L982–1000] *(exported)*: People eligible each year from a population and fractions (D268)
- `pex_uptake()` [L1024–1042] *(exported)*: A new technology's market share each year, S-shaped, linear or at once (D268)

**`R/pex_psa_f.R`** — Probabilistic sensitivity analysis: distributions, samples, runs, summaries
- `pex_psa_drivers()` [L1871–1924] *(exported)*: Standardised regression of the PSA's results on the sampled parameters (D294); `calculations` as regressors (item 173)
- `pex_structural_psa()` [L1966–2048] *(exported)*: Scenarios as weighted model structures mixed inside the PSA; the value of knowing the structure (D297)
- `.pex_qtrunc()` [L23–36] / `.pex_qtruncgamma()` [L46–51] / `.pex_qtrunclnorm()` [L52–55]: Quantiles of a distribution cut at two bounds, and of a truncated gamma and lognormal (D329)
- `.pex_qtriangle()` / `.pex_qpert()` [L5–17] / `.pex_qtruncnorm()` [L42–45] / `.pex_quantile()` [L57–74]: Inverse CDFs for sampling (beta-PERT, D194; truncated normal, D209)
- `pex_se_from_ci()` [L119–161] *(exported)*: Standard error of a normal, lognormal (log scale), beta or gamma parameter from a confidence interval (D60)
- `.pex_se_fit()` [L170–183]: The beta or gamma standard error fitted to both limits (least squares of the two quantiles; a log grid, then `optimize()`; D60)
- `.pex_check_n()` [L185–196]: Whole-number argument check
- `pex_sample_parameters()` [L302–381] / `pex_run_psa()` [L935–975] *(exported)*: Seeded PSA in chunks (`cores` for a simulation's samples; `scenario`: the PSA of the scenario's model, with its new warnings, D92; `costs_by_year` of a budget table's years, D94; `sampling = "latin"`, D196); `target_se`: rounds of more samples until the INMB's Monte Carlo standard error is at most the target, item 100)
- `.pex_apply_constraints()` [L389–412]: samples that break a constraint drawn again (rejection), the redraws counted (item 123)
- `.pex_psa_only()` [L981–1018]: the model whose PSA samples only chosen parameters (item 124)
- `.pex_psa_inmb_se()` [L1025–1035]: the largest Monte Carlo standard error of a PSA's mean INMB against the comparator (item 100
- `.pex_psa_uniforms()` [L419–438] / `.pex_psa_draws()` [L767–772]: The PSA's uniform numbers, independent or a Latin hypercube, and the random numbers a PSA took, which the EVPPI's and EVSI's standard errors start past (D196); antithetic pairs (item 177)
- `.pex_sobol()` [L446–481]: Randomly shifted Sobol points, n x k, up to 500 dimensions (D299)
- `.pex_sobol_table` [L488–759]: Joe and Kuo's direction numbers for dimensions 2 to 500 (D299)
- `.pex_samples_sizes()` [L778–786] / `.pex_samples_sets()` [L791–803] / `.pex_samples_rows()` [L810–814] / `.pex_samples_draws()` [L818–821]: The sets in the PSA (D127): each set's number of samples, its values by sample and parameter, the rows N samples take (in order; from a larger set without replacement, the first N of `order(runif(n))`; from a smaller one with replacement, `ceiling(n * runif(N))`), and the uniform numbers they draw, which the EVPPI's standard errors and the EVSI skip
- `as.data.frame.pex_psa()` [L1231–1253] *(exported S3)*: a row per sample: parameters, then each strategy's discounted costs, QALYs, life years (none from `pex_psa()`; a parameter named as another column refused; the app's *Download samples*)
- `summary.pex_psa()` [L1283–1326] / `print.pex_psa_summary()` [L1329–1379] (comparisons with the shares of samples in each quadrant, D201) / `.pex_quadrant_shares()` [L1260–1264] (shares by the deterministic comparison's rule) / `.pex_quadrant_words()` [L1268–1275] (a comparison's shares as words)
- `.pex_psa_model()` [L1058–1094] / `.pex_psa_samples()` [L1098–1145]: `pex_run_psa()`'s two steps: the model the PSA runs with its warnings (a scenario's checked and run once), then the samples and results (D185); `.pex_psa_begin()`: the checks, the base case's run and `.pex_psa_model()`; `.pex_psa_start()` / `.pex_psa_end()`: the samples and prepared model, and the `pex_psa` object from the engine's parts (the website's workers run the middle, D331)
- `pex_run_psa_scenarios()` [L1412–1455] *(exported)* / `summary.pex_psa_scenarios()` [L1463–1466] / `print.pex_psa_scenarios_summary()` [L1503–1507]: the PSA of the base case and every scenario with one seed; each scenario checked before the first sample; a table by scenario and strategy (means, INMB, P(optimal)) with warnings (D185)
- `.pex_psa_runs_summary()` [L1472–1494] / `.pex_print_psa_runs()` [L1511–1531]: the summary and print of several PSAs named in a column, shared with the subgroups' (D187)
- `pex_psa()` [L1616–1747] *(exported)*: a PSA made elsewhere, from tables of costs, effects and parameters (D137): columns taken in order, named by `strategies` or the columns; a `model` list, not a `pex_model`, of strategies, settings, parameters ("fixed" when constant) and no groups; no life years /
- `.pex_psa_from_samples()` [L1750–1750]: whether a PSA was made by `pex_psa()` (refused by the report, the methods and the budget impact)
- `pex_convergence()` [L1793–1840] *(exported)*: Running mean INMB of each strategy against the comparator after 1..n PSA samples with its 95% Monte Carlo interval, from cumulative sums of the centred INMB (D57)
- `.pex_psa_begin()` [L1046–1051]: The model a PSA runs (.pex_psa_model()) after the checks and the base case's run, which stops on errors
- `.pex_psa_start()` [L1149–1179]: The first part of a PSA (D331): its samples, the notes on sets with fewer samples than the PSA, and the prepared model of `run` (.pex_psa_model())
- `.pex_psa_end()` [L1203–1227]: The PSA from its start (.pex_psa_start()) and the engine's results of its samples, in parts of consecutive samples
- `.pex_nmb_best()` [L1255–1255]: The column of each row's highest net monetary benefit (the first on ties)
- `print.pex_psa_scenarios()` [L1497–1500]: Print method: the summary of each scenario's PSA
- `.pex_psa_user_draws()` [L1184–1199]: The samples `pm` as the user's function `draws` returns them (survey H37): a numeric matrix of the same rows and columns, of finite numbers, keeping the samples' attributes
- `.pex_pair_means()` [L1039–1042]: The means of the complete pairs of antithetic samples (rows 1 and 2, 3 and 4, ...

**`R/pex_evpi_f.R`** — The value of information: CEAC, expected loss, EVPI and EVPPI
- `pex_voi_by()` [L710–733] *(exported)*: EVPI and EVPPI of each scenario or subgroup PSA (D295)
- `pex_ceac()` [L22–43] (by scenario for `pex_psa_scenarios`, by subgroup for `pex_psa_subgroups`) / `pex_evpi()` [L65–78] *(exported)*
- `pex_expected_loss()` [L107–126] *(exported)*: expected loss of each strategy per WTP (mean of each sample's best NMB minus its NMB, the EVPI's arithmetic, so the optimal strategy's loss is the EVPI; D66)
- `.pex_assert_psa()` [L225–229] / `.pex_check_seed()` [L232–239]: a `seed` that is NULL or a whole number in R's range (D108) /
- `.pex_keep_random()` [L243–253]: a function that puts back the session's random number state, or removes one the call created /
- `.pex_seed_past()` [L257–265]: the state after `set.seed(seed)` and `skip` uniforms, drawn a million at a time
- `pex_population()` [L172–197] *(exported)*: People a decision affects, discounted yearly from year 1 undiscounted (Rothery et al. 2020, D56), or continuously as voi's `pop_voi()` (`continuous`, D213)
- `.pex_check_population()` [L199–204] / `.pex_voi_population()` [L209–223]: multiply per-person EVPI/EVPPI (and the `evpi`/`evppi` attributes of an EVPPI or EVSI) by `population` (also a `se` column) and set the attribute (also used by the app)
- `pex_evppi()` [L413–554] *(exported)*: EVPPI of each parameter, and of groups given as list elements, by regression on the PSA samples (Strong et al. 2014, D50, D69; five or more by Gaussian process, D93), per person or times `population`; `n_parameters` column; `se = TRUE` adds each estimate's standard error from 1,000 posterior draws after the PSA's uniforms, RNG state restored, NA for a Gaussian process; the seed checked only when given or used (D108); `method` linear or binning (item 171) and calculations as inputs (item 173)
- `.pex_psa_calculations()` [L617–646] / `.pex_linear_fit()` [L650–655] / `.pex_binned_fit()` [L660–669]: calculations' values per PSA sample (constant over the cycles), the linear and binned EVPPI fits (items 171, 173)
- `pex_evppi_curve()` [L587–611] *(exported)*: the EVPPI of each parameter or group at each threshold of a range, by `pex_evppi()`, with the EVPI as an attribute (D246)
- `.pex_evppi_targets()` [L681–690]: Default targets of `pex_evppi()`: every parameter with a distribution, then the model's usable groups the PSA has enough samples for; `left_out` lists groups needing more
- `.pex_evppi_varying()` [L674–676]: The parameters of a group whose PSA samples vary, which `pex_evppi()` regresses on and the report and methods count to name the method (11.9)

**`R/pex_evsi_f.R`** — The expected value of sample information and of sampling (EVSI, ENBS)
- `pex_evsi()` [L172–369] *(exported)*: EVSI of a study (voi's designs "binary", "trial_binary", "normal_known") for several sizes by regressing the INB on simulated statistics with the EVPPI's fits (Strong et al. 2015, D106); inverse-CDF uniforms after the PSA's own in its seeded stream, RNG state restored; a trial count with < 5 values by level; `se = TRUE`: standard errors from posterior draws after the study's uniforms, the by-level fits sharing one residual variance (D108); attributes `wtp`, `evpi`, `evppi`, `design`, `parameters`, `sd`, `followup`, `rate`, `seed`; designs `survival` and `trial_survival` (D296)
- `.pex_evsi_groups` [L375–376]: the designs of `pex_evsi()` and their parameters; `.pex_evsi_arms`, their groups of people; `.pex_evsi_sd_designs`, those with a standard deviation (D247); `.pex_evsi_followup_designs` (D296)
- `.pex_evsi_own_statistic()` [L382–402]: the summary of a study of one's own design for a size, checked (item 233)
- `.pex_evsi_own_fit()` [L406–422]: the regression of the net benefits on the summary of a study of one's own design
- `.pex_evsi_labels` [L646–654]: the designs in words, for the card and the methods (D247)
- `.pex_evsi_design_ok()` [L658–664]: whether an EVSI or ENBS has the standard deviation and follow-up its design needs (D247)
- `.pex_evsi_statistic()` [L429–450] / `.pex_evsi_fit()` [L456–507]: a study's statistic for a size from the uniforms; the regression on it (trial_binary's by-level fits) (item 142 refactor)
- `.pex_evsi_loglik()` [L513–535] / `.pex_evsi_importance()` [L541–554] / `.pex_evsi_gaussian()` [L563–584]: the studies' log-likelihoods under each sample; importance sampling; the Gaussian approximation (item 142)
- `.pex_evsi_mm_setup()` [L592–599] / `.pex_evsi_mm()` [L610–642]: moment matching: datasets, prior draws, SIR posteriors, model runs, rescaled regression (item 142)
- `pex_enbs()` [L812–938] *(exported)*: Expected net benefit of sampling of each size of a `pex_evsi()` result, or of an EVSI estimated elsewhere (D221; a data frame `n`, `evsi` per person, `se`; `wtp`, voi's `k` rows; `groups`): population EVSI (the EVSI's population or one given, rescaled) minus a setup cost and a cost per person (2n for a trial); class `pex_enbs` with the best size, its ENBS and the sizes within 5%, the EVSI's EVPI (for the population) and seed, its standard errors times the population if it has them (D107, D108); `smooth` adds `enbs_smooth` and the `smooth` curve, the best size read off it (D213); with a 95% interval of either cost, `cost_sd`, `enbs_sd` and `p_worth` (normal; width / 3.92; D109)
- `.pex_given_evsi()` [L945–991]: an EVSI estimated elsewhere checked and put in `pex_evsi()`'s form for a population of 1, design `"given"`, its `groups`, no EVPI or EVPPI
- `.pex_study_groups()` [L996–999]: groups of n people in the study (2 in a trial, the given number, else 1)
- `.pex_enbs_best()` [L1004–1008]: the best size (smallest of ties), its ENBS and the range within 5% of it, a size at the bound included
- `.pex_enbs_smooth()` [L1016–1047] / `.pex_enbs_smooth_at()` [L1050–1052] / `.pex_enbs_smooth_best()` [L1058–1063]: `smooth = TRUE` (D213): a penalised cr spline of the ENBS on log(n), min(6, sizes - 1) knots, GCV, kept as knots and values; its value at sizes; the best whole number from the smallest size to the largest
- `print.pex_enbs()` [L1134–1147]: header, study, population and costs, the report's table and best-size text (a changed result prints as a data frame)
- `.pex_is_enbs()` [L1077–1131]: a whole result (finite columns, sizes of at least 1, valid attributes for print and plot: one or two parameters, single finite threshold and population above 0, costs of 0 or more, sd above 0, standard errors NA or 0 or more; the three columns of uncertain costs together, with a valid interval)
- `.pex_cost_range_ok()` [L1067–1070]: an interval of two finite numbers of 0 or more that holds its cost
- `[.pex_enbs` [L1152–1160]: rows or columns of a result are a plain data frame without its attributes

**`R/pex_dsa_f.R`** — Deterministic analyses: DSA, tornado, threshold, one-way, two-way, scenarios
- `pex_run_dsa()` [L48–184] / `pex_tornado()` [L212–275] / `pex_dsa_fill_ranges()` [L317–346] *(exported)*
- `pex_threshold()` [L397–476] *(exported)*: Values of one parameter where the INMB is 0 (grid of n runs in one engine call, then `uniroot()` to 1e-14 of the range, a simulation's to 1e-6, D169), with regions; none when the strategies do not differ
- `.pex_threshold_sentence()` [L479–507] (also used by the app) / `print.pex_threshold()` [L525–532]
- `.pex_same_patients_note()` [L511–522]: A simulation's threshold or two-way result: the note that every run had the same patients (print, app, report; D169); NULL for other models
- `pex_twoway()` [L600–704] *(exported)*: Optimal strategy over an n x n grid of two parameters (one engine call in chunks of 5,000 runs, plus the base case; D52); with `n_sim`, a two-way PSA by
- `.pex_twoway_psa()` [L713–761]: the same samples at every combination and at the base values, 5,000 runs at a time, mean costs and QALYs and each strategy's share of the samples where it is optimal added up by `rowsum()`, a Dirichlet group's others sharing what x and y leave (D203)
- `.pex_twoway_sentence()` [L764–806] (also used by the app and report) / `print.pex_twoway()` [L809–815]
- `pex_oneway()` [L870–1013] *(exported)*: Every strategy's net monetary benefit at n values of each parameter's range (default: those with DSA ranges; one engine call in chunks of 5,000 runs plus the base case), the optimal strategy at each and where it changes (`uniroot()` on the two strategies' NMB difference), regions per parameter (D198)
- `.pex_oneway_sentences()` [L1018–1049] (base-case sentence, then one per parameter; app, report, print) / `print.pex_oneway()` [L1052–1058]
- `.pex_apply_changes()` [L1069–1109]: Apply one scenario's changes (a calculation's own name in its scenario formula is its base formula)
- `.pex_warning_key()` [L1114–1120]: Warning text with numbers masked, to drop scenario warnings the base case already has
- `pex_apply_scenario()` [L1144–1147] / `pex_run_scenarios()` [L1303–1391] (keeps each cohort run's `costs_by_cycle`, D95, and `costs_at_start`, D98) / `pex_compare_scenarios()` [L1418–1464] *(exported)*; `print.pex_scenarios()` [L1467–1491]
- `pex_add_discount_scenarios()` [L1177–1200] *(exported)*: a scenario per discount rate, costs and effects alike ("Discounting at 1.5%", "No discounting"); same names replaced, the model's own rate left out; app button *Add discounting scenarios* (D188)
- `.pex_scenario_rows()` [L1205–1219]: The checked changes of one scenario (stops on an unknown name or a change that cannot be applied)
- `.pex_scenario_warnings()` [L1230–1242]: a scenario's warnings that the base case lacks, with rounding notes (parameter warnings left out, or only those naming the DSA)
- `.pex_uniform_changes()` [L1247–1253]: a scenario's changes to uniform parameters
- `.pex_samples_changes()` [L1258–1265]: its changes to parameters drawn from samples (D127)
- `.pex_natural_choice()` [L280–295]: The outcome counted in its own units that a one-way or scenario analysis reports (L34): its name, whether fewer or more are better, and the sign that makes more of the effect better

**`R/pex_calibrate_f.R`** — Calibration of parameters to targets (D101)
- `pex_calibrate()` [L212–538] *(exported)*: Checks the parameters, method (Brent for one, else Nelder-Mead), bounds (Brent: DSA range, either order), targets and starts; runs only the strategies with targets; each evaluation is one engine run with `keep_trace` (shares joined by straight lines between boundaries); `feasible_shares()`: a point outside the bounds, not allowed by a distribution or where the model stops is infinite (Brent: the largest number, as `optimize()` would) and counted as infeasible; `stats::optim()` per start; warnings for searches that fail or do not converge, for Brent meeting infeasible values, and for values at or near a bound or the edge of the feasible values; `method = "SIR"` goes to `.pex_calibrate_sir()` (D205)
- `.pex_calibrate_sir()` [L552–886]: Bayesian calibration by SIR (D205; targets' `low`/`high` and `prior` kept, D207), IMIS or MCMC (D298; priors' densities with the Gaussian copula; `sir` or `mcmc` diagnostics): `control` n_sim, n_post, seed (IMIS n_round, rounds; MCMC chains); refuses fixed, set and Dirichlet parameters; prior samples from `pex_sample_parameters()`, outside the bounds weigh 0; runs in chunks (a stopped chunk again one sample at a time); normal likelihood with precision = weight; resamples the posterior; warns when every weight is 1 or the effective sample size is below 100
- `.pex_trunc_cdf()` [L929–934]: The distribution function of a truncated distribution before its cut (D329)

- `.pex_log_density()` [L938–982]: Log density of a parameter's distribution, as `.pex_quantile()` draws it (D298)
- `.pex_cdf()` [L890–925]: Distribution function of a parameter's distribution (D298)
- `.pex_target_shares()` [L1003–1011]: The shares at the targets of every run (runs x targets) from the engine's traces
- `.pex_des_target_shares()` [L989–1001]: a simulation's shares at the targets from its state trace (D326)
- `.pex_posterior_in()` [L1016–1030] / `.pex_use_calibration()` [L1036–1053]: The set of a model that holds a Bayesian calibration's posterior (or NA); the model with the calibrated values and, for SIR, the posterior as a set ("Calibration", or the first such name not taken)
- `.pex_by_parameter()` [L1057–1070]: A value per parameter from NULL, a vector in their order, or one named by some of them
- `.pex_start_values()` [L1073–1104]: The starts as a matrix with a row per search
- `.pex_calibration_fit()` [L1113–1133]: a calibration's measure of fit: weighted squared differences, binomial deviances for counts (D250)
- `.pex_calibration_targets()` [L1137–1157]: Checks the targets (strategy, state, time within the horizon, share 0 to 1, weight >= 0 with one above 0), row messages
- `.pex_value_fits()` [L1347–1363]: TRUE where a value passes its distribution's value checks that stop the model (beta strictly in (0, 1) with SE^2 < v(1 - v), gamma/lognormal > 0, triangular within min/max)
- `.pex_convergence_text()` [L1366–1374]: Why `optim()` stopped without converging
- `print.pex_calibration()` [L1377–1417]: Parameters, targets with the shares at the start and calibrated, the sum and evaluations, a table of the searches when there are several
- `.pex_model_targets()` [L1160–1168] / `.pex_usable_targets()` [L1172–1180] / `.pex_target_problems()` [L1191–1222] / `.pex_row_problems()` [L1183–1185] / `.pex_join_problems()` [L1226–1231]: The model's targets for `pex_calibrate()` (a blank weight is 1), each row's problem, row messages; a matrix of problems (a column per kind) joined per row
- `.pex_parse_starts()` [L1236–1243] / `.pex_calibration_parameters()` [L1249–1291] / `.pex_section_starts()` [L1296–1302]: Starts as numbers (blank: none; NULL when not numbers); the parameters to calibrate with each row's problem, problems by kind (parameter, bounds, starts, outside, count: arguments of `pex_calibrate()` replace the last four) and starts; the starts as a matrix (a row per search, one start repeated)
- `.pex_calibration_sections`: the sections of the calibration's warnings, which scenario, scenario PSA and subgroup runs leave out
- `.pex_check_calibration()` [L1310–1327] / `.pex_target_cells()` [L1332–1340]: `pex_validate()`'s warnings about calibration rows and about no target weighing above 0 (cohort models); the cycle boundaries and weights joining a target's share
- `.pex_calibration_tables()` [L1423–1460] / `.pex_calibration_align()` [L1464–1467] / `.pex_calibration_sentence()` [L1471–1530]: A calibration's tables (parameters, targets, searches; infinite bounds "none") and sentence, shared by print, the app, the report and the methods
- `.pex_calibration_matches()` [L1536–1553] / `.pex_uses_calibration()` [L1556–1560] / `.pex_calibration_use_sentence()` [L1562–1578]: A calibration of this version of the model, the calibrated values aside and both calibration sections unchanged; whether the base case uses them exactly
- `.pex_targets_table()` [L1582–1591] / `.pex_targets_sum()` [L1593–1597] / `.pex_targets_note`: The comparison with the targets as the app and the report show it
- `.pex_fit_words()` [L1602–1606]: the name of the measure of fit, with binomial deviances when a target is a count (D250)
- `pex_compare_targets()` [L1637–1668] / `pex_plot_calibration()` [L1747–1876] *(exported)*: The base case's shares at the model's usable targets; a panel per state with targets (lines per strategy, dashed at the start of a calibration, targets as ringed points; a Bayesian calibration's 95% posterior predictive intervals as bars; `show = "parameters"` hands over to `.pex_plot_posteriors()`, D207); `show = "trace"`/`"autocorrelation"` of MCMC chains via `.pex_plot_chains()` [L1673–1708] (item 180)
- `.pex_plot_posteriors()` [L1881–1926]: a Bayesian calibration's parameters: a panel each with the prior (grey) and posterior densities on common bins and the posterior mean; returns each one's prior and posterior mean and percentiles (D207)

**`R/pex_data_tools_f.R`** — Transitions from patient records and forecasts (items 192-194; D362)
- `.pex_safe_id()` [L5–9], `.pex_add_rows()` [L13–36], `.pex_replace_transitions()` [L39–44]: names for parameters from states; parameters and calculations added; a state's transitions replaced
- `pex_transition_counts()` [L75–106] / `print.pex_transition_counts()` [L109–116] *(exported)*: moves between consecutive visits, probabilities and the median interval
- `pex_add_transition_counts()` [L153–227] *(exported)*: Dirichlet probabilities and transitions from counts
- `.pex_mlogit_parts()` [L231–243]: a multinomial logit's log-likelihood, gradient and probabilities
- `pex_fit_mlogit()` [L276–337] / `print.pex_mlogit()` [L340–349] *(exported)*: multinomial logits of the next state per starting state, with covariances
- `pex_add_mlogit()` [L387–485] *(exported)*: a logit fit's transitions, parameters, calculations and covariance in a Markov model
- `pex_forecast()` [L525–558] *(exported)*: linear, growth or logistic projections with prediction intervals
- `.pex_forecast_series()` [L562–615]: forecasts by Holt's exponential smoothing or ARIMA with a trend, on the natural, log or logit scale (item 229)


**`R/pex_distribution_f.R`** — A parameter's distribution from what is known about it (D256)
- Constants [L1–2]: `.pex_calc_dists` (the PSA's distributions but fixed and Dirichlet), `.pex_dist_labels`
- `pex_distribution()` [L72–249] *(exported)*: The distribution in the parameters' terms from value and SE, mean and SD, an interval, quartiles, events out of n or in a time, or a range; mean, SD, quantiles from `.pex_quantile()`, a note
- `pex_fit_distribution()` [L745–869] / `print.pex_distribution_fits()` [L935–949] / `plot.pex_distribution_fits()` [L952–978] *(exported)*: normal, lognormal, gamma and beta fitted to data by maximum likelihood, compared (item 121); a data frame's columns with their rank correlations (item 168), `print.pex_distribution_fit_set()` [L872–883]
- `pex_set_rank_correlations()` [L910–932] *(exported)*: data's Spearman correlations as rank correlations of a model's parameters (item 168)
- `.pex_dist_fit_quartiles()` [L287–331]: A beta or gamma distribution fitted to three quartiles by least squares (note when it misses); `.pex_dist_moments()` [L336–360]: mean and SD (closed forms; truncated normal by quantiles)
- `.pex_dist_update()` [L254–281]: A beta or gamma prior updated with events out of n or in a time at risk (D259)
- `.pex_dist_sentence()` [L370–378] / `print.pex_distribution()` [L384–388] / `plot.pex_distribution()` [L392–426]: One sentence on it; its print; its density from the PSA's quantiles relative to the peak, middle 95% shaded, value and mean lines, readout
- `pex_set_distribution()` [L447–465] *(exported)*: A parameter's dist, value, se, min and max from it
- `.pex_dist_fit_quantiles()` [L473–515]: A family's distribution closest to quantiles, as value and SE (D260)
- `.pex_dist_cdf()` [L519–530]: The distribution function of a normal, lognormal, beta or gamma parameter
- `pex_elicit()` [L571–621] *(exported)*: Experts' judgements fitted, pooled and fitted again (D260)
- `.pex_chips_to_judgments()` [L625–642]: Chips in bins as cumulative shares at the bins' upper edges
- `print.pex_elicitation()` [L648–656] *(exported)*: Each expert's distribution and the pool's
- `plot.pex_elicitation()` [L660–694] *(exported)*: Each expert's density, the pool and the fitted distribution

**`R/pex_outcomes_f.R`** — Outcomes counted in their own units (D255)
- `pex_outcomes()` [L47–114] *(exported)*: Each strategy's total of each outcome and the incremental analysis of `pex_icer()` with the outcome (sign changed when fewer are better) as the effect; from a PSA, means and 95% intervals of the totals and their differences from the comparator
- `.pex_cost_consequence_table()` [L154–175] / `.pex_outcome_table()` [L179–190] / `.pex_outcome_caption()` [L194–203]: The cost-consequence table (costs by category when several, QALYs, life years, each outcome) and one outcome's table, formatted, with its caption
- `.pex_report_outcomes()` [L207–234]: The report's (and the app's) section of the outcomes: the cost-consequence table, then each outcome's incremental analysis
- `pex_nnt()` [L274–323] *(exported)*: Absolute risk reduction and number needed to treat at chosen years (D263)
- `.pex_nnt_rows()` [L329–342]: Each strategy's risk, the comparator's, the ARR and the NNT
- `.pex_nnt_table()` [L346–360]: The NNT's table in per cent with the number to treat or harm
- `.pex_report_nnt()` [L365–379]: The report's section of the NNT for dying (D263)
- `pex_implementation()` [L415–463] *(exported)*: Value of perfect implementation beside the EVPI (D266)
- `pex_health_displaced()` [L494–519] *(exported)*: QALYs displaced by the budget impact and NICE's test (D267)
- `.pex_displaced_table()` / `.pex_displaced_text()` [L523–539]: The health displaced's table and sentence
- `pex_input_map()` [L563–654] *(exported)*: The formulas that use each input, directly or through calculations; unused inputs (D271)
- `pex_add_dalys()` [L683–722] *(exported)*: DALYs as an outcome counted in its own units (D279)
- `pex_cost_benefit()` [L751–807] *(exported)*: Investment, savings, net benefit, benefit-cost ratio, return and payback year (D280)
- `pex_by_year()` [L832–859] *(exported)*: Per-cycle results added up by year, with the trace at year ends (D291)
- `.pex_date_at()` [L863–871]: the dates some years after a start date, whole years by the calendar (item 221)
- `pex_patient_spread()` [L888–914] *(exported)*: Percentiles of each patient's costs, QALYs and life years in a simulation or microsimulation (D305)
- `.pex_counted_outcomes()` [L141–149]: Each run's totals of the outcomes counted in their own units, as they are counted (D255
- `.pex_natural_list()` [L121–134]: The outcomes that a model counts in their own units, with whether fewer or more of each are better (D255, L34): those of a Markov or partitioned survival model or a tree (`natural_outcomes`), or a ..

**`R/pex_stress_f.R`** — Stress tests, valid correlations and constrained choices (items 175, 176, 182; D360)
- `pex_stress_test()` [L37–109] / `print.pex_stress_test()` [L113–122] *(exported)*: every chosen parameter at its worst and best extreme percentile at once
- `pex_nearest_correlation()` [L149–182] *(exported)*: Higham's nearest positive definite correlation matrix
- `pex_best_strategy()` [L207–239] *(exported)*: the best strategy within a budget and above a minimum of QALYs, base case or PSA

**`R/pex_subgroups_f.R`** — Subgroups, each run as its own model and pooled by weights (D87)
- `pex_set_subgroups()` [L39–93] *(exported)*: Both subgroup sections from a table with a row per subgroup and a column per input (numbers as exact text); stops on any problem
- `pex_cohort_mix()` [L455–501] *(exported)*: Weighted subgroups of ages and sexes, with lifetime horizons (D289)
- `pex_run_subgroups()` [L134–196] / `pex_compare_subgroups()` [L343–375] *(exported)*: Base case, each subgroup as its own run (no values: the base case's results), population = the subgroups' results weighted by their shares; its ICER from the means; `print.pex_subgroups()` [L400–430] with `.pex_share()` [L378–380] (shares as percentages)
- `pex_run_psa_subgroups()` [L235–292] *(exported)* / `summary.pex_psa_subgroups()` [L300–303] / `print.pex_psa_subgroups()` [L306–309] / `print.pex_psa_subgroups_summary()` [L312–317]: the PSA of the base case, every subgroup (one without changes reuses the base case's) and the population (weighted per sample, the base case's parameter samples) with one seed (D187)
- `.pex_subgroup_table()` [L384–389]: one strategy's comparison by subgroup as the app and the report show it
- `.pex_subgroup_runs_table()` [L393–397]: every run's results per person, shown for a model of one strategy

**`R/pex_formula_time_f.R`** — A formula's value over time (item 112, D342)
- `pex_formula_over_time()` [L32–97] *(exported)*: a Markov or PSM formula in each cycle with the base values (`.pex_base_env()`): cycle, time, value
- `pex_formula_parts()` [L126–202] *(exported)*: every part of a formula at a cycle (item 244); `print.pex_formula_parts()` [L205–215]: indented parts with values
- `pex_cycle_matrices()` [L409–439] / `print.pex_cycle_matrices()` [L442–451] *(exported)*: each cycle's matrix of a Markov model's base case, its trace and the calculations by cycle; `check` (item 128)
- `pex_plot_formula()` [L219–242] *(exported)*: draws it
- `pex_psa_curves()` [L269–331] / `pex_plot_psa_curves()` [L338–380] *(exported)*: each strategy's state shares and share alive over time with the PSA's interval (keep_trace, chunks; item 118)

**`R/pex_io_f.R`** — JSON, links, R script export, examples
- `.pex_need()` [L17–22]: Check a suggested package is installed
- `.pex_version()` [L27–29]: PExEasy's version for script headers and reports (option `pexeasy.version` in the web build)
- `.pex_num_text()` [L37–46]: Shortest text that reads back as the exact double (by strtod(); R on a Mac with an Apple processor can read 16-17 digits one unit off)
- `pex_to_json()` [L79–120] / `pex_from_json()` [L182–192] / `pex_write_json()` [L318–327] / `pex_read_json()` [L372–398] *(exported)*: JSON via `jsonlite::parse_json` (never `fromJSON`); `password` locks or opens a locked file (`R/pex_lock_f.R`, D372); `pex_from_json()` drops the first line's byte order mark, then makes the lines UTF-8 (D135); `pex_read_json()` says when its path is not one text, a folder, no file, unreadable or empty (D134); the budget categories and the repeated runs' numbers of patients stay lists, null reads back as the default
- `.pex_session_json()` [L286–292] / `.pex_session_from_json()` [L298–303] / `.pex_session_df()` [L308–314]: The app's saved file, the model's JSON with `app_session` (display choices, page 6a's data; D83, D77) / that part read back, or NULL / a table written as columns, or NULL; `.pex_model_from_json()` drops `app_session`
- `.pex_json_df()` [L122–137]: A file's section as a data frame of columns of equal length, none a list; names kept as written, so `.pex_df()` refuses two of one name (10.46)
- `.pex_json_text()` [L148–178]: Text columns that jsonlite read as missing, undefined or infinite values (strings "NA", "NaN", "Inf", "-Inf" and nulls only) read again from the JSON as written, in sections written as objects of columns, and budget categories that came back as other than text; other files are parsed once (D134)
- `.pex_drop_bom()` [L200–205]: Drops a leading byte order mark, found and dropped as bytes (any locale, any later bytes), and marks the rest UTF-8 (D134)
- `.pex_json_max_depth` [L211–211] / `.pex_json_depth()` [L217–224]: 50 levels / the levels of arrays and objects of JSON text, its strings dropped by one regular expression; `.pex_model_from_json()` refuses deeper text before parsing (D150)
- `.pex_model_from_json()` [L228–280]: JSON text to a model (drops a leading byte order mark, then makes the text UTF-8 by `.pex_utf8(guess = FALSE)`, D135; JSON's message shows bytes that are not UTF-8 as <ff>; a null number setting or analysis setting reads back as NA); `fn` names the caller in the unknown-names warning
- `.pex_link_max` [L407–407] / `.pex_link_long` [L408–408] / `.pex_link_max_bytes` [L409–409]: 50,000 characters of model per link; the app notes links over 8,000 (D73); a link's model unpacks to at most 5 MB, read no further (D150)
- `.pex_link_encode()` [L417–424] / `.pex_link_decode()` [L429–461]: Text to and from a gzip file in URL-safe base64 through a temporary file (`memDecompress()` never returns from cut data); NULL unless whole and unchanged (CRC by `gzfile()`, stored length)
- `.pex_link_payload()` [L464–464]: The part of a model's link after `#model=`
- `pex_to_link()` [L495–511] / `pex_from_link()` [L515–540] *(exported)*: Links that hold a model, for the web version
- `pex_redact()` [L351–368] *(exported)*: A model without its confidential values, for sharing (D277)
- `.pex_r_str()` / `.pex_r_value()` / `.pex_r_vector()` / `.pex_r_df()` [L546–594]: R code writers
- `.pex_model_call()` [L720–762]: the lines of `model <- pex_model(...)` of the R scripts, also at the end of a simulation's (D245)
- `pex_to_r_script()` [L637–652] *(exported)*: Standalone R script that rebuilds the model (only the changed analysis settings), or for a simulation a script of `run_sim()` (`.pex_des_script()`); `.pex_model_script()` [L657–678]: the cohort model's script; `.pex_script_analyses()` [L767–898]: its commented analyses with the saved analysis settings, the PSA of the saved scenario when the app offers it (D83); `all = TRUE` runs every analysis and writes figures, report, methods and workbook (`.pex_script_all()` [L691–716], manual lines stay commented; `.pex_script_expected()` [L681–685] checks the expected results; item 128)
- `.pex_write_csv()` [L914–933]: A data frame of vector columns as a CSV file in UTF-8 in any locale, the bytes `write.csv(row.names = FALSE)` writes in a UTF-8 session (names written here, rows by `write.table()` given UTF-8 text unmarked; D135): the app's results, PSA samples and patient data
- `pex_example()` [L1322–1374] *(exported)*: 32 examples (D174, D210, D243 `"chronic_sim"`, D333 `"lines_psm"`, D334 `"cancer_severity"`): Markov `"heart_valve"`, `"hiv"`, `"thr"`, `"tkr"`, `"sick_sicker"`, `"sick_sicker_time"` (D54), `"vaccination"` (template, `.pex_example_vaccination()` [L2169–2250], D210); `"cancer_psm"` (D62), `"cancer_severity"` (`"cancer_psm"` with the analysis settings of the severity weight and the distributional analysis, `.pex_example_cancer_severity()`, D334), `"lines_psm"` (hesim's vignette, three patients as subgroups, `.pex_example_lines_psm()`, D333); trees `"diet_tree"`, `"migraine_tree"`, `"tegaderm_tree"`, `"screening_tree"` (template); simulations (`*_sim`, `"sick_sicker_microsim"`, `"exacerbations"`, D131), each with illustrative scenarios; `.pex_example_aliases` [L1467–1473]: the earlier `warden_*` ids; `.pex_example_sources` [L1415–1455] / `.pex_example_with_sources()` [L1457–1464]: each example's source of values, given to its parameters without one (templates none; D234); builders `.pex_example_heart_valve()` [L1477–1506], `.pex_example_tkr()` [L1735–1820] and the others [L1117–1700]
- `.pex_example_chronic_sim()` [L1381–1409]: A template of a patient-level simulation (D243), built step by step as the app's builder builds it from illustrative answers: people aged 60 on average, some of them smokers, who may fall sick, sta..
- `.pex_example_hiv()` [L1508–1610]: Example `hiv`: zidovudine with and without lamivudine (Chancellor et al. 1997), a Markov cohort model
- `.pex_example_thr()` [L1612–1725]: Example `thr`: total hip replacement, standard versus NP1 prosthesis (Briggs, Claxton and Sculpher 2006), the revision regression with its covariance
- `.pex_example_sick_sicker()` [L1822–1910]: Example `sick_sicker`: the Sick-Sicker model with four strategies (Alarid-Escudero et al. 2023)
- `.pex_example_sick_sicker_time()` [L1915–1972]: The Sick-Sicker model with progression that depends on the time spent Sick (the Weibull hazard of the time-dependent tutorial) and its transition rewards as values on entering a state
- `.pex_example_cancer_psm()` [L1974–2044]: Example `cancer_psm`: an illustrative partitioned survival model of a drug for advanced cancer
- `.pex_example_cancer_severity()` [L2051–2062]: The illustrative cancer model with NICE's severity weight and a distributional analysis ready to run (D334): the analysis settings hold the general population's QALYs of a UK cohort aged 65, half m..
- `.pex_example_lines_psm()` [L2068–2166]: hesim's partitioned survival model of two lines of treatment (vignette "Partitioned survival models"): Weibull curves of three endpoints fitted by flexsurvreg() to hesim's psm4_exdata with age, sex..

**`R/pex_prices_f.R`** — Costs in another year's prices or another country's currency, World Bank WDI (D228)
- `.pex_price_indices()` [L5]: `.pex_data("price_indices.rds", ...)`: countries, years, updated, matrices `cpi`, `deflator`, `ppp`, `exchange` (years × iso3)
- `.pex_price_labels` [L7]: the measures in words
- `pex_inflate()` [L65–89] *(exported)*: `x` times the index of `to_year` over that of `from_year` (World Bank deflator or CPI of `country`, or the user's `index`)
- `pex_unit_costs()` [L309–352] / `pex_add_unit_costs()` [L360–398] *(exported)*: a user's unit-cost table in one price year and currency, added as parameters with sources and licences (D317)
- `pex_convert_currency()` [L93–110] *(exported)*: inflated by the source country's index to `to_year`, then times the target's over the source's PPP (or exchange rate) of `to_year` (CCEMG-EPPI-Centre)
- `pex_price_index()` [L114–120] *(exported)*: `year`, `value` of one country's measure
- `pex_price_index_countries()` [L124] *(exported)*: `iso3`, `country`
- `.pex_check_costs()` [L127–131]: `x` must be numbers
- `.pex_check_years()` [L134–141]: whole years, one or one per cost
- `.pex_user_index()` [L145–163]: the user's index (named numbers or `year`/`index` data frame) as numbers named by year
- `.pex_price_country()` [L167–190]: code of a country by code, name or the unique start of a name
- `.pex_price_value()` [L194–207]: values of a measure in years, or an error naming the years it has
- `.pex_year_spans()` [L210–220]: years as spans in words
- `.pex_price_choices()` [L223–227]: the app's countries
- `.pex_price_conversion()` [L233–262]: the app card's factor, sentence and description note for a parameter, or `error`
- `.pex_convert_parameter()` [L267–280]: a parameter's value, limits, DSA range and SE (not a lognormal's) times the factor, the note added to its description

**`R/pex_utility_norms_f.R`** — Utilities of the general population by age and sex (D226)
- `pex_utility_norms()` [L77–118] *(exported)*: data frame `age` (from `start_age` to 100), `utility`: `"uk_5l"` (HSE 2017-18, UK 5L value set of 2026), `"uk_3l"` (HSE 2014), `"ara_brazier"` (formula); ages below 16 at 16's value; `"both"` weighted by a constant `male_share`
- `pex_add_utility_norms()` [L122–139] *(exported)*: adds or replaces the model's lookup table `name`
- `pex_eq5d()` [L372–435] *(exported)*: Utilities of EQ-5D states from an additive value set; `.pex_eq5d_sets` holds the UK 3L and England 5L (D287)
- `.pex_norms_choices` [L142]: the app's choices of sources; `.pex_ara_brazier` [L172]: Ara and Brazier's model 1 coefficients; `.pex_norms_uk` [L179]: each year of age's mean EQ-5D, 16 to 100, by source and sex
- `pex_eq5d_map()` [L590–673]: Map EQ-5D-3L answers to EQ-5D-5L values, or back, by the NICE DSU's mapping
- `.pex_eq5d_map_table()` [L689–720]: The NICE DSU's mapping table for answers of L levels and the value sets of `country`: each row's state (five digits), age band (1 to 5, the order of its labels, as the DSU's commands number them), ..
- `.pex_eq5d_map_index()` [L677–679]: The position of each state (a matrix of five levels from 1 to L), age band (1 to 5) and sex (male 1 or 0) among the 10 L^5 of a mapping table
- `pex_eq5d_value_sets()` [L499–511]: The EQ-5D value sets built into pex_eq5d()
- `.pex_eq5d_set_choices()` [L724–729]: The app's choices of value set (D414): the UK's and England's, then each country's EQ-5D-5L set by country
- `.pex_eq5d_term_ok()` [L441–444]: Whether each name is one of the further terms of an EQ-5D value set (D416)
- `.pex_eq5d_term_loss()` [L445–472]: The decrement of a value set's further terms for each state: counts of levels, indicators, products and pairs of levels (D416)

**`R/pex_verify_f.R`** — Black-box checks of a model (D224)
- `pex_verify()` [L60–403] *(exported)* / `print.pex_verify()` [L408–418]: the model run again with utilities 1, costs 0 and no discounting (fail if QALYs differ from life years, costs from 0, discounted from undiscounted), then QALYs above life years, cohort alive at the end (> 1%), life expectancy above the life table's, identical strategies, effects at their null values (`effects`), PSA draws' means vs values, a PSA's means vs the base case; pass / check / fail / not run; trees skip the checks of time, simulations get only the draws
- `.pex_verify_status` [L405]: the statuses' labels; `.pex_verify_table()` [L421–424]: the report's table; `.pex_report_verify()` [L428–442]: the report's section, refusing checks of another version of the model; `.pex_parse_effects()` [L446–458]: effects typed in the app (`hr = 1, rr = 1`)

**`R/pex_dcea_f.R`** — Who gains and who loses: aggregate distributional cost-effectiveness analysis (D229)
- `pex_dcea_england()` [L35–42] *(exported)*: England's IMD fifths: population, QALE at birth 2017-18, equal patient shares, opportunity cost shares
- `pex_dcea_groups()` [L482–518] *(exported)*: Groups of a distributional analysis from a country's life table and ratios (D283)
- `pex_ecea()` [L561–629] *(exported)*: Out-of-pocket and catastrophic spending averted by income group (D284)
- `pex_dcea_psa()` [L656–709] *(exported)* / `print.pex_dcea_psa()` [L712–718]: The distributional analysis over the PSA samples, with quadrant shares (D285)
- `pex_dcea()` [L122–213] *(exported)* / `print.pex_dcea()` [L305–330]: each strategy's net health benefit shared among the groups (patients' QALYs gained less cost / threshold lost by opportunity cost shares), lifetime health after, inequality before and after, equity-weighted welfare, quadrant, aversion switch; `use_subgroups` takes each group's results from its subgroup
- `.pex_dcea_groups()` [L216–240]: the groups checked; `.pex_dcea_labels()` [L242–247]: the measures' names; `.pex_dcea_measures()` [L251–257]: mean, gap, SII, Atkinson, Kolm and both EDEs; `.pex_dcea_ede_atkinson()` [L261–267] / `.pex_dcea_ede_kolm()` [L271–275]: EDEs computed stably; `.pex_dcea_sii()` [L280–284]: weighted slope on ridits; `.pex_dcea_quadrant()` [L286–290]; `.pex_dcea_switch()` [L294–302]: the Atkinson aversion where the welfare change turns sign
- `pex_plot_dcea()` [L347–380] *(exported)*: the equity-efficiency impact plane, with readout items
- `.pex_dcea_read()` [L386–407] / `.pex_dcea_text()` [L410–415]: the app's box of groups; `.pex_dcea_groups_table()` [L418–426] / `.pex_dcea_inequality_table()` [L428–433] / `.pex_dcea_sentence()` [L436–447]: the app's tables and sentence

**`R/pex_sequence_f.R`** — Treatment sequences: lines of treatment one after another (D230)
- `pex_sequence_model()` [L64–205] *(exported)*: a rates Markov model (Line 1..L, No further treatment, Dead), a strategy per sequence, stopping at log(2)/median, death from yearly probabilities, yearly costs and utilities per line, later lines' start costs as rate x cost of the line before, PERT parameters
- `pex_all_sequences()` [L209–232] *(exported)*: every order of `lines` treatments, at most 1,000
- `.pex_sequence_treatments()` [L236–264] / `.pex_sequence_orders()` [L267–294]: the inputs checked; `.pex_sequence_parameters()` [L300–312]: PERT with 20% ranges
- `.pex_sequence_read_treatments()` [L315–337] / `.pex_sequence_read_orders()` [L339–349]: the dialogue's boxes read; `.pex_sequence_defaults` [L352]; `.pex_sequence_example()` [L359–365]: the template
- `.pex_sequence_dialog()` [L368–412] / `.pex_sequence_from_dialog()` [L415–454]: the Start page's dialogue and its model, errors in plain words

**`R/pex_changes_f.R`** — The changes between two versions of a model (D80)
- `.pex_change_keys` [L6–31]: The columns that identify a row of each section (a correlation's pair in either order); `.pex_change_sections` [L33–54] / `.pex_change_fields` [L58–76] / `.pex_change_settings` [L77–102]: the app's names of sections, fields and settings
- `.pex_change_text()` [L127–138]: Values as text: numbers with 15 significant digits, never scientific; yes/no; missing values blank
- `pex_changes()` [L189–382] *(exported)*: Model and settings changes, then per section rows matched by key and occurrence (numbers exact, `%.17g`): changed fields, removed rows, added rows; 17 digits where 15 would show two numbers alike; the repeated runs' numbers of patients as one list ("the model's number" for NULL); `print.pex_changes()` [L385–406]
- `pex_compare_versions()` [L429–457] *(exported)*: Two versions' costs, QALYs and net benefit by strategy side by side (D307)
- `pex_add_note()` [L483–508] *(exported)*: adds a reviewer's note to `review_notes` (D325)

**`R/pex_pieces_f.R`** — Ready-made pieces of a cohort model (item 114, D345)
- `pex_add_adverse_event()` [L63–109] *(exported)*: an adverse event at the start: shares per strategy, cost, QALYs lost (drop x weeks), as start values in category `adverse_events`
- `pex_add_waning()` [L113–156] *(exported)*: `<hr>_waned = waning_hr(...)`, put in place of the ratio in a Markov model's formulas
- `pex_add_background_mortality()` [L160–176] *(exported)*: a life table as the least risk of death (`mortality_table`, `start_age`)
- `pex_add_screening()` [L252–312] *(exported)*: screening sets every strategy's starting shares and counts tests (item 237); `pex_add_stopping_rule()` [L316–378] *(exported)*: costs times the share still treated, a ratio in the treated only; `pex_add_tunnel()` [L382–434] *(exported)*: a state left after at most n cycles
- `.pex_piece_markov()` [L437–441], `.pex_piece_state()` [L444–448], `.pex_piece_number()` [L451–457]: helpers of the new pieces
- `.pex_piece_cohort()` [L460–464], `.pex_piece_by_strategy()` [L468–479], `.pex_piece_free()` [L483–491], `.pex_piece_parameters()` [L494–500], `.pex_piece_start_states()` [L504–510], `.pex_piece_add_term()` [L514–527], `.pex_bind_rows()` [L530–544], `.pex_piece_checked()` [L547–559]: helpers (refused names, starting states, a term added to a start value, a row added, refusal of new errors)

**`R/pex_lock_f.R`** — Password-locked model files (item 251, D372)
- `.pex_lock_need()` [L20–27], `.pex_lock_password()` [L30–40], `.pex_lock_b64()` [L43–43], `.pex_is_locked()` [L46–49]: openssl and jsonlite needed (not on the web), the password's bytes, base64 on one line, a locked file's mark
- `.pex_lock()` [L52–65] / `.pex_unlock()` [L68–106]: AES-256-GCM (openssl) with a PBKDF2-SHA-256 key, the marker as additional data; the browser's format (pex-app.js)

**`R/pex_hybrid_f.R`** — A cohort model that hands its survivors to a simulation (item 247, D371)
- `pex_hybrid()` [L49–140] *(exported)*: the cohort to `at`, then the simulation with start states drawn from the cohort's shares; `.pex_hybrid_run()` [L145–182]: one run, u_handover common to strategies; `print.pex_hybrid()` [L185–205]; `pex_hybrid_example_sim()` [L217–258] *(exported)*: the example simulation

**`R/pex_nested_f.R`** — A decision tree in front of a Markov model (item 248, D371)
- `pex_tree_front()` [L40–167] *(exported)*: initial shares from path products, tree values as start values; `.pex_front_inputs()` [L172–210]: the tree's inputs added (same names, same rows)
- `.pex_check_front()` [L215–237]: The tree in front (survey L13) changes no result and is only drawn: rows of a model that is not a Markov model, or that name strategies or states the model does not have, are pointed out
- `.pex_front_svg()` [L244–260]: A Markov model and its tree in front as one picture (survey L13): the tree as drawn for a decision tree, each of its end nodes leading to its state in a column of the model's states, and the strate..
- `.pex_front_states()` [L268–337]: The column of states after a tree's end nodes (survey L13), as SVG: `ends` has each end node's position (x, y) and its state

**`R/pex_log_sim_f.R`** — A simulation built from an event log (item 249, D371)
- `pex_simulation_from_log()` [L52–224] *(exported)*: next-activity chances, fitted times, Dirichlet groups, costs, utilities, counts; `.pex_log_fit()` [L229–248], `.pex_log_fit_parameters()` [L252–281]: a pair's distribution and its parameters and draw

**`R/pex_units_f.R`** — Units checked through formulas (item 250, D371)
- `.pex_unit_dims()` [L8–16], `.pex_unit_words()` [L19–33]: a unit as powers of years and money, and in words
- `pex_check_units()` [L69–160] *(exported)*: problems of units in a cohort model's or tree's formulas; `.pex_unit_of()` [L165–271]: an expression's unit; `.pex_check_units()` [L275–287]: warnings for pex_validate()

**`R/pex_seal_f.R`** — Sealed parts of a model (item 236, D370)
- `pex_seal()` [L51–84] / `pex_unseal()` [L88–97] / `pex_seal_status()` [L101–106] *(exported)*: seal rows or parts with a copy of their JSON, take seals away, each seal's state
- `.pex_seal_section()` [L109–115], `.pex_seal_content()` [L120–131], `.pex_seal_state()` [L135–144], `.pex_seal_label()` [L147–152]: a sealable part, the canonical text, unchanged/changed/removed, labels
- `.pex_seal_newly_broken()` [L156–169]: seals a change breaks (the app's guard in set_model()); `.pex_check_sealed()` [L172–184]: warnings of broken seals

**`R/pex_patient_history_f.R`** — One simulated patient, step by step (item 111, D343)
- `pex_patient_history()` [L30–70] *(exported)*: a base case patient's events in time order, outcomes from event to event, costs (by perspective), QALYs and life years so far

**`R/pex_plot_f.R`** — Base graphics plots
- Palette and inks [L8–11]; `.pex_series_col()` / `.pex_series_lty()` [L26–27]
- `.pex_tick_labels()` / `.pex_par()` / `.pex_widen()` / `.pex_frame()` [L29–96]: Shared plot styling (`.pex_frame(ylog = TRUE)` / `xlog = TRUE`: log axes, `axTicks()` ticks each labelled on its own scale; `xat`: given x ticks, `xlabels` their labels); `.pex_num_label(x, digits = 3)` [L99–101]: numbers in full (also used by threshold sentences and the app's DSA table)
- `.pex_legend_grid()` [L106–111] / `.pex_legend()` [L116–121]: Legends that wrap to the device width
- `.pex_readout` [L130] / `.pex_readout_idle` [L132]: Values read off the app's plots at the pointer (D123): the panels being recorded (NULL outside the recorder) and the line away from a panel; `.pex_record_readout()` [L139–150]: runs `draw()`, returns the panels its plot functions recorded and, with any, draws an empty 0-1 plot over the whole image so that Shiny's pointer position is the image's; `.pex_readout_add()` [L155–163]: adds a record with its region on the image, `usr`, log axes and `din`; `.pex_readout_panel()` [L173–177]: records a panel of curves (name, series with `x`, `y`, `step`, `exact`, `mark`, `x_text`, `format`, `mark_text`); `.pex_readout_items()` [L186–190]: records a panel of items, points or bars (`x`, `y` or both, `text(i)`, `radius` in inches, `idle`); both return at once outside the recorder without evaluating their arguments; `.pex_readout_text()` [L198–218]: the line for a pointer position, from the panels under it, the last recorded first: curves by `.pex_readout_curves()` [L225–246] (the nearest x among the points of the curves not drawn as steps, all when all are steps, on the axis's scale; each curve's value there), items by `.pex_readout_item()` [L251–260] (the nearest in inches within its radius, ties to the first); else the idle text of the last such panel that has one, or `.pex_readout_idle`; `.pex_readout_at()` [L268–279]: a curve's value at x (steps: the last at or before; lines: between its points; `exact`: only at its points; NA outside); `.pex_readout_value()` [L289–299]: per cent (two significant digits below 1%), money, qaly (`.pex_fmt_small()`) or 4 significant digits, "not defined" when not finite; `.pex_readout_n()` [L303–306]: "1 year", "2.5 years"; `.pex_wtp_label()` [L311–314]: a willingness to pay with the currency, or the number; `.pex_readout_ndc()` [L318–324]: a coordinate of a panel on the image; `.pex_readout_position()` [L330–335]: the image position of a panel's point, a missing or NULL coordinate in the middle of the panel (tests, the web check)
- `.pex_outcome_label()` [L1479–1486] / `.pex_outcome_bars()` [L1496–1516]: Axis title of an incremental outcome; one bar per row of a comparison with a grey reference row and dashed line (scenario and subgroup plots); `.pex_bars()` [L1522–1556]: the bars, with notes in place of missing values and the axis widened to fit the notes, recorded with `text` for the app's line (`.pex_readout_items()`, read anywhere in a bar's row); `.pex_readout_outcomes` [L1488–1489]: the outcomes' names in those lines
- `pex_plot_trace()` [L520–578] (a simulation's `state_trace`, D177) / `pex_plot_survival()` [L582–647] (observed survival as points, legend key not merged) / `pex_plot_tornado()` [L651–719] / `pex_plot_ce_plane()` [L723–796] (each quadrant's share in its corner, the share below the line in the legend; D201) / `pex_plot_frontier()` [L800–879] / `pex_plot_ceac()` [L883–940] (one panel per scenario or subgroup, D185, D187) / `pex_plot_expected_loss()` [L944–988] / `pex_plot_evpi()` [L992–1013] / `pex_plot_evppi()` [L1034–1105] (with standard errors, a line with end ticks across each bar, 1.96 SE either side, not below 0) / `pex_plot_evsi()` [L1143–1192] (EVSI by size on a log axis under the dashed EVPPI; standard errors as a band, not below 0) / `pex_plot_enbs()` [L1196–1269] (population EVSI, dashed study cost and ENBS by size on a log axis; the best size circled and labelled in the top margin when its ENBS is above 0; standard errors as a band around the ENBS) / `.pex_se_band()` [L1018–1030] (a translucent band over each run of finite bounds, a bar for a value alone) / `pex_plot_convergence()` [L1273–1324] / `pex_plot_replicate()` [L1328–1419] (each run's result per number of patients spread in run order, mean line, ±1 SD bar and CV from `summary()`) / `pex_plot_horizon()` [L1423–1476] / `pex_plot_scenarios()` [L1560–1575] / `pex_plot_subgroups()` [L1579–1653] (bars as scenarios, the population as reference; above 30 subgroups a histogram weighted by the shares) / `pex_plot_threshold()` [L1657–1703] / `pex_plot_twoway()` [L1707–1824] (`show`: the optimal strategy, or the maps of `.pex_plot_twoway_bands()` [L1832–1888], the INMB versus the comparator in tints of both colours with a line at 0, or a two-way PSA's probability of being cost-effective in bands of 20% with a line at 50%; D203) / `pex_plot_oneway()` [L1892–1951] (every strategy's NMB over one parameter, optimal band, changes dashed, base dotted; D198) / `.pex_plot_oneway_bars()` [L1957–2003] (a bar per parameter coloured by the optimal strategy, changes labelled, parameters with changes first) / `pex_plot_budget_impact()` [L2029–2077] (paired bars of each year's costs with both mixes, the impact above them; of a PSA: `.pex_plot_budget_psa()` [L2082–2118], each year's mean impact as a bar with its 95% interval as a whisker; of scenarios: `.pex_plot_budget_scenarios()` [L2122–2133], each run's total as a bar, the base case as reference) *(exported, `?pex_plots`; the two-way map interpolates each strategy's NMB bilinearly on 201 x 201 points for drawing, white contour lines where the optimal strategy changes, names placed where they fit by window sums; the trace, survival, CEAC, expected loss, EVPI, EVSI, ENBS, convergence, horizon and threshold plots record each panel's curves for the app's line under the plot, and the tornado, plane, frontier, EVPPI, scenarios, subgroups (histogram bins too), two-way (each run's text from `.pex_twoway_readout()` [L2009–2025], with a two-way PSA's probabilities), budget impact and replication plots their points or bars; outside the app's recorder this does nothing, D123)*
- `pex_plot_evppi_curve()` [L1109–1139] *(exported)*: the largest EVPPIs against the threshold, the EVPI dashed (D246)
- `.pex_palettes` / `.pex_palette()` [L18–22]: The plots' palettes and the current one, set by an option (D306) that `pex_plot_style()` sets

**`R/pex_price_f.R`** — Prices from the probabilistic analysis (D264)
- `.pex_price_runs()` [L7–13]: Each PSA sample's costs and QALYs at given prices of a parameter (D264)
- `.pex_price_line()` [L20–40]: The base case's costs on a line in the price, checked (D264)
- `.pex_priced_strategy()` [L44–55]: The strategy priced: given, or the only one whose costs change
- `.pex_vbp()` [L61–70]: The value-based price at each threshold from QALYs and costs' lines
- `pex_price_curve()` [L113–172] *(exported)*: Probability cost-effective at each price, value-based price (D264)
- `print.pex_price_curve()` [L178–187] *(exported)*: The value-based prices and the 50% prices
- `plot.pex_price_curve()` [L191–214] *(exported)*: Probability cost-effective against the price, a line per threshold
- `pex_headroom()` [L250–294] *(exported)*: Value-based price and the headroom with the best values (D265) (attributes: parameter, strategy, best, base price, currency)
- `.pex_check_price_results()` [L301–323]: price curve, headroom and implementation results given to the report, methods or workbook must be of this model (L36, D235)
- `.pex_price_num()` [L325–327]: a price or QALY gain with 6 significant digits
- `.pex_shares_text()` [L329–332]: the strategies' shares in use now as text
- `.pex_best_text()` [L334–334]: the headroom's best values as text
- `.pex_people_text()` [L336–338]: "per person" or "for N people"
- `.pex_report_prices()` [L342–403]: the report's section of prices, headroom and value of implementation
- `.pex_methods_prices()` [L406–446]: the methods' section of how they were worked out

**`R/pex_cost_f.R`** — Costs: drug costs from dosing (D274)
- `.pex_cheapest_vials()` [L6–32]: The cheapest vial counts that hold a dose
- `pex_drug_cost()` [L72–122] *(exported)*: Drug cost per administration and per cycle from dosing (D274)
- `pex_set_resource_costs()` [L154–204] *(exported)*: State costs as resource use times unit costs, in formulas (D275)
- `pex_set_price_terms()` [L246–331] *(exported)*: Discounts, free doses, refunds and generic prices written into formulas (D276)
- `pex_perspectives()` [L364–387] *(exported)*: Costs and ICERs from the payer's and society's perspectives (D278) (simulations too, L38)
- `.pex_societal_costs()` [L391–398]: the cost categories, or a simulation's cost outcomes, of society's perspective only (L38)
- `.pex_report_perspectives()` [L401–419]: The report's table of both perspectives
- `pex_productivity_cost()` [L448–465] *(exported)*: Productivity costs by human capital or friction cost (D278)

**`R/pex_microsim_f.R`** — A Markov model run person by person (D292)
- `pex_microsim()` [L31–185] *(exported)* / `print.pex_microsim()` [L188–192]: Each person's draws and own time in state, means with Monte Carlo errors

**`R/pex_report_f.R`** — Model report (one self-contained HTML page, D48)
- `.pex_report_page()` [L340–351]: The page of a report or of its short summary around its body (CSP, no scripts; the summary adds the methods' style)
- `.pex_report_write()` [L327–336]: The report or its short summary as a web page or a Word document (`format`, D212), written to its file
- `pex_report()` [L106–200] *(exported)*: Report (or with `short = TRUE` a short summary: key points, summary, warnings count, analyses; D48) of the model, checks, checklist, results, the repeated runs of a simulation (`replicate`) and the DSA/threshold(s)/two-way/scenario/PSA results it is given (refuses results of another model version); content security policy forbids scripts and loading
- `.pex_report_css` [L561–581]: Page and print styles
- `.pex_check_analyses()` [L360–400] / `.pex_wtp_grid()` [L549–559]: Analyses given to the report or the methods checked (results of this version only, a PSA from `pex_psa()` refused, `replicate` last; messages name the calling function) and the thresholds of the curves (default 101 from 0 to 5 x WTP)
- `.pex_summary_tables()` [L673–711] / `.pex_cycle_text()` [L714–718] / `.pex_states_table()` [L722–733] / `.pex_uncertainty_text()` [L738–765] / `.pex_formula_table()` [L791–794]: Shared with the methods: results, pairwise and full incremental tables; "1 year"; states (time in state column with tunnels, no share at start in a PSM); a parameter's uncertainty; a strategy's formulas
- `.pex_samples_summary()` [L772–788]: Shared with the methods: each parameter of each set of samples with its number of samples, mean and 2.5% and 97.5% quantiles of its finite values (D127)
- `.pex_category_table()` [L585–593] / `.pex_cost_unit_text()` [L595–599]: The cost categories' table with their unit, and the words for the units, when a category is per year (D178)
- `.pex_html_table()` [L603–623] / `.pex_html_plot()` [L626–635] / `.pex_report_num()` [L650–655]: Escaped tables, plots as base64 PNG, numbers to 7 digits in full
- `.pex_check_calibration_result()` [L534–544]: A calibration given to the report or the methods: a `pex_calibration` of this version of the model, the calibrated values aside
- `.pex_is_evsi()` [L433–448] / `.pex_check_evsi()` [L456–480]: A result of `pex_evsi()` (sizes of at least 1 with finite values; standard errors as `.pex_se_ok()`; its design with one parameter, two for a trial; a measurement's standard deviation; also checked by `pex_enbs()`) or a list of them given to the report or the methods: estimated per person or for a population above 0, from the PSA given (its parameters, EVPI at its threshold; D106)
- `.pex_check_enbs()` [L486–529]: A result of `pex_enbs()` or a list of them given to the report or the methods (one from an EVSI estimated elsewhere refused, D221): a whole result (also as an EVSI, with its EVPI and EVPPI), for the population given (1e-9 relative; both in full when 7 digits look alike) but not 1 (a value per person), its EVSI from the PSA given (parameters; EVPI per person equal to the PSA's at its threshold) and checked as `.pex_check_evsi()` checks an EVSI
- `.pex_report_tree_model()` [L1265–1297] / `.pex_tree_note()` [L1300–1307] / `.pex_tree_values_note` / `.pex_report_tree_results()` [L1310–1360] / `.pex_budget_tree_note`: A decision tree's model section (settings, how people go through the tree, nodes, strategies, cost categories, each strategy's diagram, inputs, probabilities and values with how to read them) and results (costs by category, each strategy's paths, budget impact with costs in the first year)
- `.pex_paths_table()` [L1323–1330] / `.pex_paths_note`: A strategy's paths (the first strategy's when the one given is not a strategy) with their probabilities, costs, QALYs and life years (`.pex_fmt_small()`, D120), and the text above them, as the app's card *Paths* and the report show them
- `.pex_check_psa_runs()` [L205–220]: the PSAs of every scenario and subgroup given to the report, methods or workbook, of this version of the model (D235); `.pex_check_dcea_result()` [L224–234]: a DCEA whose strategies are the model's; `.pex_report_psa_runs()` [L240–275]: the report's section of the PSA of every scenario or subgroup (table, warnings, acceptability curves); `.pex_report_dcea()` [L280–310]: the report's distributional analysis (settings, net health and equity, each strategy's groups, plane); `.pex_report_cheers()` [L313–323]: the CHEERS 2022 checklist at the end of the full report
- `.pex_discount_text()` [L823–834]: How each cycle is discounted, for the report's settings or, in the past tense, the methods (D09)
- `.pex_rate_text()` [L801–809]: a cohort model's rate for costs or effects as text, with its change after some years (D249)
- `.pex_later_rates()` [L814–821]: The years after which a rate changes and each later rate, NULL without changes (D261)
- `.pex_report_summary()` [L657–667] / `.pex_report_model()` [L837–935] (incl. the observed survival table): Report sections; the results and analyses sections are in `pex_report_analyses_f.R`
- `.pex_parameter_table()` [L939–954]: The report's and the methods' table of parameters, with a column Source when any parameter has one (D234)
- `.pex_report_inputs()` [L959–1037]: Inputs part of the model section (parameters, correlations, calculations, tables, scenarios; observed survival and budget only for cohort models); `.pex_des_settings_table()` [L1041–1079] / `.pex_des_tables()` [L1081–1113]: a simulation's settings and its events, items, reactions and outcomes as display tables; `.pex_report_des_model()` [L1150–1190] / `.pex_report_des_results()` [L1220–1261]: a simulation's model and results sections (undiscounted results, outcomes, events per patient); `.pex_report_patient_data()` [L1193–1218]: patient data summarised per variable; `.pex_des_resources_note()` [L1116–1131]: what the resources were and how the patients shared them (constrained or not; report and methods); `.pex_event_diagram_note` [L1134–1139]: how to read the event diagram (app and report; the report draws it once, or per strategy when a reaction is for one)
- `.pex_report_notes()` [L638–647]: The reviewers' notes (D325), open ones first
- `.pex_check_evppi_curve()` [L405–427]: An EVPPI curve given to pex_report() or pex_methods() (`fn`), D246: a result of pex_evppi_curve() estimated from `psa`, checked by its EVPI at each threshold (as an EVSI is), for a population above 0

**`R/pex_docx_f.R`** — Word documents of the report and the methods, with base R only (D212)
- `.pex_doc_format()` [L17–35]: A document's format from `format` or its file's extension (.html/.htm, .docx), else the default; refused formats named
- `.pex_html_entities` / `.pex_html_decode()` [L39–77]: Named and numeric character references to characters (unknown ones, and code points XML cannot hold, kept as written)
- `.pex_docx_text()` [L84–86] / `.pex_docx_run()` [L90–107] / `.pex_docx_par()` [L109–113]: Escaped text without XML's forbidden control characters; a run (link, code font, bold, italic, sub/superscript); a paragraph of a style
- `.pex_docx_table()` [L120–165]: A table across the page, rows kept whole, header rows repeated, columns at least as wide as their longest word; a paragraph after it
- `.pex_docx_picture()` [L169–185] / `.pex_png_size()` [L188–191]: An inline image paragraph (EMU sizes); a PNG's size from its IHDR
- `.pex_docx()` [L197–391]: HTML of the report or methods (headings, p classes meta/eq/empty, lists, tables, links, data-URI PNGs, inline SVG) to the parts of a .docx, zipped
- `.pex_docx_style()` [L393–398] / `.pex_docx_styles` / `.pex_docx_numbering`: Styles (Title, headings 1–3, Caption, Note, Equation, Table Text, List Bullet, Hyperlink) and the bullet list
- `.pex_zip_raw()` [L457–494]: Files to a zip archive, each deflated by R's gzip connection (deflate data and CRC-32 from the gzip stream); a part may be a list of pieces (D227); 2 GB or more refused
- `.pex_svg_png()` [L500–599] / `.pex_svg_path()` [L604–636]: A diagram's SVG (rect, circle, line, path of M/L/Q/C/Z, text; class styles) drawn with base graphics into a PNG

**`R/pex_xlsx_f.R`** — Excel workbooks of a model and its results, base R only (D227)
- `pex_write_xlsx()` [L279–379] *(exported)*: checks `file` and the analyses, runs the model, writes the workbook
- `pex_write_results_json()` [L615–638] *(exported)*: the workbook's tables as one JSON file for other software (item 235)
- `.pex_results_json()` [L642–663]: the text of the JSON of the results, with the tables' descriptions
- `.pex_xlsx_workbook()` [L385–413]: the workbook's bytes from the model, its results (or NULL and a `note`) and analyses (the app's download)
- `.pex_xlsx_sheets()` [L418–588]: the sheets: About (what each holds, what was left out for its size), Settings, each section with rows, Results, Compared, Incremental, Costs by category, By state, Trace, Cycles, Paths, Patients, Checks, DSA, Scenario results, PSA samples
- `.pex_type_labels` / `.pex_template_sections` / `.pex_xlsx_template_sheets()` [L667–704]: the types' labels, each type's template sections and the template's sheets (D322)
- `.pex_xlsx_settings()` [L708–722]: settings and analysis settings, a number where one, else text
- `.pex_xlsx_fits()` [L725]: whether a data frame fits a sheet (1,048,575 rows, 16,384 columns)
- `.pex_xlsx_columns()` [L729–739]: column letters (A ... XFD)
- `.pex_xlsx_text()` [L743–753]: text for a cell: UTF-8, cut at 32,767 characters with a warning, escaped
- `.pex_xlsx_cells()` [L759–794]: one column's cells: numbers in 17 digits, booleans, inline text, Inf/NaN as text, NA none; list columns by row
- `.pex_xlsx_sheet()` [L799–830]: a sheet's XML in raw pieces of 5,000 rows, bold frozen header, column widths
- `.pex_xlsx()` [L837–921]: the package parts (content types, relationships, workbook, styles, sheets) zipped; sheet names checked
- `.pex_access_xlsx()` [L925–956]: The workbook of an access to care result (pex_access()), as raw bytes: its tables as numbers (D384, stage 4f)

**`R/pex_methods_f.R`** — Methods file in fixed sentences and equations (D84)
- `pex_methods()` [L104–164] *(exported)*: The methods of a model and of the analyses given, as Markdown with LaTeX equations, a web page or a Word document (format from the file name or `format`, D212); the report's checks; nothing written freely, only the date line changes between runs
- `pex_cheers()` [L193–196] *(exported)* / `print.pex_cheers()` [L199–206] / `.pex_cheers_rows()` [L210–384]: the 28 items of CHEERS 2022 with their source (model, partly, results, authors) and a note; item 24 names the missing discounting and horizon scenarios; the methods' last section is `.pex_methods_cheers()` (D189)
- `.pex_doc_code()` / `.pex_doc_math()` / `.pex_doc_url()` / `.pex_doc_text()` [L394–410]: Pieces of text (formulas; symbols with their TeX and HTML; addresses); lists spliced in at any depth, NULLs left out
- `.pex_doc_h()` / `.pex_doc_p()` / `.pex_doc_note()` / `.pex_doc_eq()` / `.pex_doc_ul()` / `.pex_doc_table()` / `.pex_doc_where()` [L412–429]: Blocks of a document
- `.pex_md_text()` [L436–445] / `.pex_md_code()` [L450–456] / `.pex_md_inline()` [L458–473] / `.pex_md_table()` [L479–498] / `.pex_doc_md()` [L500–512]: Markdown (markup characters escaped, no line starts a block, code spans with a longer fence, pipe tables with `|` escaped, a formula with `|` as escaped text in `<code>`)
- `.pex_html_inline()` [L514–526] / `.pex_methods_css` / `.pex_doc_html_body()` [L537–556] / `.pex_doc_html()` [L559–569]: The blocks' HTML (also for the short summary, D48); the web page (CSP, no scripts, the report's style)
- `.pex_and()` [L572–576] / `.pex_methods_cycles()` [L597–602] / `.pex_methods_rate()` [L604]: "a, b and c"; cycles and horizon; a rate in per cent
- `.pex_after_text()` [L608–621]: the change of the discount rates after some years as text to follow the rates (D249)
- `.pex_methods_tree_structure()` [L1421–1438] / `.pex_methods_tree_calculations()` [L1440–1487] / `.pex_methods_tree_formulas()` [L1489–1501]: A decision tree's sections (the tree, its nodes, strategies and cost categories; probabilities of reaching nodes and expected values as sums, no discounting; each strategy's probabilities and values)
- `.pex_methods_calibration()` [L1667–1782]: the methods' Calibration section, before the sensitivity analyses (parameters, measure of fit, search and its settings, tables, result, use, PSA note; Vanni 2011, Alarid-Escudero 2018 for several searches); SIR goes to `.pex_methods_sir()`
- `.pex_methods_sir()` [L1785–1883]: the methods' section for a Bayesian calibration (priors, likelihood, posterior, tables, use, PSA note; Menzies 2017)
- `.pex_methods_head()` [L580–594] / `.pex_methods_key_points()` [L630–729] / `.pex_methods_structure()` [L741–787] / `.pex_methods_built()` [L804–833]: the paragraph, equation and symbols of the curves built cycle by cycle with `surv_from_tp()`, or NULL (D129) / `.pex_methods_calculations()` [L836–1174] / `.pex_methods_inputs()` [L1550–1599] / `.pex_methods_formulas()` [L1614–1664] (`.pex_methods_start()` [L1602–1611]: where m_0 comes from when strategies have starting shares) / `.pex_methods_psa_label()` [L624–628]: "probabilistic" with the scenario / `.pex_methods_budget_point()` [L732–739]: the budget impact's key point of cohort models and simulations, or NULL: Sections (equations chosen by the model type, correction, discount timing, one-off values and tunnels); the analyses' sections are in `pex_methods_analyses_f.R`
- `.pex_methods_natural()` [L791–800]: The outcomes counted in their own units in the methods' outcomes (D255), "" when there are none
- `.pex_methods_des_key_points()` [L1178–1257] / `.pex_methods_des_structure()` [L1259–1268] / `.pex_methods_des_formulas()` [L1270–1324] / `.pex_methods_des_calculations()` [L1326–1417]: A simulation's sections (WARDEN credit, events and strategies, items, reactions and outcomes, continuous discounting, instant values, accumulation, Monte Carlo standard errors); `.pex_methods_comparison()` [L1505–1548]: the comparison equations shared by both kinds of model
- `.pex_html_stack()` [L530–535]: A symbol with both a subscript and a superscript has them one above the other, as in print: each pair is put in one order, then wrapped

**`R/pex_app_fit_f.R`** — App step 6a, fitting survival curves (D77)
- `.pex_read_pasted()` [L11–64]: Two pasted columns (points: time, survival; numbers at risk: time, n): tab, semicolon, comma or spaces, the first that splits every line in two; blank lines skipped; a first line with no number is a header; refusals name the line; attribute `lines`
- `.pex_file_lines()` [L73–79]: A file's lines in UTF-8 (byte-order mark removed by its bytes; a line that is not UTF-8 read by `.pex_utf8()`: in the session's encoding where it holds it, else as Windows-1252, D135)
- `.pex_read_data_file()` [L96–163]: A CSV, semicolon, tab or space separated file with names in its first line, read with `read.table()` as text without its blank lines, each column typed by `.pex_file_column()`; refusals for empty files, field counts, unclosed quotes, fewer than `min_columns` columns (2; 1 for sets of samples), missing or repeated names; `row_names = TRUE` leaves out a column of the rows' names (lines with one more value than the first, as `write.table()` writes them, or a first column without a name, as `write.csv()` and pandas write them; attribute `row_names`)
- `.pex_file_column()` [L169–176]: A column of a file of the type `read.table()` makes it, but text when a value is a number only as R reads it ("1e", "0x1A"; D133)
- `.pex_place_formula()` [L182–215]: A formula into a strategy's curve of an alive state (PSM) or its transition (Markov), replaced in place or added
- `.pex_hr_name()` [L222–230]: The name of the hazard ratio that gives a strategy its curve from another's (`hr_<strategy>_<states>`, D215); `.pex_hr_formula()` [L235–241]: a curve's formula with a hazard ratio (S(t)^hr, or apply_hr() of a probability); `.pex_place_hr()` [L248–288]: the other strategy's formula and the hazard ratio's parameter (lognormal from a 95% interval, or fixed)
- `.pex_fit_message()` / `.pex_rebuild_message()` [L313–338]: The fit's and the rebuild's messages in the page's words (no function name, the file's or pasted line, the boxes' names)
- `.pex_fit_note()` [L342–355]: A note under a button: what was done, then warnings or the error (`pex-check` styling)
- `.pex_curve_survival_text` [L362–390]: Each distribution's S(t), with t in the unit of the parameters, shown beside its boxes in the card *A curve from its parameters* (D121)
- `.pex_typed_text()` [L395–401]: A box's text with PDF's minus sign (U+2212) and no-break, figure, thin and narrow spaces made plain, trimmed; NULL, NA or several values are ""
- `.pex_read_named_numbers()` [L421–436]: Names with numbers ("shape 0.08, scale = 0.05", also with : or one per line) as a named vector, for the curve card's standard errors (D121)
- `.pex_read_number()` / `.pex_read_numbers()` [L405–450]: One number, or numbers separated by spaces, semicolons or a comma and a space, from a box, or an error naming it (a decimal comma refused with a hint)
- `.pex_curve_message()` [L455–463]: `pex_survival_curve()`'s messages, and those of evaluating its curve, in the card's words (the cure fraction, the knots, gamma1, the covariance matrix; no unnamed matrices)
- `.pex_curve_landmarks()` [L471–490]: A curve's median in its unit (NA when it stays above 50% to the horizon) and its survival at the end of the horizon, on a grid of 201 times; error if the survival is not a number
- `.pex_curve_made_text()` [L495–521]: The card's note: name, label, unit, another software's converted values (D204), median (also in years) or survival at the horizon, fixed parameters without a covariance matrix
- `.pex_curve_choices()` [L526–545]: The choices of *Curve*: the curve made from its parameters ("parameters") first, then the converged fits by AIC
- `.pex_fit_ui()` [L547–1075]: The nav panel: Data (file or published curves, the latter with the digitiser `.pex_dg_ui()`), Fit (name, *Cure fraction* `fit_cure`: none, mixture or non-mixture, groups, distributions, spline scales `fit_spline_scales` and knots `fit_spline_knots` (hidden with a cure model), clock, table, plot with *Plot* `fit_plot_type`: survival, hazard or log cumulative hazard), *A curve from its parameters* (`pc_*`: name, distribution, unit, clock in a Markov model, cure model, link and theta (not for splines), each distribution's S(t) and boxes, a spline's knots and coefficients, covariance matrix, note, plot), Add to the model (*Group* hidden for the curve made from its parameters)
- `.pex_fit_server()` [L1082–2244]: The page's logic (file and line numbers, a bad file clears the last one, time or event columns of numbers with commas refused, groups that keep the user's ticks, rebuilds, fits (each spline scale ticked with each number of knots ticked, none with a cure model; cure models with `fit_cure`; the formulas table then has each group's cure fraction with its 95% interval), adding parameters or placing a formula in one undo step, selects kept in step with the model; the card *A curve from its parameters*: `pc_software` offers each parametrisation's distributions (D204), boxes read in the card's order, a model without a time horizon and a survival that is not a number refused, the curve made by `pex_survival_curve()` kept until replaced and first under *Curve*, its note and plot following the time horizon); `fit_plot` and `pc_plot` drawn by `.pex_readout_plot()` with their lines under them (D123); returns `data`, `rebuilt`, `fits`, `curve`, `digitizer` (`.pex_dg_server()`), `session_part()` and `restore()` (the page in a saved file and back, fitting again through `fit_now()`; D77)
- `.pex_fit_session_inputs` [L2249–2261]: Page 6a's inputs a saved file keeps, by kind (D77)
- `.pex_parse_external()` [L293–308]: The external survival typed on page 6a (D301): a line per time, "time, survival, SE" and optionally ", group"

**`R/pex_app_digitize_f.R`** — Step 6a's digitiser: a Kaplan-Meier curve read off its figure, which stays in the browser (`pex-digitize.js`, D128)
- `.pex_dg_clicks` / `.pex_dg_boxes` [L7–11]: The four clicks that set the axes and the four boxes of their values, in the prompts' and messages' words
- `.pex_dg_ui()` [L16–58]: The section *Read the curve off its figure*: mode `dg_mode` (axes, trace, add, remove), boxes `dg_t1`..`dg_s2`, prompt `dg_prompt`, `div.pex-digitizer` (bar of `data-pex-dg` buttons, scroll view with `img.pex-dg-img` and `svg.pex-dg-overlay`, pointer line), `dg_undo`, `dg_clear`, `dg_put`, note `dg_note`; no file input
- `.pex_dg_map()` [L69–116]: The affine map from the axes' four clicks (pixels) and typed values: `a`, `inverse`, `origin`, `pixel` (a pixel's size on each axis), `digits` (one decimal more), `top` (100 for percentages), `time_range`, `time_axis` (the survival where the time axis lies); refusals in order (missing click, number, same values, survival outside 0 to 100, clicks under 10 pixels apart, axes under 80 degrees)
- `.pex_dg_values()` [L119–121]: Times and survivals of points in pixels
- `.pex_dg_box()` [L130–178]: The box's text from the points: refusals with the condition's `point` (no points; time left of 0, survival above the top or below 0 by over 2%; time 0 more than 2% below the top), moved onto the axes, rounded, time 0 at the top, ordered, repeats left out; `n`, `moved` (points outside by more than half a pixel), `repeated`, `percent`, `values`
- `.pex_dg_put_note()` [L181–200]: The note of points put in the box (counts, ranges, Percentages, moved and repeated points)
- `.pex_dg_region()` [L210–235]: The pixels a trace looks at, c(x0, y0, x1, y1): 3 pixels inside the axes, 10% past the second time, 3% above the top of survival; refused unless time goes right and survival up, when the time axis is turned by more than half a degree, or under 20 by 20 pixels
- `.pex_dg_trace()` [L252–398]: The step function traced from the browser's runs of the curve's colour (per column, as numbers or Shiny's lists): checks the runs, the click (in the region, on a run), the line's width; starts at the run clicked, or beside a long one at the level most short runs there share; follows the curve right and left (levels on short runs; long runs as drops, chained side by side and across another curve's line, or as marks; gaps crossed); isotonic levels; `steps` (x0, x1, y), `stopped` (left, right) and `foot` (x of a last drop out of the region's bottom, or NA)
- `.pex_dg_steps_points()` [L406–429]: Points of a traced step function, in pixels: each step ends at its drop, half way to the next; steps ending by time 0 left out, a first step past it starting at time 0; with `foot`, the last step ends there over a point at survival 0
- `.pex_dg_trace_note()` [L438–459]: The note of a trace: times, drops (points less one, halved), points added and already there; where it stopped going left below 98% of the top, and going right
- `.pex_dg_click()` / `.pex_dg_size()` [L464–484]: A click (`xy`, `r`, 8 when not positive) within the image, and an image's size (positive whole numbers), from the browser, or NULL
- `.pex_dg_server()` [L489–690]: The digitiser's logic: state (image, axes, next axis, points, undo of the last 100, refused point), a new image starting afresh with *Set the axes* chosen, axes clicks (a fifth starts anew), *Click points* chosen when the axes become usable with their four clicks (by a click or a box), add, remove within reach, a trace (`dg_trace`, only in *Trace a curve*: points added as one change but those within a pixel of others; its foot where the time axis lies at survival 0; a click in *Trace a curve* without a region notes the error, or says to click again), undo, clear, Put (`rb_points`, `rb_percent`, note; each Put marks the point it refuses, and no other), prompt (in *Trace a curve*, the region's error or the points), and the "pex-digitize" message of what to draw (with the region in *Trace a curve*); returns `state`

**`R/pex_app_samples_f.R`** — 5. Parameters' panel *Samples for the PSA*: sets of samples added from files and removed (D127)
- `.pex_samples_panel()` [L6–44]: The accordion panel (expert-only with the correlations' option): table of sets `smp_table`, *Remove the set* (`smp_remove_set`, `smp_remove`, shown with sets), file `smp_file` and its note, set name `smp_set` (blank: the file's name), base-case values `smp_value` (keep, mean, median), `smp_add`, note `smp_note`
- `.pex_samples_file()` [L50–62]: A file of samples read by `.pex_read_data_file()` with one column allowed (a gap between its values refused when it has no rows' names), with each row's line in attribute `lines`
- `.pex_samples_columns()` [L69–107]: The file's columns named after parameters as a matrix `samples`, the others `left_out`; refusals name the column and the file's line of a missing, infinite or non-numeric value, or say that no column is named after a parameter
- `.pex_samples_file_note()` [L110–123]: The file's note: samples (rows) and columns read, the columns taken and those left out
- `.pex_samples_set_name()` [L126–129]: A set's name from the file's name without its extension, or "Samples"
- `.pex_samples_added()` [L133–147]: The note of a set added or replaced: its parameters, samples, and their distribution and base-case values; `fixed`: the parameters a replaced set no longer has
- `.pex_samples_server()` [L152–263]: The panel's logic: the file read with one column allowed (a blank line between its values refused), Add (`pex_set_samples()` in one undo step, parameters' and correlations' grids shown again, the replaced set's parameters that the file lacks named), Remove (the parameters left fixed named), notes kept only for the model they were made for; the samples and the parameters' names in `reactiveVal()`s that change only when they do, for the remove select, `smp_has_sets`, the file's note and the table of sets (`.pex_samples_summary()`, 4 significant digits)

**`R/pex_app_external_f.R`** — The PSA page's panel *A PSA made elsewhere*: a PSA's samples read from files of costs, effects and parameters and shown by `pex_psa()` (D137)
- `.pex_external_file()` [L10–22]: A file of samples read with rows' names left out, and a first column numbering the samples (1 to n, or 0 to n - 1, n >= 2) left out; `values` and the column `left` out
- `.pex_external_names()` [L25–27]: The first ten names, then how many more
- `.pex_external_file_note()` [L31–44]: A file's note: its samples (rows), columns and their names, and the columns left out
- `.pex_external_message()` [L48–62]: `pex_psa()`'s messages in the panel's words (its files and boxes)
- `.pex_external_note()` [L65–84]: The note of the PSA made: samples, strategies, parameters (those fixed) and the willingness to pay
- `.pex_external_psa_note()` [L87–91]: The PSA page's note on a PSA made elsewhere, naming its files and why the report and the methods leave it out
- `.pex_external_panel()` [L96–133]: The accordion panel, closed at first: files `ext_cost`, `ext_effect`, `ext_parameters` (`ext_files`, drawn again by *Clear*), their notes, *Names of the strategies*, comparator, willingness to pay, currency, *Use these samples* and *Clear*, the note `ext_note`
- `.pex_external_server()` [L139–229]: The panel's logic: each file read as it is chosen (the last note forgotten), the comparator's choices from the names given or the files' columns, *Use these samples* (`pex_psa()` with the PSA page's seed; the PSA kept in `psa_res()` with version NA and the files' names), *Clear* (the files and notes, not the PSA)
**`R/pex_app_engine_f.R`** — The web version's simulation engine (D181): read from the site's folder `wasm`, installed at the first Run of a visit
- `.pex_web_engine_info()` [L18–33]: the folder's `engine.dcf` (download from the address the browser gives): NULL unless one row of this version with a positive size; `repo` without a final slash, `size` in whole MB
- `.pex_web_engine_install()` [L39–50]: `webr::install("PExEasy")` from the folder (by name), then the namespace and option `pexeasy.web_engine`; NULL or the message of a failure
- `.pex_web_sim_note()` [L54–58]: a simulation's note in the web version: Run runs it in the browser, the first run downloading the engine's size; `.pex_web_run_note` without an engine

**`R/pex_app_guided_f.R`** — The guided view, an adaptation of the expert view (D85)
- `.pex_guided_text` [L14–226]: The guided notes, paragraphs per step or page (16 keys: start ... export)
- `.pex_guided()` [L229–235]: A guided note `div.pex-guided[data-pex-guide]`, title then paragraphs; text only (no input, button or link); unknown key = error
- `.pex_expert_options` [L238–250]: The five expert-only options (discount_timing, correlations (also sets of samples), value_of_information, r_script, accumulate) with reasons
- `.pex_expert()` [L254–259]: Marks a tag expert-only (class `pex-expert`, `data-pex-option`): hidden in the guided view, never removed
- `.pex_expert_options_used()` [L265–286]: The expert-only options a model uses (sets of samples among them), with where they are, for the Status panel (and the EVPPIs' standard-error box, `evppi_se`, which the downloads follow)
- `.pex_view_switch()` / `.pex_welcome()` [L290–334]: The Guided/Expert switch (plain buttons, `data-pex-view`) and the first-visit dialogue `#pex-welcome` (the web version adds that models stay on the computer, D152; it closes without a choice, keeping the expert view, D85); `pex-app.js` sets the view from the cookie `pexeasy_view`

**`R/pex_app_wizard_f.R`** — *Build a model step by step*: the answers' helpers and checks
- `.pex_wizard_shapes` [L20–26] / `.pex_wizard_cycles` [L29–33]: The four common shapes of states (alive or dead; healthy, sick or dead; stages; cancer) and the four cycles (label, text, length in years, unit)
- `.pex_wizard_doubling` [L38–38] / `.pex_wizard_max_age` [L47–47] / `.pex_wizard_tol` [L98–98] / `.pex_wizard_review_people` / `.pex_wizard_web_review_people` [L102–103] (10,000; 1,000 on the web, D181) / `.pex_wizard_max_weeks` [L107–107] / `.pex_wizard_max_rate` [L112–112] / `.pex_wizard_review_events` [L116–116] / `.pex_wizard_review_min` [L117–117]: The 8 years in which death from other causes doubles (Finch, Pike and Witten 1990), the lifetime's age 100, the rounding allowed in the sums of moves, the most people step 8 simulates (10,000), the longest drop in quality of life (52 weeks, D163), a simulation's most events a year (52, D164), and step 8's most event draws (1e5) and fewest people (100)
- `.pex_wizard_doubling_years()` [L42–44]: step 3's years in which death from other causes doubles, else 8 (D192)
- `.pex_wizard_life_table()` [L55–69]: step 3's life table used itself (D237): q at ages 0 to 100, from the age at the start with its mix of men and women, below it from birth; NULL if unreadable; `.pex_wizard_table_draw()` [L76–80]: the simulation's draw `qpiecewise(runif(1), 0:100, c(rates), from = age, hr)`; `.pex_wizard_table_risk()` [L92–95]: 100 q at the age at the start
- `.pex_wizard_id()` [L124–128]: A number box's id: prefix and each name's UTF-8 bytes in hexadecimal, so a value follows its states and strategies
- `.pex_wizard_unique()` [L134–148]: Names made unique in order ("_2", "_3") within a number of characters; a name in `taken` or ending in `.pex_warden_suffixes` also takes "_k" (D164)
- `.pex_wizard_latin1` [L152–156] / `.pex_wizard_ascii()` [L159–168]: Accents taken off U+00C0 to U+00FF by the code's own table, the same in every locale (× and ÷ dropped)
- `.pex_wizard_key()` [L176–184]: The part of parameter names for a state, strategy or event: lower-case ASCII letters and digits, others "_", at most 20 characters, unique; none left, or one ending in a WARDEN suffix, gives kind + position
- `.pex_wizard_finite()` [L187–187] / `.pex_wizard_none()` [L191–193] (NULL or NA, not NaN: NaN is a box whose text is not a number) / `.pex_wizard_num()` [L196–198] / `.pex_wizard_and()` [L201–204] / `.pex_wizard_living()` [L207–207] / `.pex_wizard_pid()` [L210–210] (a parameter's id from its kind and names): Small helpers
- `.pex_wizard_reached()` [L215–221] / `.pex_wizard_arriving()` [L369–372]: The states that people arrive in (a move above 0 of step 4, death with death from other causes), in their order; "arriving in Y", or "dying (Dead)" for the last state (D163)
- `.pex_wizard_curves()` [L228–237] / `.pex_wizard_curve_problem()` [L244–292]: A partitioned survival model's curves, one per living state (`still`, `leave`, the numbers at the two times), and the problem with step 4's times and numbers (D195)
- `.pex_wizard_up()` [L343–359] / `.pex_wizard_followed()` [L364–366]: The moves with a number above 0 in a year after the first (`number`) or in the first (`first`, NA where blank), in the order of the states; the states whose moves differ in the first year (D165)
- `.pex_wizard_happening()` [L375–377] / `.pex_wizard_event_rates()` [L385–403]: The events with a rate above 0 in some state, in step 2's order; each event's yearly rate in each state and strategy (rate × the strategy's rate ratio), rows above 0 (D164), for the people with none of the characteristics, with every one that raises it (`"highest"`) or on average (`"average"`, D166)
- `.pex_wizard_raising()` [L407–410] / `.pex_wizard_people_with()` [L414–416]: The characteristics that raise an event (rate ratio above 1); "people with the characteristic(s) X and Y" (D166)
- `.pex_wizard_tidy()` [L420–518]: The answers with typed data frames (moves, event rates, effects, event rate ratios, strategy costs, drops at the start, on arriving and at events, first-year moves, characteristics' effects), named numbers (costs, one-off and event costs, qualities of life, characteristics' shares and ratios of other death, the years that strategies' effects and yearly costs last), `events`, `traits` and `type` ("markov" when none); a tree's `nodes`, `chances`, `branch_costs` and `leaf_qalys` (D202)
- `.pex_wizard_n_cycles()` [L521–524]: The horizon's number of cycles, rounded as D64's dialogue rounds
- `.pex_wizard_effect_shares()` [L530–539]: Each cycle's average share of a strategy's effect: 1 in full, falling evenly to 0 over its fading years, 0 after (D167, 11.31)
- `.pex_wizard_names()` [L544–557] / `.pex_wizard_repeat()` [L560–564]: A problem with the names of states, strategies or events; the first repeated pair
- `.pex_wizard_drop_problem()` [L568–585]: A drop in quality of life's problem (from 0 to 1, 0 to 52 weeks, a drop needs its weeks and weeks their drop), or NULL
- `.pex_wizard_checks` [L589–1400] / `.pex_wizard_check()` [L1403–1408]: Each step's check, a message that says what to change ("Step k. ..."), or NULL; a simulation (step 3: type, ages' SD, other death below 100, horizon at most 100 years, people 1 to 1e6, no cycle; step 4: moves out of a state below 100; step 5: no Markov sums); step 6's one-off costs and step 7's drops; events (D164): names (step 2), rates in living states, at most 52 a year in a simulation (step 4), rate ratios (not of the first strategy; at most 52 a year with them in a simulation, step 5), costs (step 6), drops and their overlap within a year (step 7); first-year moves (D165): from a living state to another, 0 to 100, given once, a state's first-year total at most 100 (below 100 in a simulation), and step 5's Markov sums in both periods; characteristics (D166): names (step 3; refused in a Markov model), shares 0 to 100 given for each, ratios of 0 or more of the moves that happen, of death from other causes and of the events that happen (step 5), at most 52 events a year and drops that fit in a year for the people whose characteristics raise an event most (steps 5 and 7); years of effect and of yearly costs (D167): above 0, given once, none for the first strategy's effect (steps 5 and 6), and step 5's Markov sums also in the cycle in which an effect ends
- `.pex_wizard_table_parts()` [L84–88]: The ages and yearly rates of the life table `tb` as a formula writes them: `times` and `rates`
- `.pex_wizard_numbers()` [L328–336]: Numbers written one after another, separated by commas or spaces, such as a spline's gammas: NaN in place of what is not a number

**`R/pex_app_wizard_models_f.R`** — The step-by-step builder: the models made from the answers
- `.pex_wizard_model()` [L13–24]: The model of the answers: checks of steps 1 to 7, then `.pex_wizard_parts()` and the Markov model or the simulation; a tree's own checks and model (D202)
- `.pex_wizard_parts()` [L45–445]: What both kinds take: names, keys, the moves above 0 in either period, the states they follow (`followed`), the hazard ratios other than 1, strategy costs, the parameters holding each question and answer (`pars`, ids in `name`; first-year moves `p_first_*`; a simulation adds `age_sd` and `horizon`; one-off costs `c_start_*`, `c_arrive_*`, drops `u_drop_*`, `drop_weeks_*`; events `rate_*`, `rr_*`, `c_event_*`, `u_drop_event_*`, `drop_weeks_event_*`), names kept off WARDEN's, the one-off values (`start_cost`, `arrival_cost`, `start_qaly`, `arrival_qaly`) and the events' (`ekey`, `happening`, `ev`, `ee`, `event_rate(s, e, x)`, `event_cost`, `event_loss`), and the characteristics' (`share_*`, `hr_<c>_*`, `hr_<c>_other_death`, `rr_<c>_*`; `traits`, `tkey`, `te`, `tother`, `tee`, D166), and the years that strategies' effects and yearly costs last where they change something (`years_effect_*`, `years_cost_*`; `effect_years`, `cost_years`, `lasting`, `ef`, `skey`; `event_rate(s, e, x, share)`, D167)
- `.pex_wizard_ranges()` [L461–573]: Each parameter's range for the sensitivity analyses (D200): `a$ranges` either way within its limits, beta-PERT and DSA values; durations, ages, death from other causes, horizon and curve times fixed; curve readings split at their midpoint; tops pulled by bisection where moves out of a state (with hazard ratios and fades) or events (52 a year, drops) would break the checks
- `.pex_wizard_ranges_note()` [L578–590]: The description's sentence on the ranges, or the old "Next: give each parameter's uncertainty" without them; `tree` leaves out the numbers that stay fixed
- `.pex_wizard_markov()` [L595–949]: The Markov model (transitions converting the yearly numbers to the cycle with `rescale_prob()` for one way out, `rescale_competing()` for two or more, hazard ratios by `apply_hr()` of a way alone before `competing_prob()` (D179), death from other causes first and doubling with age, costs a year times `cycle_length`; one-off values as `start_values` per strategy and `entry_values` in every strategy, cost category `one_off`; events as expected values in each state: utility less their yearly losses, their yearly costs in category `events`, a row per strategy only where rate ratios differ; first-year moves as `ifelse(time_in_state < 1, ...)` in states tracked for a year's cycles plus one; effects and yearly costs that end (D167): calculations `effect_share_*`/`cost_share_*`, the share of each cycle before the end, weighting hazard ratios (`1 + (hr - 1) * share`), rate ratios and yearly costs)
- `.pex_wizard_text()` [L953–953]: A name as an R text in a formula (double quotes, escaped quotes and backslashes), for the builder's state item (11.102)
- `.pex_wizard_simulation()` [L985–1977]: The simulation (D162): calculations `rate_other_death`, `r_*` (a state's leave rate shared by the numbers of its moves; `r_first_*` in the first year) and `rr_max_*` (an event's highest rate ratio, at least 1), items (age drawn from a normal kept in 0 to 100, Gompertz time of other death, utility, care, treatment, `one_off`, `one_off_qaly`, `events`, `rate_*` and `n_*` per event), events `start`, `to_*`, `year_in_*` (a year after arriving: the moves drawn again at their later rates), `other_death`, `horizon_end` and one per event, reactions with rows per strategy where they differ (`qexp(runif(1), rate)` times a hazard ratio; pending moves removed; one-off values set at the start, at each arrival and at death of any cause; events drawn at the highest rate in the state, kept per strategy by `runif(1) < rr / rr_max`, re-drawn after each and on each move, stopped where they do not happen), outcomes (the one-off and event ones instant, `n_*` of kind other); item `state` (the name of each person's state, set at the start, on arriving and at death; `settings$state_item`, D176, 11.102); characteristics (D166): patient items `has_*` (drawn after the age, before the time of other death, shown in the patient table) and `hr_person_*`, `hr_person_other_death`, `rr_person_*` (products of `ratio^has_*`) multiplying the rates of the moves, of other death and of the events; effects and yearly costs that end (D167): item `hazard_draw` (a move drawn as the cumulative hazard of an exponential of rate 1, with the hazard ratio for the years of effect left), rate ratios as `ifelse(time < years, rr, 1)`, event `treatment_end` and arrival costs `ifelse(time < years, c, 0)`; fresh names avoid each other and WARDEN's
- `.pex_wizard_paths()` [L1984–2016] / `.pex_wizard_choices()` [L2041–2082]: The prompts both reviews share: step 4 (nobody dies, reaches, leaves, dies directly) and steps 5 to 7 (hazard ratios, a strategy that changes nothing (one-off values at the start, and costly events' rate ratios, count as a change), no cost of care, qualities of life)
- `.pex_wizard_trait_prompts()` [L2120–2144]: Step 5's prompts on a characteristic that nobody has, that changes no risk or that everybody has (D166)
- `.pex_wizard_duration_prompts()` [L2149–2169]: Steps 5 and 6's prompts on years of effect of a strategy with no ratio other than 1 and years of yearly costs of a strategy with none (D167)
- `.pex_wizard_event_prompts()` [L2088–2113] / `.pex_wizard_by_step()` [L2172–2174] / `.pex_wizard_events_fact()` [L2179–2184]: The events' prompts (in no state, a rate ratio of 0 or above 1, no cost and no drop); prompts sorted by their step; "; events per person: ..." for a strategy's facts (D164)
- `.pex_wizard_own_chance()` [L2021–2029]: A move's formula as its own chance, as if it were the only way out of its state: the first of competing_prob()'s chances, and rescale_competing() alone, as the builder writes its moves (D186)

**`R/pex_app_wizard_ui_f.R`** — The step-by-step builder: the review, the answers and its pages
- `.pex_wizard_review()` [L9–232]: A Markov model's step 8: facts for each strategy, undiscounted (both periods' moves; years lived and in full health, when half have died, the share alive at the end, years in each state, events per person from the answers, with a strategy's rate ratios only while its effect lasts, D167, average cost) and prompts on unusual answers, each naming its step, sorted by step; `age`, the age at the start from the answers (NA if none), decides the lifetime prompt
- `.pex_wizard_review_sim()` [L241–435]: A simulation's step 8 from its answers and a run (NULL on the web until the engine is installed; `engine` kept, with no run, for the button that installs it, D181): facts (years lived, shares dying of the disease or of other causes and alive at the end, events per person from `n_*`, average cost; on the web, the average stay in each state, taking both periods' rates, for the people with none of the characteristics), a note on where they come from, and prompts (alive at the end, a QALY difference within twice its standard error for the people of step 3, then the shared, event and characteristic prompts, sorted by step)
- `.pex_wizard_review_patients()` [L443–458]: Step 8's number of people: at most 10,000 (1,000 on the web) and the people of step 3, fewer when events are frequent for the average person (about 1e5 event draws, at least 100 people; D166)
- `.pex_wizard_try()` [L464–483]: The model built, run and reviewed, or the message that stops it; a simulation runs `.pex_wizard_review_patients()` people, on the web only once the engine is installed (`engine`, the site's, for the review's note and button; D181); a tree's review (D202)
- `.pex_wizard_answers()` [L489–726]: The dialogue's answers read through `get(id)`: blank boxes left out, text that is not a number NaN, tables in the order of the states and strategies; `wz_type`, and for a simulation `wz_age_sd` and `wz_patients`; one-off costs and drops only of the rows shown (a drop row with both boxes blank left out, one blank box 0); first-year moves (`wz_fy`); events (`wz_events`, `wz_ev`) and, for the events that happen, `wz_rr`, `wz_ce`, `wz_de`/`wz_we`; a simulation's characteristics (`wz_traits`, `wz_ts`, `wz_th`, `wz_to`, `wz_tr`, D166); `wz_structure` and a tree's `wz_branches`, `wz_tp`, `wz_tc`, `wz_tq` (D202)
- `.pex_wizard_number()` [L731–734] / `.pex_wizard_field()` [L745–749] / `.pex_wizard_value()` [L752–752] / `.pex_wizard_table()` [L756–766]: Number boxes (class `pex-wz-number`, read by `pex-app.js`'s binding, the question as accessible name), a box with its question, the value shown again, a table of boxes
- `.pex_wizard_curves_ui()` [L1014–1032] / `.pex_wizard_events_ui()` [L1036–1055]: Step 4 of a partitioned survival model (`wz_cs1`, `wz_cs2`; the times `wz_ct1`, `wz_ct2` are in the dialogue) and the events' table shared with the Markov step 4 (D195)
- `.pex_wizard_moves_ui()` [L773–823] / `.pex_wizard_effects_ui()` [L1061–1151] / `.pex_wizard_traits_ui()` [L1156–1227] / `.pex_wizard_costs_ui()` [L1234–1295] / `.pex_wizard_utilities_ui()` [L1301–1343] / `.pex_wizard_review_ui()` [L1346–1377]: The tables of steps 4 to 7 (step 4 adds the first-year moves in a section that opens on a click, `wz_fy`, and the events' rates, `wz_ev`; step 5 their rate ratios, `wz_rr`, the years each strategy's effect lasts, `wz_ye`, and a simulation's characteristics' shares and ratios, `wz_ts`, `wz_th`/`wz_to`, `wz_tr`; step 6 the years each strategy's yearly costs last, `wz_yc`, the one-off costs, `wz_c0`/`wz_ca`, and the events' costs, `wz_ce`; step 7 the drops, `wz_d0`/`wz_w0`, `wz_da`/`wz_wa` and `wz_de`/`wz_we`) and the review of step 8 (with a simulation's note; its closing note says whether the numbers have ranges); a tree's steps 4, 6 and 7 go to its own tables (D202)
- `.pex_wizard_ui()` [L1382–1710]: The modal (`engine`: the site's simulation engine, texts by its state installed/offered/none, D181): eight steps in a hidden tabset `wz_step`, inputs `wz_*` (step 2's `wz_events`; step 3's `wz_traits` in a simulation; step 5 *What changes the risks*; step 3's `wz_type` shows the cycle or the simulation's boxes through conditional panels; the web says it does not run simulations; step 2's `wz_structure` chooses a decision tree, `wz_branches`, and hides the other panels, D202), message `wz_error`, footer Cancel, Back, Next and Create in conditional panels
- `.pex_wizard_server()` [L1717–1876]: The dialogue's logic (`engine`: `info()`/`ready()` from `.pex_server()` on the web; step 8's `wz_engine_run` installs and runs, D181; open, states following the shape until edited, Next checking each step, the review at step 8 with a progress bar and step 7's message removed at once, Create through `replace_model()`); returns `step`, `error`, `review`
- `.pex_wizard_move_curves_ui()` [L933–1009]: Step 4 of a simulation, in a section that opens on a click (open when it holds a curve): the moves given by fitted curves in place of yearly numbers (L42), each with its distribution, its two param..
- `.pex_wizard_fit_boxes()` [L835–926]: The boxes of step 4 that a curve fitted on the Fit page fills for the move from `from` to `to` (L42, round 8): its distribution, its parameters in years (a fit in months, weeks or days converted: a..
- `.pex_wizard_text_box()` [L738–742]: A text box for numbers written one after another, such as a spline's gammas (L48), with the text it held, or the number sent to it

**`R/pex_app_wizard_tree_f.R`** — A decision tree built step by step (D202)
- `.pex_wizard_tree_nodes()` [L15–30]: Step 2's lines as branches and their parents by indentation (tabs as two spaces)
- `.pex_wizard_tree_leaves()` [L33–33] / `.pex_wizard_tree_boxed()` [L36–36] / `.pex_wizard_tree_where()` [L39–41]: The ends of the tree, the branches with a box in step 4 (all but each point's last) and a point's words
- `.pex_wizard_tree_reach()` [L48–65]: Each strategy's chance of each branch from its point (the last the rest) and of reaching it from the start
- `.pex_wizard_tree_checks` [L69–173]: The tree's checks of steps 1 to 7: two branches at the start, unique names, no point with one branch; chances 0 to 100, once each, the boxed ones at most 100; costs of 0 or more and the currency; QALYs of the ends, the threshold and the ranges
- `.pex_wizard_tree()` [L181–268]: The tree: root *Start* (unique) with each strategy's cost, parameters `cost_<s>`, `p_<s>_<branch>` (the last branch `C`), `c_<branch>`, `qaly_<branch>` with their questions and answers
- `.pex_wizard_tree_ranges()` [L276–296]: Ranges as D200's, chances at most 1 and each point's boxed tops pulled linearly to a sum of at most 1
- `.pex_wizard_tree_review()` [L300–332]: Step 8: each strategy's cost, QALYs and share at each end; prompts on a strategy like the first, an end nobody reaches, no costs, no QALYs
- `.pex_wizard_tree_chances_ui()` [L336–356] / `.pex_wizard_tree_costs_ui()` [L360–382] / `.pex_wizard_tree_qalys_ui()` [L385–398]: Steps 4, 6 and 7 of a tree (`wz_tp`, `wz_c0`/`wz_tc`, `wz_tq`)

**`R/pex_app_grid_f.R`** — Grid data for the app
- `.pex_named_sections` / `.pex_formula_name_sections` / `.pex_des_name_sections` / `.pex_id_sections` / `.pex_matrix_sections` [L17–24]; `.pex_tree_grids` [L27–27]: a decision tree's two grids of node values (the branches' probabilities; the costs and effects at the nodes); `.pex_strategy_sections` [L30–31]: the sections with rows by strategy, which renamed, deleted, added and copied strategies carry; `.pex_formula_columns` [L34–40]: the formula columns that renames rewrite; `.pex_section_grids` [L42–42]: the grids that show a section, where they are not its own (a tree's node values)
- `.pex_col()` / `.pex_grid_columns()` / `.pex_grid_values()` [L50–393]: Column specs (selects with `labels` for stored values, `counts` (a choice that keeps a row) `initial` (a new row's choice) and `names_of` (a select of the names in a column of the grid's own rows, which the browser follows as they are edited: a node's parent, D119); simulation grids: events, resources (kind units/shared), items, reactions (release targets: resources of units), outcomes; the scenario settings of a simulation are the discount rates; the states grid of a partitioned survival model has no share at start or time tracking; the scenario *Change* column offers parameters, calculations and settings; the correlation columns offer parameters with a distribution; the observed survival grid offers the strategies and "Overall survival" plus the alive states but the last; the budget grid offers the strategies); `.pex_grid_states()` [L400–408]: rows of a matrix grid (curves: alive states, plus a dead state that has a curve)
- `.pex_grid_get()` [L410–420] / `.pex_grid_get_matrix()` [L422–472]: Model section to grid rows (`.id` column for `.pex_id_sections`)
- `.pex_grid_rows()` / `.pex_grid_fail()` [L475–481]
- `.pex_grid_bad_number()` [L488–501]: Refuse text that is not a number in every number column (D37), in the words of the grid's labels
- `.pex_grid_bad_starts()` [L505–513]: Refuse starts of the parameters to calibrate that are not numbers separated by spaces or semicolons
- `.pex_grid_set_subgroups()` [L875–909]: subgroups grid edits by row id (names given and unique; renamed subgroups keep their value rows, deleted ones lose them)
- `.pex_grid_set()` [L515–554] / `.pex_grid_set_named()` [L556–725] (`follow()`: observed survival follows renamed states and strategies and goes with deleted ones, the budget renamed and deleted strategies) / `.pex_grid_set_formula_names()` [L769–869] / `.pex_grid_set_matrix()` [L970–1018]: Grid edits to the model (renames cascade by row id; the states columns a partitioned survival grid hides keep their values; clean parameter/calculation/table renames rewrite formulas, scenarios and subgroup values and return `changed` sections, names moved between rows do not; reserved cost category names refused; a tree's grids replace only the rows of the nodes they list)
- `.pex_grid_spread()` [L1025–1046]: The cells an edit of one strategy's matrix grid changed (rows compared by key columns before and after), set the same or cleared in every other strategy (D217)
- `.pex_grid_renames()` [L733–745]: the clean renames of a named section (shared); `.pex_grid_row_ids()` [L748–753]; `.pex_grid_reserved()` [L757–759]: reserved names by type; `.pex_grid_set_des_names()` [L920–968]: items, events and resources (renames reach item and reaction formulas, reaction targets and events, outcome items, and event names in `get_event()`/`has_event()`; a resource reaches formulas and release targets); strategy renames also rename reactions' strategy and the names compared with `strategy`, deletions remove a strategy's reactions
- `.pex_copy_strategy()` [L1052–1063]: Adds a strategy as a copy of another (description and all its matrix rows, curves included; D61)
- `.pex_grid_input()` [L1068–1073]: Parse the JSON sent by the grid: rows, context, the edit's `nonce` and the `version` of the rows it edits (each `NULL` unless one number)

**`R/pex_app_f.R`** — Shiny app: starting it, links, dialogues, new models, pasted tables, saving and restoring inputs
- `run_pexeasy()` [L40–43] / `pexeasy_app()` [L47–56] *(exported)*: Launch or build the app (needs shiny >= 1.11.0, bslib, jsonlite)
- `.pex_matrix_guess()` [L407–414]: the parameter each foreign name of a pasted matrix probably stands for (D244); `.pex_matrix_map_id()` [L417–417]: the id of its list
- `.pex_github_repo` / `.pex_site_url` / `.pex_contact` / `.pex_universe_url` [L61–66]: the repository and the website, both in DESCRIPTION's URL, the project's address, DESCRIPTION's maintainer's (tests), and the owner's R-universe, which the dialogue installs from (GitHub's line kept); `.pex_web_run_note` [L71–73]: where a simulation's results would be, in the web version; `.pex_share_warning` [L77–81]: the note shown with each link, before it can be copied (D73); `.pex_about_card()` [L87–136]: the Help page's card *About PExEasy* (the version, how each version handles data, no warranty, who made it, GitHub's Issues and the project's address as a `mailto:` link, and the GPL notice; every link in a new tab, G1; D152); `.pex_run_elsewhere_dialog()` [L144–185]: *Run this simulation on your computer* (`dl_json_run`, `dl_r_run` and the lines of R that run them, D146; `why`: its first paragraph, D182); `.pex_new_model()` [L200–258]: Starter template; `.pex_lines()` [L263–267]: names in a text box, one per line; `.pex_skeleton_model()` [L273–312]: outline of a new model from the dialogue's answers (stops with plain messages; Markov: transitions to themselves; PSM: no curves; D64); `.pex_stop_repeated()` [L315–321]; `.pex_skeleton_des()` [L355–399]: outline of a new simulation (first event at 0, the last one, death, at a formula to enter and ending it; utility and cost outcomes); `.pex_skeleton_tree()` [L328–348]: outline of a new decision tree (the first node the root, the others its branches, the last with the probability `C` in every strategy; D119); `.pex_parse_matrix()` [L427–494]: a covariance or correlation matrix pasted as text, or one triangle of it completed by symmetry (D208) (tabs, else semicolons, commas or spaces; names in the first row and column, a top-left label ignored; rows put in the column order; D65); `.pex_parse_utilities()` [L500–514]: utilities by age pasted on the Severity card (one or two utility columns, a first row of names left out; D223);
- `.pex_templates` [L191–198] / `.pex_new_model()` [L200–258]: the templates by decision problem of *Start a new model* (D210) and the starter model of a chronic disease (D34)
- `.pex_table_cells()` [L522–555]: the cells of a pasted line (CSV quoting only for a cell that starts with a quote; other quotes kept)
- `.pex_read_subgroups()` [L567–634]: a pasted table of subgroups as the arguments of `pex_set_subgroups()` (inputs by name first, then name/subgroup, weight/share, description columns; lines named in errors; D87)
- `.pex_ci_note()` [L644–714]: Standard error from a confidence interval for a parameter, with a sentence giving the interval its distribution then has, or why there is none; `method` "fit" takes a beta's or gamma's fit to both limits and also gives the other (D60)
- `.pex_ci_description()` [L719–729]: The interval written into a parameter's description once, with how a beta or gamma standard error was found (D60)
- `.pex_session_inputs` [L735–763] / `.pex_input_values()` [L768–775] / `.pex_restore_inputs()` [L781–804]: The display and session choices a saved file keeps, by kind / their values, an unticked group as no names / saved values put back in inputs of the right kind (D83)

**`inst/pexeasy/`**: `app.R` (deploy entry), `www/pex-grid.js` (grid input binding `pexeasy.grid`; number cells marked, shown and pasted as R reads them: `NUMBER` is `.pex_number_pattern`'s text, `trimR()` trims as `trimws()`, a value that is not finite is marked, D133; a pasted block can start in any cell, lists and check boxes included; an edit sends `nonce` and the `version` of the rows drawn; `followNames()` makes a `names_of` select follow renamed names after the edit is sent, trimmed as R's `trimws()` does, and `refreshSelects()`/`fillSelect()` rebuild selects in place; a message with `echo` that answers the last edit gives only columns; a cell of an earlier drawing reports nothing; `restoreFocus()` puts typed text back, when the columns and the row are unchanged, and its cell reports it on blur; a blank row the server knows is still sent (`droppable()`), so an emptied name is refused rather than taken for a deletion; D119), `www/pex-app.js` (both versions: the view, a class on `<html>` from the cookie `pexeasy_view` (saved again at each visit), the switch and the first-visit dialogue, Shiny's `shown`/`hidden` sent to `.pex-expert` after a switch for shiny < 1.14, D85; marks `.pex-save` buttons and asks before closing while `pex-unsaved` is true; D83; answers `pex-sync` in input `pex_sync` with priority "event", D118), `www/pex-web.js` (web version only: downloads through the service worker; resolves `data-pex-site` links against the top page; the PSA's browser workers: `pex_pool_size`, message `pex-pool-run`, `newWebR()` starts webR's worker from a script in memory under the frame's embedder policy, results in `pex_pool_result`, D331), `www/pex.css` (the guided view hides `.pex-expert` and the expert view `.pex-guided`)
**`tools/pex_crossvalidate.R`**: Cross-validation (dev only): published HIV/THR/DARTH, WARDEN `run_sim()` cohort + microsimulation, heemod (incl. open cohorts for the budget impact), hesim, dampack, BCEA; skips missing packages; writes `vignettes/articles/pexeasy-validation.csv` (read by `pexeasy_validation.Rmd`); stops on any disagreement
**`tools/build_pexeasy_web.R`**: Static Shinylive web app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse` (default `docs/app`; run by the pkgdown workflow)
**`tools/build_life_tables.R`**: downloads the UN's WPP 2024 complete life tables (men, women; about 400 MB), keeps 2023's countries and areas, writes `inst/pexeasy/life_tables.rds` (integers = q x 1e8; age 100+ as 1 - exp(-m)) (D191)
**`tools/build_pexeasy_engine.R`**: `<app> <built>`: PExEasy built for webR by r-wasm's action (`.github/actions/web-engine`) copied with its imports (recursive, from repo.r-wasm.org for the R of the build, MD5 checked) into `<app>/wasm/bin/emscripten/contrib/<R x.y>/` with PACKAGES; refuses files over 25 MiB; `engine.dcf`: Version, Megabytes (not counting packages in `<app>/shinylive/webr/packages`), Packages, R (D181)
**`tools/build_pexeasy_wasm.R`**: Rscript in webR's container (the web engine action, `docker run --entrypoint Rscript`): `pak::pak("r-wasm/rwasm")`, then `rwasm::add_pkg("local::<tarball>", repo_dir, compress = TRUE)` after giving pkgdepends' `make_installed_cache()` an empty library when it has none (pkgdepends 0.9.1's download proposals otherwise stop on R's recommended packages, MASS and lattice; 11.52, D181).
**`tools/check_pexeasy_web.R`**: Checks the web version (D117): `--browsers=` (chromium, the default, firefox, webkit; others refused first); builds it in a temporary folder unless given `appdir`, writes `expected.json` with the package (`pkgload::load_all()`: HIV/THR names, ICERs as `.pex_fmt()` and PSA samples, the HIV PSA of 200 samples with the example's seed as `psa_summary` shows it, the methods' first line, the model saved after the PSA (`saved_file`: its analysis settings), a `warden_ssd` file, `.pex_des_web_refusal`), runs the JS check in each engine in turn (even after a failure), with a line of results for several, exits with 1 if any failed
**`tools/check_pexeasy_web.js`**: Node + Playwright: serves `appdir` on 127.0.0.1 (MIME types, no path outside it), in the headless engine given (`ENGINES`: chromium, the default, firefox, webkit; one it cannot start says how to install it; the service worker's requests seen only in Chromium); steps start (welcome dialogue, expert view), HIV, DSA, PSA, report and methods, model saved, link, THR, saved model opened, simulation opened (with `<appdir>/wasm/engine.dcf`, the engine installed and its ICERs as R's, 200 patients; else the dialogue's files; D146, D181), link opened; `waitUntil()` polls; console/page errors and other hosts fail at once, and each step ends with a quiet second; opening a model must not ask first (`opened()`), restores its PSA samples and, after a quiet second, leaves nothing to undo or save (`checkUnchanged()`, D118); the saved model's analysis settings must be R's; `FAILED: <step>: ...`, exit 1

**`R/pex_app_help_f.R`** — The app's help texts: the glossary, the sources of its terms, formula help
- `.pex_glossary` [L5–168]; `.pex_des_glossary` [L171–196] (desktop only); `.pex_des_formula_help()` [L312–491]: what simulation formulas can use (resource functions included)
- `.pex_help_table()` [L671–682]: two columns, the example under the meaning
- `.pex_term_sources` / `.pex_glossary_sources` [L202–285]: the glossary's sources (D309)
- `.pex_term_source()` [L288–297]: a term's source line
- `.pex_term()` [L301–309]: a label with an "i" button and popover
- `.pex_formula_help()` [L493–666]: The formula help: a table of what a formula may contain, each with an example

**`R/pex_app_widgets_f.R`** — Pieces of the app's pages: plots with their downloads and readouts, choices
- `.pex_spread_box()` [L10–12]: The box *Make my edits in every strategy* under a strategy's select (`<select id>_all`, D217)
- `.pex_plot_downloads()` [L37–44], D257); `.pex_plot_file()` [L65–91]: a plot drawn again into a PNG (300 dpi), SVG or PDF at its screen size, its reason on the page when it cannot be drawn
- `.pex_readout_plot()` [L99–163]: renders a plot through `.pex_record_readout()` (`execOnResize = TRUE`), keeps its panels and renders its line from `input$<id>_hover` and serves its downloads at its size on the screen (D257)
- `.pex_cores_input()` [L224–228]: the *Cores* box of a simulation's PSA and repeated runs (NULL in the web version)
- `.pex_weight_choices()` [L234–238]: the choices of the weight of each patient in a draw (equal weights, the patient data's variables and the weight set)
- `.pex_state_item_choices()` [L244–251]: the choices of the item that holds each patient's health state (none, the items of each patient that are not outcomes, and the item set; D176)
- `.pex_psa_scenario_choices()` [L256–260]: the PSA's *Scenario* choices ("Base case" first)
- `.pex_psa_seed()` [L265–271]: the *Random seed* box as a whole number, NULL when empty (a number that is not whole or too large stops)
- `.pex_psa_samples_file()` [L276–283]: the samples file's name, with the scenario
- `.pex_diagram_html()` [L214–220]: a diagram's box, between 80% and 125% of the SVG's `width` (D96)
- `.pex_color_key()` [L168–173]: the key of the tables' tints: formulas, uncertain inputs, results (item 199)
- `.pex_plot_alt` [L176–210]: what each of the app's plots shows, the alt text of its image for screen readers (D240)
- `.pex_parse_patients()` [L291–316]: Numbers of patients typed for repeated runs, or of people for the *Value of a study* card (`what`, `limit`; spaces, semicolons or ", "; blank = default; "1,000" and "1.000" refused; whole numbers from 1 to the limit)
- `.pex_evsi_choices()` [L322–331]: The PSA parameters a study can inform (those that vary; for counts, only those between 0 and 1)
- `.pex_grid_div()` / `.pex_intro()` / `.pex_plot_output()` / `.pex_table_div()` [L5–165]: UI helpers (`.pex_plot_output(readout = TRUE)`: the plot reports the pointer as `<id>_hover`, 100 ms throttle, with the line `<id>_readout` under it, D123, and the download links of
- `.pex_cairo()` [L51–58]: Whether R's cairo graphics load (not on macOS without XQuartz), once a session

**`R/pex_app_ui_f.R`** — The app's pages (the user interface)
- `.pex_ui()` [L3–466]: `page_navbar(fillable = FALSE)` with Build (Start has *Model type* and, in *Start from*, *Build a model step by step* (`wz_open`, D124); step 6 is *Transitions* or *Survival curves*, nav values `transitions`/`curves`, the curves step plots the curves (`cv_plot`); step 6a *Fit survival curves* is `.pex_fit_ui()`; the Strategies page has *Add a copy*; the Parameters page has a *Standard error from a confidence interval* panel), Results (incl. *Cohort trace*, *Survival* (`res_survival`, `res_survival_table`; accordion *Compare with observed survival*: `grid_observed`, `res_observed`) *Results by time horizon* and *Budget impact* (`grid_budget`, `budget_categories`, `res_budget`, `res_budget_plot`; accordion by strategy and by cost category) cards), Sensitivity (`sensitivity_tab`: DSA (`dsa`) with a *Threshold* card, Two-way (`twoway`), Scenarios, PSA); both versions since D146 (the *Cores* boxes desktop only): type *Patient-level simulation*, example `warden_ssd`, steps *3. Events*, *6. Items*, *7. Reactions and outcomes* (nav values `events`, `items`, `reactions`; the cohort steps `states`, `values`), a *Simulation* settings card, `run_sim` in the sidebar, a *Simulated patients* card (`res_des_note`, `res_des_mc`, `res_des_events`, `res_des_outcomes`, `dl_patients`); cohort-only and simulation-only parts are conditional panels on `input.set_type`; decision trees (D119): type and example `migraine_tree` in both versions, steps *3. Tree* (`grid_nodes`, `tree_strategy`, `tree_diagram`), *6. Probabilities* (`np_strategy`, `grid_node_probabilities`, `np_diagram`) and the tree part of *7. Costs and effects* (`nv_strategy`, `grid_node_payoffs`), nav values `tree`, `probabilities`; a Results card *Paths* (`res_paths_strategy`, `res_paths`); parts needing time or states in `cycles_only()` panels and wording by type in `type_text()` spans; Save and export (JSON, R script, CSV, report, methods: `dl_methods_html`, `dl_methods_md`; a full-width *Changes* card: `chg_file`, `chg_opened`, `chg_note`, `chg_table`; web only: *Share as a link*, `share_create`, `share_note`, an id-less `.pex-share` box holding the note `#pex-share-warning` above `.pex-share-url` (which names it in `aria-describedby`) and *Copy link*); the PSA tab has an EVPPI card and an expert-only *Value of a study* card (`evsi_design`, `evsi_parameter`, `evsi_parameter2`, `evsi_sd`, `evsi_n`, `run_evsi`), Help (with `.pex_about_card()`), the Guided/Expert switch, Undo/Redo buttons and a *Save* button (`dl_json_nav`; it and *Save model* have class `pex-save`); guided notes on every step and analysis page and four expert-only elements (`.pex_expert()`); footer `.pex_welcome()`; loads `pex-app.js`; web only (option `pexeasy.web`): loads `pex-web.js` and a *Guide* link (`data-pex-site`)
- `.pex_unique_accordion_ids()` [L473–528]: bslib (0.12) gives each accordion and each of its panels a random id of four digits, so a page of many panels sometimes has two with one id, and one panel's header then opens the other

**`R/pex_app_server_f.R`** — The app's server: what every page does
- `.pex_max_undo` [L6]: 100 undo steps
- `.pex_long_run_seconds` [L9]: 120
- `.pex_twoway_psa_runs` [L14]: 300,000, the most runs of a two-way PSA in the app (D203)
- `.pex_web_trial_patients` [L17]: 100, the website's timed short run of a base case over 500 patients (D182)
- `.pex_number_list()` [L24–28]: numbers typed in one box, separated by spaces or semicolons (budget dialogue, D206)
- `.pex_calibration_methods` [L30]: the Calibration card's methods, SIR included (with the box `cal_n_sim`)
- `.pex_duration()` [L39–42]: minutes or hours in words
- `.pex_grid_payload()` [L46–63]: Grid message with exact number text
- `.pex_input_key()` [L69–73]: the text of an input's value, the same for the value the app puts and the browser's report ("" for none or a non-finite number, numbers to 10 significant digits, several values sorted; D118)
- `.pex_server()` [L75–1189]: The dialogue of *Build a model step by step* by `.pex_wizard_server()`, which opens its model with `replace_model()`; model state (`model()` with default analysis settings and `analysis()` apart, joined by `full_model()` for saving, sharing, comparing and exports; `set_full_model()` after grid renames; `saved_model()` and `unsaved()`, sent as custom message `pex-unsaved`; D83), version counters (`version` for every change, `results_version` for changes that can change results; analyses store and compare the latter, so editing observed survival keeps them; `count_change()`), undo/redo stacks (`set_model()` pushes, `load_model()` clears, `step_to()`), the fit page (`fit_page <- .pex_fit_server(...)`), the model type (`type_pages` and `show_type()`: the steps of each type, the step in the place of a hidden one opened, no two-way for simulations; the `set_type` observer, D62), decision trees (D119: `tree_shown()` drops the summary's undiscounted columns; `res_paths`; `tree_diagram`, `np_diagram`; renamed nodes are answered with the nodes grid's columns only (`push_grid("nodes", echo = nonce)`), since the grid follows them itself; the dialogue's tree branch calls `.pex_skeleton_tree()`), simulations (D86: `sim_res()` keeps a run with `.pex_des_run_inputs()`, `base_run()` makes results from a current one (`ran`, `stale`), `simulate()` runs when needed, `run_sim`; `start_analysis(runs, run, size, cores)` runs the base case first and asks before analyses estimated over `.pex_long_run_seconds` (`size`: patients per run over the base case's; the time divided by `cores`; `pending_analysis()`, `confirm_analysis`); `chosen_cores()` checks `psa_cores`/`rep_cores` (1 without them, on the web); `dl_patients`; on the web (D146, D181, D182), `engine_info()`, `engine_loaded()` and `engine_ready()` (installs at the first run), `can_simulate()` (`cannot_simulate()` if `has_errors()`, `.pex_run_elsewhere_dialog()` without an engine), `web_trial()` (a timed short run before a base case over 500 patients; `pending_run()`, `confirm_run`, `run_elsewhere`, also in the analyses' long-run dialogue via `ask_analysis()`), and `web_note()` is what `need_results`, `dl_results`, `dl_patients`, the report and the methods say for a simulation without errors; repeated runs (`rep_res()`, `run_rep`, `replicate_run()`, `res_rep_table`, `res_rep_plot`; reset by `load_model()`, in the downloads when fresh); what each event changes (`rx_strategy`, `event_diagram`, `event_table` on step 7); the dialogue's `nm_patients` and `.pex_skeleton_des()`), the *Start a new model* dialogue (`nm_*` inputs, `nm_error`; `replace_model()` closes it when it opens the model at once; D64), replace-model modal (only with unsaved changes), grid observers (`push_grid()` numbers every push of a grid's rows in `versions` and resets its row ids in `ids`; an edit that carries an earlier number is refused with a message, D119), settings observers, DSA/threshold/scenario/PSA results (blank threshold range ends take the DSA values; the two-way tab's samples `tw_samples`, refused above `.pex_twoway_psa_runs`, with the PSA page's seed and sampling, its map `tw_show` and strategy `tw_strategy`, D203), the value-of-information population (`voi()`: blank people = per person, blank rate = the model's cost rate, 0 for a PSA made elsewhere; D56), the CE plane's strategy box (`psa_intervention`) from the strategies of the PSA shown, the panel *A PSA made elsewhere* by `.pex_external_server()` (D137), the PSA convergence card (`psa_conv()`, D57), the *Value of a study* card (`evsi_res()` with the PSA it was estimated from, `evsi_current()`, `voi_evsi()` per person or for the population, `run_evsi`; reset by `load_model()`, in the downloads while its PSA is current; D106), results by time horizon (`res_horizon()`, D58), results by health state (`res_by_state`, D59), calibration (D101: `targets_cmp()`, `cal_res()` with the sections at the run, `cal_current()`, `output$cal_can_use`, `run_cal`, `cal_use` one undo step; reset by `load_model()`, in the downloads while current), the budget impact (`budget_run()`; `update_category_input()` sets the category boxes, kept while the categories stay the same and shown only for two or more (`output$budget_several_categories`), `analysis()$budget_categories` NULL = all through `.pex_budget_choice()`; D72), the analysis settings (`choose()` shows the saved choice in the selects, `update_analysis_inputs()` the numbers and the repeated runs' patients on opening; `update_psa_scenario()` offers the model's scenarios, the saved one if a choice, else the base case, forced on opening; each change, `rep_n`, `rep_patients` and `psa_scenario` too, is stored by `store_analysis()` without an undo step; D83), the app's own values coming back (D118: `expect_echo()` before the app puts a value in an input whose observer changes the model or its analysis settings keeps its key with the flush's number, sent after the flush as custom message `pex-sync`; `is_echo()`, first in those observers, drops a report of a kept value and the older ones, and any other report (an edit) drops them all; the `pex_sync` observer, priority -100, forgets the flushes answered; the cycle length and unit have an observer each, sharing `set_cycle()`; the weight box is also sent while values are kept for it; the name, currency and description are sent as the browser will report them, without line breaks or with "\n"), the standard error calculator (`ci()`, D60), the *Paste a matrix* dialogue (`mx_*` inputs, `mx_error`; one undoable `pex_set_covariance()`, D65), copying a strategy (D61), the *Changes* card (`changes()` from `chg_file_model()` or else `opened_model()`, both set by `load_model()`; `read_model_file()` is shared with *Open*; D80), the checklist (`checklist()`: *Next steps* in `output$status` without step 8's tasks, also for a model with errors; `output$checklist` at step 8; D79), the guided view's note in `output$status` on the expert-only options a model uses (`.pex_expert_options_used()`, D85), outputs, downloads (`fresh()`: only analyses whose version is current go in the report and the methods; `failed_download()`: a file that says why, with a notification; `methods_download()`) Links (web, D73): `share_payload()` set by `share_create`, cleared on any model change, sent to the page as custom message `pex-share-link`; `input$shared_model` (from `pex-web.js`) opens a model once through `replace_model()`. The copy kept in the browser (D83, 11.42): `keep_now()` (debounced 2 s, NULL until the model differs from the start) sent as custom message `pex-keep` unless `keep_copy` is off or an offer is shown; `kept()` from `input$kept_model` (from `pex-app.js`), shown by `kept_offer`, opened by `kept_open`, dropped once its model is open; `kept_forget`, and `keep_forget` in the Save card (keeps none for the rest of the visit).; the budget card's *Fill from market shares* dialogue (`budget_shares`, `bs_fill`, D206)

**`R/pex_sim_step_f.R`** — Simulations run step by step, changed while they run, saved and resumed (items 254, 258, 260)
- `pex_simulation_start()` [L99–121] / `pex_simulation_step()` [L193–250] / `pex_simulation_state()` [L372–443] / `pex_simulation_change()` [L508–582] / `pex_simulation_finish()` [L616–639] / `pex_simulation_save()` [L647–664] / `pex_simulation_load()` [L739–772]: start a run (`clock` model or shared), step it (events, until a time, before a patient), see it, change an input from now on, finish it as `pex_run()` results, save it as plain data and load it
- `.pex_step_new()` [L132–181]: the run from `run_sim()`'s arguments, caught by the option `pexeasy.engine_hook`; `.pex_step_engine()` [L311–334]: an engine call that keeps warnings and records errors; `.pex_step_rng()` [L339–357]: the run's own random numbers, the session's left as they were
- `.pex_step_try_change()` [L588–612]: a change's formula tried once on a living patient; `.pex_step_add_change()` [L782–796]: a change kept for the hidden event
- `.pex_step_engine_state()` [L669–716] / `.pex_step_env_save()` [L721–735]: what a save keeps (queue, streams, patients' values that differ from the start, resources); `.pex_step_restore()` [L802–896] / `.pex_step_queue()` [L900–912] / `.pex_step_env_load()` [L918–943]: a run rebuilt from them, re-translated through the sandbox
- `.pex_plain_encode()` [L954–982] / `.pex_plain_decode()` [L984–1033]: values as plain data (numbers as base64 doubles, text, lists, streams; whitelisted attributes and classes; depth at most 64); loading never runs code
- `print.pex_simulation_state()` [L466–498] / `print.pex_simulation_run()` [L501–504]
- `.pex_step_whole()` [L124–127]: A whole number of at least `lowest` that R holds as an integer
- `.pex_step_check()` [L183–189]: Refuses anything but a run from `pex_simulation_start()` or `pex_simulation_load()`
- `.pex_step_where()` [L360–368]: Where an error happened, from the engine's last context, before its message
- `.pex_step_show()` [L446–457]: A value as a short text
- `.pex_step_is_stream()` [L459–463]: Whether a value is a random stream (an environment with a stream's fields), when a run is saved
- `.pex_step_count()` [L774–779]: A count read from a saved run; a damaged file unless a finite number of at least 0
- `.pex_step_breakpoint()` [L255–306]: The test of a breakpoint (survey M14), after each event: the event is one of `at` (if given) and `when`, a model formula of the values of the patient whose event it was, is true (if given)

**`R/pex_network_f.R`** — Bayesian networks and influence diagrams (item 144)
- `pex_network()` [L68–183]: nodes, probabilities (most specific parents' group wins), values and restrictions checked into tables, noisy-OR/MAX parts and value tables; `print.pex_network()` [L513–525]
- `.pex_net_frame()` [L187–210]: a table with its columns' defaults and types; `.pex_net_split()` [L212–216] / `.pex_net_config()` [L220–245]: lists and "Node = state" text; `.pex_net_topo()` [L305–315]: the nodes in order (cycles refused)
- `.pex_fac_vars()` [L531–531] / `.pex_fac_index()` [L533–543] / `.pex_fac_prod()` [L545–555] / `.pex_fac_sum()` [L557–564] / `.pex_fac_reduce()` [L566–575]: factors as arrays with named dimensions; `.pex_net_joint()` [L595–641]: exact variable elimination (barren nodes pruned)
- `pex_network_query()` [L701–735] / `pex_network_cases()` [L760–799]: probabilities given hard or soft evidence, and for each case of a table or CSV file
- `pex_network_solve()` [L840–864]: an influence diagram's best policy by its equivalent tree for each decision order (`.pex_net_orders()` [L868–891], `.pex_net_solve_order()` [L894–1031], `.pex_net_observes()` [L1035–1040]); `print.pex_network_solution()` [L1054–1070]
- `pex_network_psa()` [L1097–1124]: PSA by Dirichlet and gamma or normal draws (`.pex_net_draw()` [L1127–1171]), each first option followed with its policy (`.pex_net_follow()` [L1176–1244])
- `pex_network_learn()` [L1285–1491]: a network learned from data by hill climbing (BIC or BDeu, forbidden and required links, most parents); `pex_network_example()` [L1507–1553]
- `.pex_net_resolve()` [L323–375]: For each combination of the parents' states (in the order of an array, the first parent's states changing fastest), the rows that hold for it: the group of rows naming the same states of the most p..
- `.pex_net_text()` [L377–380]: A configuration of a node's parents as text, for messages ("no parents" when none)
- `.pex_net_table()` [L382–413]: A node's probability rows checked (its states, numbers from 0 to 1, each parent configuration giving every state once and adding up to 1) and made its table
- `.pex_net_noisy_parts()` [L419–465]: The parts of a noisy-or or noisy-max node: the leak's distribution over the node's states and, for each parent, a distribution for each of its states (the first state, which has no effect, has all ..
- `.pex_net_noisy_cpt()` [L470–488]: A noisy-max table from its parts: P(node <= y | parents) is the product of the leak's and each parent's cumulative probabilities (noisy-or is its two-state case)
- `.pex_net_value_table()` [L492–510]: A value node's values (`col` "value" or "se") as an array over its parents' states, or one number when it has none
- `.pex_net_ancestors()` [L577–588]: The given nodes and all their ancestors in the network
- `.pex_net_evidence()` [L644–680]: Evidence as hard states and soft likelihoods, checked
- `.pex_net_rbind()` [L1043–1051]: Data frames bound by rows with the columns of all, missing ones NA
- `.pex_net_condition()` [L253–301]: A row's states of its parents (survey A18), as a list of each named parent's states: "A = x" one state, "A = x|y" any of several, and for a parent whose states are all numbers "A >= 65", "A > 64", ..

**`R/pex_app_network_f.R`** — The app's page Networks and influence diagrams
- `.pex_network_ui()` [L6–93] / `.pex_network_server()` [L123–286]; `.pex_net_csv()` [L96–103] / `.pex_net_read()` [L105–111]: tables as comma-separated text and back (also the pages of system dynamics and access to care); `.pex_net_links()` [L114–121]: links "A -> B"

**`R/pex_evppi_methods_f.R`** — The regressions behind the EVPPI and EVSI (GAM, tensor and Gaussian process fits), and EVPPI by MARS, BART and an INLA-SPDE approximation, in base R (item 148)
- `.pex_mars_fit()` [L16–26] / `.pex_mars_one()` [L28–126]: adaptive regression splines (forward pairs, backward by GCV)
- `.pex_bart_fit()` [L137–155] / `.pex_bart_one()` [L157–282]: Bayesian additive regression trees (grow and prune moves)
- `.pex_spde_fit()` [L296–308] / `.pex_pfc_project()` [L314–325] / `.pex_spde_one()` [L327–410]: a Matern field on a grid by the SPDE approach, after a projection to two dimensions
- `.pex_cr_basis()` [L420–454]: mgcv's "cr" basis X and penalty S for K knots at evenly spaced distinct values (ranks when knot spacings differ over 1e6 times)
- `.pex_smooth_fit()` [L474–545]: mgcv's "cr" cubic regression spline in base R (10 knots, one basis for all strategies, penalty by GCV with factor 1.4 on a 0.001-decade grid) or the straight line, whichever has the lower GCV; ranks when knot spacings differ over 1e6 times; group means below four distinct values; `posterior = TRUE` adds each column's blocks (rows, X, L) of the fitted values' posterior, X L z a draw, for its residual variance or `sigma2`, and attribute `residual` (rss, df) for pooling (D108)
- `.pex_group_knots()` [L549–549] / `.pex_group_samples()` [L554–557]: Knots per parameter of a group's regression (5, or 4 for four parameters, as voi) and the samples it needs (2 x coefficients: 50, 250, 512; 512 for five or more)
- `.pex_tensor_fit()` [L574–665]: Group regression, mgcv's te(..., bs = "cr") in base R: row-wise Kronecker basis, sum-to-zero constraint, one penalty per parameter by GCV x 1.4 between 1e-5 and 1e7 x mean diag(X'X) (common grid, L-BFGS-B, single-penalty sweeps; D69); `posterior = TRUE`: intercept and product blocks (D108)
- `.pex_voi_se()` [L675–706]: Standard error of an EVPPI or EVSI, as voi's `se = TRUE`: SD of the values of `draws` (1,000) posterior draws of the fitted values, a million at a time; NA when a residual variance is unknown (D108)
- `.pex_gp_fit()` [L714–740]: Group of five or more: voi's Gaussian process on the first `max_n` (5,000) samples rescaled to 0-1, hyperparameters of each column from the first min(30d, 250); a plain error when no parameter varies (D93)
- `.pex_gp_hyper()` [L746–761]: Correlation lengths and nugget at the posterior mode (voi's `estimate.hyperparameters()`): Nelder-Mead from 0, restarted until the log values move < 0.05 (at most 50)
- `.pex_gp_log_post()` [L774–793]: Log posterior of log correlation lengths and log nugget (voi's `post.density()`, Cholesky form; prior as a product, as voi)
- `.pex_gp_fitted()` [L801–818]: Gaussian process posterior mean y - nu S^-1 (y - H beta), S built a column at a time, solved by its Cholesky factor

**`R/pex_sd_f.R`** — System dynamics models (item 145, without transmission)
- `pex_sd_model()` [L67–181]: stocks, flows, variables, parameters (by dimension levels), lookups, dimensions, outcomes and strategies checked and compiled; `.pex_sd_grid()` [L186–189]: the combinations of levels; `.pex_sd_funs` [L183–183]
- `.pex_sd_compile()` [L195–323]: step, ramp and pulse as formulas of time (their times for the grid), delays and smoothing as hidden stocks, total() as hidden sums, the sandbox, dimensions read, and the order of the variables and flows
- `pex_sd_run()` [L347–379] / `.pex_sd_solve()` [L383–567]: each strategy solved by RK4 or Euler on a grid that holds the steps' times, outcomes discounted continuously; `print.pex_sd_results()` [L570–575] / `plot.pex_sd_results()` [L578–595]
- `pex_sd_psa()` [L616–670] / `.pex_sd_refresh()` [L673–689]: PSA of the parameters with a distribution; `pex_sd_example()` [L705–755]: a waiting list and a chronic disease by sex

**`R/pex_app_sd_f.R`** — The app's pages System dynamics and Access to care
- `.pex_sd_ui()` [L6–70] / `.pex_sd_server()` [L72–188]: the model as tables, run, plot, values over time, PSA and CEAC
- `.pex_access_ui()` [L190–242] / `.pex_access_server()` [L244–421]: areas, facilities and roads as tables, access, map, patient data and the sites to open

**`R/pex_spatial_f.R`** — Access to care (item 145, its spatial part)
- `pex_road_network()` [L90–126]: links and nodes (faster of parallel links); `print.pex_road_network()` [L129–132]; `.pex_sp_flag()` [L136–146]: yes or no columns
- `.pex_sp_places()` [L150–178] / `.pex_sp_dist()` [L182–199]: places with x, y or lon, lat and their distances (great circles); `.pex_sp_dijkstra()` [L204–232]: shortest times from a node, stopping at the targets
- `pex_travel_times()` [L256–297]: minutes along roads (from the fewer side) or straight lines with a detour
- `pex_assign_facilities()` [L321–353] / `.pex_sp_transport()` [L378–446]: the nearest facility, or the least total time within capacities (successive shortest augmenting paths); `.pex_sp_times()` [L355–362] / `.pex_sp_weights()` [L364–370]
- `pex_locate_facilities()` [L475–549]: the p-median or coverage sites, every set up to 20,000, else greedy and swaps; `.pex_sp_rowmin()` [L552–555]
- `pex_regions()` [L584–611] / `.pex_sp_in_polygon()` [L615–635]: regions of points (parts and holes; edges inside)
- `pex_access()` [L669–728]: access by region and the areas' minutes as patient data; `.pex_sp_area_minutes()` [L559–566]; `print.pex_access()` [L731–741] / `plot.pex_access()` [L744–796]: the map; `pex_access_example()` [L810–841]
- `pex_travel_table()` [L37–68]: Travel times as a table of a simulation

**`R/pex_continuous_f.R`** — Values that change continuously between a simulation's events (item 145)
- `level_at()` [L38–51] / `time_to_level()` [L55–72] / `mean_level()` [L76–93]: linear, exponential or logistic levels, the time to a level and the mean over a time; `.pex_law_check()` [L95–101]
- `.pex_example_ckd_sim()` [L110–189]: the example `ckd_sim` (eGFR to dialysis)
- `.pex_stock_start()` [L199–205]: A stock's level at the start, its formula's value: one finite number
- `.pex_stock_path()` [L208–212]: The level `dt` years after it was `x0`, under the flow a - b x
- `.pex_stock_time_to()` [L216–226]: The years from the level x until the flow a - b x takes it to `level`
- `.pex_stock_level()` [L228–231]: A stock's level now, from its level and flow since its last change (D408)
- `.pex_stock_add()` [L233–242]: A stock changed by an amount at the current time (D408)
- `.pex_stock_flow()` [L244–257]: A stock given a new inflow and outflow rate from now (D408)
- `.pex_stock_time()` [L259–266]: The years until a stock's flow takes it to a level, Inf if never (D408)

**`R/pex_groups_f.R`** — Linked patients in simulations (item 252, without transmission)
- `.pex_des_group_calls()` [L12–23]: group functions as calls of the value helper below; `.pex_group_members()` [L28–55]: the other living patients of the group, from `run$patient_envs`
- `.pex_group_value()` [L60–73]: group_count/sum/mean/min/max; `.pex_signal()` [L79–89]: a signal's event for the others
- `.pex_example_carers_sim()` [L101–212]: the example `carers_sim` (people with dementia and their carers)

**`R/pex_xlsx_live_f.R`** — Live Excel workbooks (D384): cells, styles, Excel names and the translation of formulas into Excel formulas
- `.pex_xl_sheet()` [L15–21]: A live sheet: an environment that collects cells (row, column, a number or text as the value, Excel's formula without "=", a style) and the columns' widths
- `.pex_xl_put()` [L23–33]: Adds cells to a live sheet (rows, columns, numbers, text, formulas without "=", styles); a later cell at the same place replaces an earlier one
- `.pex_xl_styles_xml()` [L45–87]: The styles part of a workbook with live sheets: fonts, fills, borders and the number formats of probabilities, money and values
- `.pex_xl_file_formula()` [L96–99]: A formula as the file holds it: Excel 2010's dotted functions with the _xlfn. prefix
- `.pex_xl_sheet_xml()` [L102–167]: The XML of a live sheet, as a list of raw vectors
- `.pex_xl_ref()` [L171–175]: An Excel reference: "C5", or "$C$5" when `absolute`, after the sheet's name when given
- `.pex_xl_sheet_name()` [L178–178]: A sheet's name in a formula: in single quotes, its quotes doubled
- `.pex_xl_name_ok()` [L185–197]: Whether `x` can be an Excel name: a letter, _ or \ first, then letters, digits, _ and dots
- `.pex_xl_namer()` [L203–211]: A function that gives each name its Excel name: the name where Excel takes it, otherwise with "_" before it (a name such as c1 reads as a cell), and "_" after it as often as it takes to differ, wha..
- `.pex_xl_num()` [L221–229]: A number as a formula writes it: whole numbers as such, others with the fewest significant digits (15 to 17) that read back as the same double
- `.pex_xl_piece()` [L239–239]: A translated piece: its text and its precedence
- `.pex_xl_br()` [L241–241]: A piece in brackets when its precedence is below `prec`
- `.pex_xl_formula()` [L246–246]: The Excel formula of a formula's parsed and expanded expression `e`
- `.pex_xl_tr()` [L248–304]: The translation of one node of a formula's tree (numbers, names, operators, calls) to a piece
- `.pex_xl_fun()` [L307–310]: Excel's function `name` of translated pieces (or text)
- `.pex_xl_tpl()` [L315–323]: A formula from a template: {1}, {2}, ..
- `.pex_xl_args()` [L328–355]: The arguments of a call matched to the formals of `def` as R matches them, translated, with the defaults that are numbers filled in
- `.pex_xl_dots()` [L358–364]: The unnamed arguments of a call, in order
- `.pex_xl_dist()` [L368–443]: The density (k = "d"), distribution function ("p") or quantile ("q") of the distribution `d` of stats, with their tails and logs
- `.pex_xl_he_funs()` [L460–620]: PExEasy's helpers: conversions, competing ways out, lookups and waning
- `.pex_xl_surv_funs()` [L623–731]: Survival curves and the probabilities of their transitions in a cycle
- `.pex_xl_curve_args()` [L735–751]: The arguments of a curve's call, translated
- `.pex_xl_pwexp_cumhaz()` [L759–774]: The cumulative hazard of a piecewise exponential curve at t: each rate times the time spent in its period, its cuts the periods' starts (D269)
- `.pex_xl_is_c()` [L755–755]: TRUE for the translated values of a c() (.pex_xl_curve_args()), FALSE for one translated value, itself a list of its text and precedence
- `.pex_xl_spline_s()` [L780–798]: A spline's s(x) at x = LN(t), t above 0 (D112), as .pex_spline() computes it: gamma0 + gamma1 x + the sum over the inner knots k_j of gamma_(j+1) (v(k_j) - l_j v(k_min) - (1 - l_j) v(k_max)), v(k) ..
- `.pex_xl_genf_surv()` [L804–818]: The generalised F's survival at t (.pex_genf_logS()): with delta, s1, s2 and the log ratio from Q and P and r = log ratio + delta (LN(t) - mu) / sigma, the beta(s2, s1) distribution at plogis(-r) w..
- `.pex_xl_fp_cumhaz()` [L825–852]: A fractional polynomial's cumulative hazard from `from` to `to` (.pex_fp_cumhaz()): its hazard exp(b0 + b1 B(u, p1) + b2 B2(u)) at the middles u of K equal steps no longer than `step`, times the step
- `.pex_xl_qpois()` [L858–871]: qpois(): the number of whole numbers k from 0 whose distribution function is below p (lower tail), or whose upper tail is at or above p, as R's search with its fuzz of 8 times the machine's precision
- `.pex_xl_ncp()` [L448–457]: A non-central distribution (`ncp`), which Excel's functions lack: the beta, the only one formulas take with ncp, by the workbook's macro functions (D384, stage 5b), which take the tails and logs th..

**`R/pex_xlsx_live_sheets_f.R`** — Live Excel workbooks (D384): the workbook being built, its names and headings, the refusals, Live parameters (with the age at the start), Live tables, the translation contexts, Live calculations, Live cycles, Live results and decision trees
- `.pex_xl_unsupported()` [L16–38]: What the live workbook (D384) does not write yet: a message naming the first such feature of `model`, or NULL
- `.pex_xl_book()` [L44–53]: A workbook being built: its live sheets, its names, and the function that gives PExEasy's names their Excel names
- `.pex_xl_new()` [L57–70]: A new live sheet of the workbook, its name made unique and valid
- `.pex_xl_add_name()` [L72–76]: Gives the workbook the Excel name `name` for a cell or a range of a live sheet
- `.pex_xl_heading()` [L79–83]: A sheet's title and the lines of its note, in rows 1 and 2 onwards
- `.pex_xl_col_of()` [L86–86]: The column of `name` in the data frame `df` written below a header row
- `.pex_xlsx_live()` [L93–156]: The live sheets of `model` (the model of the analyses), after the sheets of values whose names are `taken`: a list of `sheets` and the workbook's `names`
- `.pex_xl_parameters()` [L164–320]: The sheet of the parameters' values used, with the settings the live sheets use under them
- `.pex_xl_tables()` [L495–610]: Each table's keys and values, linked to the tables sheet, as named ranges
- `.pex_xl_ctx()` [L706–720]: The context of formulas evaluated once (`cycles` NULL), or on a row of each cycle: `cycles` gives the reference of cycle, time and each calculation that changes with the time, with "{c}" for the ro..
- `.pex_xl_translate()` [L724–733]: The Excel formula of a formula (`where` names it in a message), with "{c}" replaced by each of the rows `rows` when given
- `.pex_xl_calculations()` [L740–776]: The calculations that do not change with the time, as named cells, and a list of the others, which Live cycles holds
- `.pex_xl_cycles()` [L784–1057]: Live cycles: each cycle's number, time, discount time and factors, the weights of the within-cycle correction (Simpson's rule) and the calculations that change with the time
- `.pex_xl_results()` [L1064–1150]: Each strategy's totals, the comparison with the comparator at the threshold, and the checks of the transitions
- `.pex_xl_tree()` [L1154–1158]: The live sheets of a decision tree: the calculations, a sheet per strategy and the results
- `.pex_xl_tree_strategy()` [L1165–1320]: The sheet of strategy `s` of a decision tree: a row per node in the order of the tree, its branch's probability (or the condition of a logic node's branch, or a summation node's multiplier), the sh..
- `.pex_xl_age0()` [L429–442]: The cohort's age at the start (D225, D226), when the general population's risk of death or utilities need it: the base case's value, at or above the first age of their tables, as the engine requires
- `.pex_xl_age()` [L458–485]: The age at the start under the settings of Live parameters, as the name pex_age0: the formula of the setting start_age
- `.pex_xl_cycles_keyed()` [L330–424]: The general population's risk of death and utilities with a second key on Live cycles (D393): each key's cumulative hazard at each cycle's end, the mix's cumulative hazard from the start (minus the..
- `.pex_xl_shares()` [L447–454]: The cohort's shares at the start in the keys of the general population's tables (D393), in the order of the keys, under the base case's values
- `.pex_xl_tables_keyed()` [L620–683]: The general population's tables with a second key on Live tables (D393), for the table `nm` (its Excel name `xl`) with its groups' `ranges` and the entry `out` (an environment-like list updated by ..
- `.pex_xl_survival_integral()` [L687–696]: The integral of a group's survival exp(-H) from its first age to each of its ages (D393), its hazard constant between them

**`R/pex_xlsx_live_cohort_f.R`** — Live Excel workbooks (D384): the sheets of Markov and partitioned survival models: each strategy's sheet (transitions, the general population's risk of death, tunnels, values, trace), the matrices of rates, Live time in state, Live boundaries and the curves' trace
- `.pex_xl_markov()` [L6–13]: The live sheets of a Markov or partitioned survival model: the calculations, the time in a state, the cycles (and the boundaries of the curves), each strategy's sheet and the results
- `.pex_xl_sum()` [L16–16]: A sum of terms as a formula: "0" when there are none
- `.pex_xl_row_check()` [L21–25]: The formula of a check of a row of probabilities (cells, as references): none below 0 or above 1 beyond the tolerances, adding up to 1
- `.pex_xl_row_ok()` [L28–30]: Whether a row of probabilities passes .pex_xl_row_check()
- `.pex_xl_time_in_state()` [L37–87]: Live time in state: for the states that track the time spent in them (tunnels, D54), each cycle in the state, from 1 to the longest tunnel, its time, and the calculations that change with it but no..
- `.pex_xl_markov_strategy()` [L98–1125]: The sheet of strategy `s` of a Markov or partitioned survival model: its results, its transitions (or curves) and values that stay the same every cycle, and a row per cycle with the trace (the shar..
- `.pex_xl_start()` [L1129–1157]: The starting shares of a strategy in the row of cycle 0: the states sheet's, or the strategy's own (D97), formulas of the parameters with a complement
- `.pex_xl_mm()` [L1160–1164]: A matrix product summed as a formula sums it, left to right: X Y with element (i, j) the sum over m of X[i, m] Y[m, j]
- `.pex_xl_rates()` [L1180–1438]: The matrices of a strategy whose transitions are yearly rates (D186), on a sheet of their own: for each cycle (or once, when nothing changes from one cycle to the next), the rates used, with the ge..
- `.pex_xl_boundaries()` [L1446–1502]: Live boundaries: the curves of a partitioned survival model are evaluated at the end of each cycle, with `cycle` the number of cycles completed (0 to the number of cycles) and `time` its time
- `.pex_xl_psm_trace()` [L1515–1627]: A partitioned survival model's trace (boundaries 0 to N, a row each): each curve as its formula gives it, held between 0 and 1

**`R/pex_xlsx_live_runs_f.R`** — Live Excel workbooks (D384): the DSA and PSA re-run by Excel's data tables (Live DSA, Live PSA samples, Live PSA) and each parameter's value in a run on Live parameters
- `.pex_xl_runs()` [L18–124]: The runs' sheets of a live workbook, when `dsa` (a one-way analysis) or `psa` (a PSA) is given, and each parameter's value in a run on Live parameters
- `.pex_xl_dsa()` [L132–230]: The one-way analysis's runs and their data table (Live DSA): each run's parameter, bound and value (inputs: PExEasy's limits, which can be changed), the row of the parameter on Live parameters and ..
- `.pex_xl_psa()` [L240–509]: PExEasy's PSA samples (Live PSA samples) and their data table (Live PSA): the cell psa_run

**`R/pex_xlsx_live_budget_f.R`** — Live Excel workbooks (D384): the budget impact of `pex_budget_impact()` as formulas on Live budget, with its price changes, outcomes, states and scenarios of the budget table
- `.pex_xl_budget()` [L16–432]: Live budget, for a model whose budget table pex_budget_impact() can use
- `.pex_xl_budget_scenarios()` [L440–525]: The budget impact of each scenario of the budget table on Live budget, from row `r`: the people who start each strategy in each year (the scenario's row where it has one, else the budget table's) a..

**`R/pex_xlsx_live_equity_f.R`** — Live Excel workbooks (D384): `pex_severity()`'s severity weights (Live severity) and `pex_dcea()`'s distributional analysis (Live DCEA) as formulas
- `.pex_xl_severity()` [L11–104]: Live severity, for a model whose analysis setting general_qalys is a number above 0, as the report gives pex_severity(): NICE's weights at the threshold
- `.pex_xl_dcea()` [L112–309]: Live DCEA, for the result `dcea` of pex_dcea() without subgroups: its patients, threshold, aversions and groups as inputs, each strategy's net health benefit shared among the groups from its increm..

**`R/pex_xlsx_live_sd_f.R`** — The live workbook of a system dynamics model, solved step by step as pex_sd_run() (D384, stage 4c)
- `.pex_sd_xlsx()` [L10–49]: The workbook of `model` (a pex_sd_model), as raw bytes
- `.pex_xl_sd_live()` [L54–175]: The live sheets of a system dynamics model: Live SD parameters (each parameter's value in each strategy), Live SD tables (the lookup tables, sorted), a sheet per strategy and Live SD results
- `.pex_xl_sd_strategy()` [L181–428]: A strategy's live sheet: the start (delays at 0), then a row for each time of the solver's grid with the state (stocks, delays' stocks, outcomes so far) and each stage of the step: the stage's stat..
- `.pex_xl_sd_discount()` [L431–431]: The discount rate of a system dynamics model on Settings (its fifth row)

**`R/pex_xlsx_live_net_f.R`** — The workbook of a Bayesian network or influence diagram, with its live sheets (D384, stage 4d)
- `.pex_net_xlsx()` [L16–64]: The workbook of `net` (a pex_network), as raw bytes
- `.pex_xl_net_live()` [L67–332]: The live sheets of a network
- `.pex_xl_net_noisy_rows()` [L338–362]: The rows on the probabilities sheet of a noisy node's leak and of each parent's states: for each, its distribution over the node's states as cell formulas (a noisy-OR row gives the second state's c..
- `.pex_xl_net_tree()` [L372–589]: An influence diagram's equivalent decision tree, as .pex_net_solve_order() rolls it back for the order PExEasy found best: a row per node, depth first, with the probability of what is known (from t..

**`R/pex_xlsx_live_mdp_f.R`** — Live MDP: a Markov decision process's best policy by backward induction (D384, stage 4e)
- `.pex_xl_mdp()` [L17–310]: Live MDP for `mdp`, a result of pex_mdp() on this model, when given

**`R/pex_xlsx_vba_f.R`** — The VBA project written in base R and the macro functions where formulas cannot (D384, stage 5b)
- `.pex_vba_used()` [L365–372]: TRUE when a live sheet calls one of the macro functions
- `.pex_vba_u16()` [L376–376]: Little-endian integers of 2 and 4 bytes, element by element (4 bytes from doubles, for values up to 2^32 - 1)
- `.pex_vba_u32()` [L377–381]: Unsigned 32-bit numbers as little-endian bytes, element by element
- `.pex_vba_utf16()` [L385–385]: The UTF-16 bytes of a name in ASCII, as the compound file and the dir stream write names
- `.pex_vba_compress()` [L391–407]: MS-OVBA's compressed container: full chunks of 4096 bytes uncompressed, the last chunk as literal tokens (a flag byte of 0 before every 8 bytes), which fits when it has at most 3640 bytes
- `.pex_vba_source()` [L410–415]: A module's code with CRLF line ends, padded so that its last chunk fits
- `.pex_vba_encrypt()` [L419–430]: MS-OVBA's data encryption of the PROJECT stream's protection values, as hexadecimal text, with a fixed seed so that the file is the same each time
- `.pex_vba_dir()` [L434–457]: The dir stream (MS-OVBA 2.3.4.2): the project's information, a reference to OLE Automation and the modules
- `.pex_vba_cfb()` [L462–544]: A compound file (MS-CFB, version 3) of `streams`, a named list of raw vectors whose names are paths ("PROJECT", "VBA/dir"): the storages come from the paths
- `.pex_vba_project()` [L548–577]: The VBA project (vbaProject.bin) of a module named PExEasy with `code`, and the workbook's document module ThisWorkbook
- `.pex_vba_about()` [L344–362]: The About sheet's note on the macros of the modules `modules` (stage 6: the simulation's module PExEasySim)

**`R/pex_xlsx_sim_f.R`** — A simulation's live workbook: the recorded random numbers, the Simulation sheet and the macro's model code (D384, stage 6)
- `.pex_sim_formals()` [L13–20]: The arguments of each function of formulas that draws random numbers
- `.pex_draws_logged()` [L26–88]: `e` with each draw wrapped in a function with the draw's own arguments, so that they are evaluated as the draw evaluates them: recording, the draw is made and logged with its arguments
- `.pex_sim_draw()` [L109–127]: A draw made through the recording or the replay, with its run, patient and strategy as WARDEN names them where the draw is made (`where`)
- `.pex_sim_record()` [L183–212]: The base case of a simulation with each draw recorded (`replay` NULL), or replayed from a recording: the engine's output and the draws, in order
- `.pex_sim_params()` [L283–320]: The name of a recorded draw (draw_tte() with its distribution) and its parameters: a list of the function's name, kind and up to three parameter vectors
- `.pex_sim_standard()` [L324–351]: The standard values of the values `x` drawn by `name` with parameters `p` (vectors as long as x), as .pex_sim_kinds describes them
- `.pex_sim_sample_u()` [L356–373]: The uniforms of a draw of sample.int(n, size, replace): R's draw without replacement takes, for each value, a place among those left (as a partial Fisher-Yates shuffle), and the uniform is the midd..
- `.pex_sim_rows()` [L406–516]: The sheet of the recorded draws: a row for each value drawn, in the order of the run, with the draw's patient (NA in the run's items), strategy (NA in the items of the run and of patients), number ..
- `.pex_vb_num()` [L530–539]: A number of a formula in VBA: always with a decimal point or an exponent, so that VBA computes with doubles (R's Inf the macro's PEX_INF, NA its Null)
- `.pex_vb_str()` [L549–568]: Text as a VBA string literal, its quotes doubled
- `.pex_vb_dist()` [L572–614]: The functions of formulas with a macro function of their name: their R arguments, the macro function, and the arguments passed as TRUE or FALSE
- `.pex_vb_expr()` [L640–1025]: The translation of a formula `e` into VBA in the context `cx`: a list of the statements that come first (`pre`), the value (`val`) and its shape, "s" for one value or "v" for a vector
- `.pex_vb_call()` [L1029–1078]: A function of .pex_vb_dist(): its arguments in R's order, with their defaults
- `.pex_vb_tmp()` [L1227–1230]: A temporary of the Sub being made
- `.pex_vb_symbol()` [L1232–1255]: A symbol of a simulation formula in VBA: a built-in (time, patient, the discount rates), or the macro's value of a parameter, calculation, item or table
- `.pex_vb_draw()` [L1259–1413]: A draw: its arguments in the order R evaluates them, then the draw into a temporary, so that draws keep R's order
- `.pex_vb_model()` [L1418–1953]: The model's part of the macro: its names, constants and procedures, which the fixed engine (.pex_vba_sim_engine) calls
- `.pex_xl_sim_unsupported()` [L1959–1977]: What the macro does not run yet: a message naming the first such feature of the simulation `model`, or NULL
- `.pex_xl_sim()` [L1982–2206]: The sheets Random numbers and Simulation of the live workbook of the simulation `model`, after the parameters and calculations (`base`): gives the macro's code, the model's part after the fixed eng..
- `.pex_sim_stream()` [L93–105]: WARDEN's random_stream() with its numbers recorded (or replayed) where it is made, and again where draw_n() makes it again once they run out (with the patient and strategy of the formula that calle..
- `.pex_vb_timed()` [L1082–1128]: qtimecov() and adj_val(): each formula of time (of `at`) becomes a function of the macro, PexTimed<k>(at), which PexTimedValue(k, at) calls
- `.pex_sim_walker()` [L377–380]: Whether R draws n values with these probabilities by Walker's alias method: with replacement from more than 200 likely values (R's do_sample())
- `.pex_sim_prob_u()` [L387–400]: The random numbers of m values drawn from 1 to n with probabilities, drawn again from the state before the draw: a uniform for each value, or for Walker's method each value's place k + u, from R_un..
- `.pex_vb_resource()` [L1158–1203]: A function of a resource: the name of a resource of its kind, then the macro's function of the resource's number (stage 7)
- `.pex_vb_group()` [L1212–1225]: The functions of linked patients (item 252) as the macro's: of the other patients of the group still in the simulation, as PExEasy's .pex_group_value() reads them, their value kept with their items..
- `.pex_sim_stream_state()` [L166–179]: Keeps a patient's L'Ecuyer-CMRG state after a draw of its events, for the macro to go on from (stage 9a)
- `.pex_sim_part()` [L142–153]: The part of a patient's draws a draw belongs to, each drawn by R from a stream of its own (D103): 1 the patient's items, 2 the strategy's items, 3 its events (the start and the reactions)
- `.pex_sim_unsigned()` [L519–524]: R's L'Ecuyer-CMRG state as unsigned whole numbers, as the macro steps them
- `.pex_sim_part_starts()` [L219–258]: The state of R's generator where each part of each patient's events starts: patient i's stream is the i-th after set.seed(seed) (L'Ecuyer-CMRG, D103), its events draw from its first substream and, ..
- `.pex_vb_load_tables()` [L1133–1146]: The lines that read the model's tables from the sheet Live tables (survey C38): each table's rows of keys and values, and for a table with a second key each value's rows and the cell of the value
- `.pex_sim_lecuyer()` [L165–165]: Whether a state of R's generator (.Random.seed) is L'Ecuyer-CMRG's with inversion for normal values and rejection for sample(), as the macro draws: its first element 10407, plus 100,000 times the k..
- `.pex_xl_str()` [L543–543]: Text as a string in a spreadsheet's formula: in quotes, a quote doubled (a formula has no lines to end, and the workbook's XML holds any character)

**`R/pex_xlsx_live_voi_f.R`** — Live EVPPI (binning and linear regression) and Live EVSI (the Gaussian approximation) (D384, stages 8a and 8b)
- `.pex_xl_evppi()` [L20–264]: The sheet Live EVPPI of a live workbook with a PSA: the EVPPI per person at the threshold of every parameter that varies in the PSA, by binning and by a linear regression, and of each parameter gro..
- `.pex_xl_evsi_linear()` [L283–306]: The EVSI per person of each study size by the Gaussian approximation (Jalal and Alarid-Escudero 2018) with a linear regression of the incremental net benefits `inb` on the study's parameter `x` (it..
- `.pex_xl_evsi()` [L316–509]: The sheet Live EVSI of a live workbook given the result `evsi` of pex_evsi() on its PSA: the EVSI per person at the threshold of the same study (its design, parameter, sizes and the standard deviat..

**`R/pex_xlsx_live_threshold_f.R`** — The live workbook's threshold analysis: its curve by a data table and its thresholds by the macro PEX_RunThreshold (D384, stage 9c)
- `.pex_xl_threshold()` [L16–94]: The sheet Live threshold: the cell thr_x, which gives the parameter its value on Live parameters (its input, a formula, which the curve's data table or the macro replaces)
- `.pex_vb_threshold_info()` [L98–105]: The macro's PexThresholdInfo (stage 9c): where PEX_RunThreshold finds the grid (`lay`, from .pex_xl_threshold(), NULL for none) and puts its results
- `.pex_vba_threshold()` [L357–364]: The code of the threshold's macro: a cohort model's module PExEasyThreshold (`sim` FALSE), whole, or the procedures a simulation's module adds

**`R/pex_xlsx_live_twoway_f.R`** — The live workbook's two-way analysis: its maps by two-way data tables, a simulation's by the macro PEX_RunTwoway (D384, stage 9b)
- `.pex_xl_twoway()` [L17–131]: The sheet Live two-way: the cells tw_x and tw_y, which give the two parameters their values on Live parameters (each its input, a formula, which a data table or the macro replaces at each point)
- `.pex_vb_twoway_info()` [L135–142]: The macro's PexTwowayInfo (stage 9b): where PEX_RunTwoway finds the grid (`tw`, from .pex_xl_twoway(), NULL for none) and puts its results

**`R/pex_xlsx_live_scen_f.R`** — The live workbook's scenarios and subgroups: what each run changes, the sheets Live scenarios and Live subgroups, and the time horizon of each run (D384, stages 9d and 9e)
- `.pex_xl_scen_plan()` [L19–101]: What the scenarios' runs (`scenarios`, a result of pex_run_scenarios()) and the subgroups' (`subgroups`, of pex_run_subgroups()) change, and where their sheets keep it: per sheet (`sheets`), its ru..
- `.pex_xl_prepare()` [L110–146]: The engine's preparation of `model` for the live sheets
- `.pex_xl_uses_correction()` [L150–152]: Whether the live sheets of `prep` use the within-cycle correction `correction`: in the base case or in a run of scenarios (stage 9e)
- `.pex_xl_scen_if()` [L157–160]: `f` (a formula, or one per row) with its values in the runs that `alts` list around it: IF(the first run's condition, its value, IF(..., f))
- `.pex_xl_calc_formula()` [L165–170]: The formula of calculation `k` (named `name`) of the live sheets: its base formula translated by `translate` and, around it, its formulas in the runs that change it (stage 9d)
- `.pex_xl_scen_par()` [L177–184]: A parameter's value in the runs of scenarios and subgroups (`alts`) around `f`, its value otherwise
- `.pex_xl_horizon_range()` [L191–197]: The range of a sheet's table of cycles from row `first` to the last cycle of the run's time horizon (pex_n_cycles, stage 9d), its rows written to `last`, in the columns from `col` to `col2` (letter..
- `.pex_xl_cycle_weights()` [L203–209]: The within-cycle correction's weights on the rows of the live sheets: the base case's cycles weighted as its time horizon weighs them, the cycles after it (rows written for longer runs of scenarios..
- `.pex_xl_col_number()` [L212–215]: The number of a column from its letters (with or without "$")
- `.pex_xl_scenarios()` [L222–232]: Live scenarios and Live subgroups (stage 9d), from the plan on `prep`, after the base case's sheets: each sheet's run cell, changes and results (see .pex_xl_scen_sheet())
- `.pex_xl_scen_sheet()` [L245–422]: One sheet of scenarios or subgroups (`pt`, a part of the plan
- `.pex_vb_scen_info()` [L428–439]: The macro's PexScenarioInfo and PexSubgroupInfo (stage 9d): where PEX_RunScenarios and PEX_RunSubgroups find their sheet, runs and run cell and put each strategy's costs, QALYs and life years (`lay..

**`R/pex_xlsx_live_access_f.R`** — The live workbook of access to care: Live places and Live access, and the macro PEX_RunAccess for roads and capacities (D384, stage 10a)
- `.pex_access_live()` [L14–328]: The live sheets of `a`, a result of pex_access(), after the sheets named `taken`: a list of `sheets`, defined `names`, the `about` of each sheet and the `vba` module (NULL without a road network or..
- `.pex_vba_access()` [L337–359]: The macro of a live access workbook (module PExEasyAccess

**`R/pex_xlsx_live_policy_f.R`** — Live RL and Live POMDP with the macros PEX_RunRL and PEX_RunPOMDP (pex_rl() and pex_pomdp() step for step), with R's Mersenne-Twister, sample.int() and round() in Basic (D384, stages 10b and 10c)
- `.pex_xl_rl()` [L249–440]: Live RL (stage 10b), for `x`, a result of pex_rl() on this model: Live MDP with the best policy and the learned policy's run, and a sheet with what the macro PEX_RunRL reads (the settings, and each..
- `.pex_xl_policy_inputs()` [L446–499]: The tables both policy macros read (stages 10b and 10c), from Live MDP and the strategies' sheets: each strategy's cost and QALYs per cycle and state (rows from r_cq + 1), its values at the start (..
- `.pex_xl_pomdp()` [L959–1121]: Live POMDP (stage 10c), for `x`, a result of pex_pomdp() on this model: Live MDP with the best policy if the state were seen, and a sheet with what the macro PEX_RunPOMDP reads (the seed, the belie..

**`R/pex_app_server_dsa_f.R`** — The app's server: the DSA, threshold and two-way analyses, scenarios (D388)
- `.pex_server_dsa()` [L9–1034]: The DSA, the threshold, one-way and two-way analyses, scenarios, and the tables and discounting scenarios added from the Scenarios card

**`R/pex_app_server_files_f.R`** — The app's server: downloads, files, changes and links (D388)
- `.pex_server_files()` [L9–1087]: Downloads, saved files and reports, the changes between versions, formula help, the unsaved-changes mark and links

**`R/pex_app_server_psa_f.R`** — The app's server: subgroups, the PSA and the value of information (D388)
- `.pex_server_psa()` [L8–1056]: Subgroups, the PSA, repeated runs of a simulation, prices and the value of information

**`R/pex_app_server_results_f.R`** — The app's server: the base case and its results (D388)
- `.pex_server_results()` [L8–1835]: The base case, the checks, the distributional analysis, the Results tab and calibration

**`R/pex_app_server_tools_f.R`** — The app's server: analysis settings and the Build pages' tools (D388)
- `.pex_server_tools()` [L9–1090]: The analysis settings, exercises, the new-model dialogue, the builders, pasted matrices, opened files, converters and the other tools of the Build pages

**`R/pex_app_ui_build_f.R`** — The app's page: the Build pages (D388)
- `.pex_ui_build()` [L6–1229]: The Build pages: the model's steps 1 to 8

**`R/pex_app_ui_results_f.R`** — The app's page: the Results tab (D388)
- `.pex_ui_results()` [L7–600]: The Results tab: the base case's results and their cards

**`R/pex_app_ui_sensitivity_f.R`** — The app's page: the sensitivity tabs (D388)
- `.pex_ui_sensitivity()` [L7–733]: The Sensitivity tabs: DSA, threshold, two-way, scenarios, subgroups and PSA

**`R/pex_fit_survival_tools_f.R`** — Fitted curves' methods, averages, piecewise curves, the PH test, the selection report, bootstrap and RPSFTM
- `pex_bootstrap_fit()` [L1176–1252] / `print.pex_bootstrap()` [L1255–1261] *(exported)*: A curve refitted to resamples of the patients within groups; samples for the PSA and SEs beside the normal approximation (D303); `also` refits other endpoints on the same resamples (item 179)
- `pex_rpsftm()` [L1309–1401] / `print.pex_rpsftm()` [L1404–1418] *(exported)*: RPSFTM adjustment for treatment switching: psi by log-rank g-estimation, interval, recensoring, adjusted times (D304)
- `.pex_logrank_z()` [L1423–1434]: Base-R log-rank statistic of a group (D304)
- `pex_average_curves()` [L464–561] *(exported)*: one curve whose survival is the weighted mean of fitted curves, AIC or BIC weights (D253)
- `pex_add_curve_scenarios()` [L595–641] *(exported)*: a scenario for each curve of an average, that curve alone (D254), or every combination of several averages (item 167)
- `.pex_pw_split()` [L648–653]: Each interval's events and time at risk
- `.pex_pw_data()` [L656–674]: The time, event and group columns, checked
- `.pex_pw_cuts()` [L677–682]: 0 and the cut times within the data
- `pex_fit_piecewise()` [L712–763] *(exported)*: Piecewise exponential curve fitted, as a pex_survival_fit (D269)
- `pex_ph_test()` [L795–843] *(exported)*: Likelihood ratio test of proportional hazards over intervals (D269)
- `print.pex_ph_test()` [L849–862] *(exported)*: The test, the one hazard ratio and each interval's
- `pex_survival_report()` [L901–996] *(exported)*: Fit statistics, plots, survival at years and mean survival, HTML or Word (D272)
- `pex_psm_to_stm()` [L1029–1091] *(exported)*: The TSD 19 state-transition model fitted to a PSM's patient data (D293)
- `pex_compare_psm()` [L1107–1131] *(exported)*: Life years by state of a PSM and its state-transition check (D293)
- `summary.pex_survival_fits()` [L5–10] / `print.pex_survival_fits()` [L13–43]: Table of fits by AIC (non-converged last, with the reason) and its print with the kind of curves, what a group changes, the data and the best fits
- `.pex_fit_survival_values()` [L320–331]: A curve's survival formula evaluated in the sandbox at model times
- `plot.pex_survival_fits()` [L47–267]: `type = "survival"`: fitted curves over the Kaplan-Meier curve, one panel per group, numbers at risk under it (`at_risk`, D211); `"hazard"`: their hazards over the data's, in steps or smoothed (`smooth`, `bandwidth`, D216; axis to twice the data's largest hazard); `"cloglog"`: `.pex_plot_cloglog()` (D78), the only type drawn when no curve converged, or with `fitted = TRUE` a panel per group with the curves' -log S on log axes (D218); each curve's colour and line type by its place among the 22 names (`.pex_series_col()`, `.pex_series_lty()`)
- `.pex_plot_cloglog()` [L273–315]: One panel of each group's Kaplan-Meier cumulative hazard against time, both axes on log scales; both record their panels for the app's line under the plot (`.pex_readout_panel()`, the data as steps, D123)
- `.pex_fit_hazard_values()` [L343–411]: A curve's hazard per unit of the data's times, from the evaluated arguments of its survival formula (closed forms, or exp(log f - log S)); a spline's s'(x) / t times e^s, plogis(s) or phi(s) / Phi(-s), its `c()` elements evaluated one by one; for a cure curve, the mixture or non-mixture hazard from that of those not cured and the cure fraction

**`R/pex_methods_analyses_f.R`** — The methods text's sections on the analyses
- `.pex_methods_analyses()` [L4] (repeated runs and subgroups left out of "No sensitivity analysis was run") / `.pex_methods_replicate()` [L337] (Monte Carlo error, CV equation) / `.pex_methods_psa()` [L386] (`.pex_methods_psa_scenario()` [L1044]: its changes; `.pex_methods_evsi()` [L728]: the EVSI paragraph, equation, symbols and studies table (a column "Standard errors" when only some studies have them); `.pex_methods_studies()` [L713]: the studies, a study given twice (same sizes, design, parameters, sd, threshold and seed) once, and whether each has standard errors; `.pex_methods_se()` [L886]: how the standard errors of the EVPPIs and studies were estimated, their draws' random numbers, and that a group by Gaussian process has none (`gp`); `.pex_methods_enbs()` [L924]: the ENBS equation, symbols, best sizes and the table of the studies' costs, with their 95% intervals; `.pex_methods_enbs_sd()` [L1012]: the ENBS's standard deviation and the probability worth its cost, equation and symbols) / `.pex_methods_budget()` [L1119] / `.pex_methods_severity()` [L1079]: the QALY shortfall, NICE's weights and the weighted ICER with the base case's values (D223) / `.pex_methods_results()` [L1305] / `.pex_methods_references()` [L1312]: Sections of the analyses (from their own settings, a PSA of one strategy up to its sampling; EVPPI groups as used; references only for the methods used)
- `.pex_uses_own_name()` [L182–187]: which scenario or subgroup changes give a calculation a formula with its own name
- `.pex_methods_subgroup_point()` [L190–195]: the key point of a subgroup analysis
- `.pex_methods_psa_runs()` [L200–224]: how the PSA of every scenario and subgroup was run (D235); `.pex_methods_dcea()` [L228–250]: how the DCEA shared health among the groups and measured inequality; `.pex_methods_verify()` [L253–267]: the verification checks and what they found
- `.pex_methods_subgroups()` [L269–334]: the methods' Subgroups section (its own, not a sensitivity analysis: runs, pooling equation, Zaric 2003, tables, own-name and simulation notes)
- `.pex_methods_cheers()` [L1291–1303]: The CHEERS 2022 checklist at the end of the methods (D189)

**`R/pex_plot_diagram_f.R`** — State diagrams as SVG, patient histories, and the plots' frame, style and summary
- `pex_plot_style()` [L588–603] *(exported)*: The colours of the plots: the palette option that `.pex_palette()` reads (D306)
- `pex_plot_summary()` [L629–658] *(exported)*: the plane, acceptability curves, tornado or INMB distribution, and EVPI on one page (item 133)
- `pex_plot_histories()` [L497–530] *(exported)*: Swimmer plot of a simulation's first patients, a mark per event, with the pointer's readout (D305)
- `.pex_xml()` / `.pex_svg_text()` [L3–17] / `pex_diagram_svg()` [L101–169] *(exported)*: State diagram as SVG text; a simulation's event diagram through `.pex_event_diagram_svg()` [L401–481] (start, events, End; arrows per pair: schedule, "changes time", "removes", end; dashed when every row has a condition; hover texts)
- `.pex_state_shares_svg()` [L378–395]: a simulation's patients in each health state at one time, a box per state filled by its share (item 240)
- `.pex_svg_note()` [L173–179]: grey text in place of a diagram; `.pex_diagram_rows()` [L183–189]: boxes in centred rows of five; `.pex_svg_diagram()` [L200–372]: boxes and arrows as SVG for both diagrams (loops, arcs over a row that widen the image, two-way pairs, labels, dashed class `ec`, triangle arrowheads without ids, `width`/`height` = natural size; D96)
- `pex_plot_frame()` [L554–570] *(exported)*: a title and axis ranges of one's own for the plots drawn afterwards (option `pexeasy.plot_frame`, read by `.pex_frame()`, L45)

**`R/pex_report_analyses_f.R`** — The report's results and analyses sections
- `.pex_report_replicate()` [L6] (Monte Carlo error: table and ICER plots) / `.pex_report_results()` [L32] / `.pex_report_by_state()` [L83] (the discounted tables with shares, then the undiscounted life years as clinical outcomes, D199) / `.pex_report_survival()` [L171] / `.pex_report_horizon()` [L519] / `.pex_report_dsa()` [L531] / `.pex_report_threshold()` [L565] / `.pex_report_twoway()` [L613] (after a two-way PSA, the probability map of the base case's optimal strategy, D203) / `.pex_report_oneway()` [L587] (sentences, bars, every strategy's NMB for parameters that change the optimal strategy; D198) / `.pex_report_scenarios()` [L643] / `.pex_report_psa()` [L769] (`.pex_report_psa_scenario()` [L1041]: the scenario's changes and warnings; `.pex_report_psa_sets()` [L1031]: how the sets of samples were drawn and which repeated samples, D127) / `.pex_report_convergence()` [L1324]: Report sections (`.pex_survival_table()` and `.pex_survival_note` are shared with the app; the PSA section ranks parameters by EVPPI, per person or for a population, and ends with the convergence plot and Monte Carlo standard errors) / `.pex_by_state_text()` [L113] (a table of `pex_by_state()` as text for the app and the report, the shares to one decimal, D197)
- `.pex_observed_table()` [L154–159] / `.pex_observed_note`: The comparison with observed survival as shown in the app and the report
- `.pex_report_targets()` [L193–205] / `.pex_calibration_plot_height()` [L209–212] / `.pex_report_calibration()` [L214–246]: The comparison with the targets in the results; plot height by states; the Calibration section (sentence, use, warnings, tables, plot)
- `.pex_budget_table()` / `.pex_budget_strategy_table()` / `.pex_budget_category_table()` [L250–271] / `.pex_budget_note`: Budget impact tables as shown in the app and the report; `.pex_budget_outcomes_table()` / `.pex_budget_states_table()` [L276–296]: life years and QALYs of each year, people in each state at each year's end (D206); `.pex_report_budget()` [L397–456]: report section (or why the budget impact cannot be shown); `.pex_report_severity()` [L63–78]: the severity section when `general_qalys` is set (D223); `.pex_budget_psa_table()` [L316–327] / `.pex_budget_psa_note`: the budget impact of a PSA's samples as a table; `.pex_analysis_budget()` [L365–374]: the budget impact of a PSA or a scenario analysis with the model's current budget table (or the sentence that says why not); `.pex_report_psa_budget()` [L379–395]: its part of the report's PSA section; `.pex_budget_scenarios_table()` [L338–345] / `.pex_budget_scenarios_notes()` [L348–352] / `.pex_budget_scenarios_note`: the budget impact of each scenario as a table, the runs not computed, the note (app and report); `.pex_report_scenarios_budget()` [L694–713]: its part of the report's scenario section (D95); `.pex_scenario_checks_shown()` [L686–689]: the scenarios' warnings without the budget table's, which may be stale (report and app)
- `.pex_budget_problem()` [L502–517]: Why the budget impact cannot be computed (`see`: where the checks are, "Checks" in the report), or NULL; `.pex_price_changes_table()` [L481–486]: the price changes as a table; `.pex_price_changes_note`, `.pex_budget_table_scenarios_note`: their notes (D214); `.pex_budget_prevalent_rows_table()` [L461–465] / `.pex_budget_prevalent_table()` [L467–472] / `.pex_budget_prevalent_note`: the people already in a state at the start as a table, their yearly costs, the note (D222)
- `.pex_evppi_note()` [L1065–1107]: Note under the EVPPI: groups left out for want of samples, estimates more than 1% above the EVPI and groups more than 1% below one of their parameters
- `.pex_report_evsi()` [L914–955]: The report's value of a study (or of studies) part of the PSA section, after the EVPPI: each study rescaled to the report's population, its plot and table; `.pex_study_groups_text()` [L1146–1150]: " (two groups of each size)" or as many as the study has, "" for one group; `.pex_evsi_study()` [L1110–1142] / `.pex_evsi_note()` [L1157–1196] / `.pex_evsi_table()` [L1215–1228]: the study in words, the note (EVPPI of 0, estimates more than 1% above the EVPPI or below a smaller study's; none for a population of 0) and the table (people, EVSI, a standard error if given, share of the EVPPI), shared with the app; `.pex_evppi_table()` [L1201–1210]: the EVPPI table of the report and the app (parameter or group, description, per person or population, a standard error if given)
- `.pex_report_subgroups()` [L718–762]: the report's Subgroups section (subgroups, changes, each strategy's plot and table, or the results per person with one strategy, warnings)
- `.pex_survival_table()` [L127–137]: The survival summary as shown in the app and the report
- `.pex_report_enbs()` [L959–1027]: The report's net benefit of a study (or of studies) after the value of a study: each study, its costs, best size or none worth its cost, the EVSI note, plot and table; `.pex_cost_text()` [L1231–1231] / `.pex_enbs_costs_text()` [L1258–1263] / `.pex_enbs_best_text()` [L1270–1301] / `.pex_enbs_table()` [L1304–1316]: a cost in money (pence unless whole), the costs sentence (both groups of a trial), the best size with the sizes nearly as good or none worth its cost, and the table (people, population EVSI, study cost, ENBS, a standard error if given, the ENBS's standard deviation and the probability worth its cost with intervals), shared with the app and `print.pex_enbs()`; `.pex_enbs_cost()` [L1248–1254]: a cost with its 95% interval; `.pex_pct()` [L1237–1244]: whole percents, ">99%"/"<1%" unless exactly certain; `.pex_se_ok()` [L1320–1322]: no standard errors, or numbers each NA or finite and 0 or more
- `.pex_report_evppi_curve()` [L888–911]: The EVPPI across a range of thresholds from pex_evppi_curve() (D246), for the report's population: its plot, and the largest value and where it is

**`R/pex_des_curve_f.R`** — Draws from fitted curves in simulations, `qcurve()` and `hcurve()` (L42, L48)
- `.pex_curve_cumhaz()` [L85–92]: The cumulative hazard H(t) of a curve with its cure fraction (mixture or not)
- `.pex_curve_time()` [L150–161]: The time at which H reaches x, through H0 for a cure model; Inf for the cured
- `.pex_curve_area()` [L175–219]: The integral of H(s) - H(s1) from s1 to s2: closed forms for the exponential, Weibull and Gompertz curves without cure, Gauss-Legendre's rule otherwise
- `.pex_curve_fading()` [L225–229]: The cumulative hazard from curve time s1, where a hazard ratio of hr falls evenly to 1 over `fade` years, to s (s1 to s1 + fade): the integral of the ratio m against dH, by parts m(s) * D(s) minus ..
- `qcurve()` [L339–419]: The time from `from` to an event of a fitted curve (13 families, a cure fraction) whose hazard is multiplied by a ratio that lasts and fades, at -log(1 - u) or `hazard`
- `hcurve()` [L427–459]: The cumulative hazard from `from` to `to` (the curve's own times) of curve `dist` with the hazard ratio that qcurve() takes, counted from `from`: qcurve(dist = , a = , b = , from = , hr = , keep = ..
- `.pex_curve_sub()` [L32–38]: The values `k` of a curve (its family, parameters, cure fraction and kind)
- `.pex_curve_base()` [L42–81]: The cumulative hazard H0(t) of the curve without its cure fraction, at times t of 0 or more (finite), a time for each value
- `.pex_curve_base_time()` [L97–116]: The time at which H0 reaches x (0 or more), Inf where it never does: in closed form, a Gompertz curve of negative shape stopping at rate / -shape
- `.pex_curve_search()` [L122–144]: The time at which H0 reaches x for a curve with no closed form, by bisection on log time from e^-700 to 1e15 years, until the midpoint is an end (the precision of the numbers), as the live workbook..
- `.pex_curve_make()` [L234–312]: The curve of qcurve() and hcurve() (function `fn`) for n values, checked: its parameters recycled to n (a spline's gammas and knots as the rows of matrices), and its other numbers checked
- `.pex_curve_recycle()` [L316–326]: The curve's values recycled to n: its parameters, a spline's rows of gammas and knots, and its cure fraction

**`R/pex_dossier_f.R`** — Interactive value dossiers: one web page file without scripts (item 256, D402)
- `pex_dossier()` [L78–158]: Write an interactive value dossier of a PExEasy model
- `.pex_dossier_plan()` [L176–215]: The dossier's plan from the model's `dossier` rows: `parts` (part, heading, text, in order), `inputs` (each input's values, named by parameter) and `problems` (named by the row number), the rows le..
- `.pex_dossier_values()` [L218–221]: The numbers of an input's text: separated by spaces, commas or semicolons
- `.pex_dossier_input_problem()` [L225–246]: Why the input `name` with the values `text` cannot be added to `inputs`, or NULL
- `.pex_check_dossier()` [L250–258]: The model's warnings about its dossier's rows, which change no result: a row that cannot be used is left out of the dossier
- `.pex_dossier_text()` [L263–290]: The modeller's text as HTML: everything escaped first
- `.pex_dossier_inline()` [L296–312]: A line of the modeller's text as HTML: escaped
- `.pex_dossier_table()` [L316–329]: Rows of the modeller's text between "|" as a table, the first its header
- `.pex_dossier_strategies()` [L332–338]: The strategies the model compares, with their descriptions
- `.pex_dossier_base_case()` [L342–350]: The base case's results: the tables of the report's summary and, with two or more strategies, the efficiency frontier
- `.pex_dossier_uncertainty()` [L354–362]: The analyses of uncertainty given, as the report shows them, their headings one level down
- `.pex_dossier_demote()` [L365–368]: A part the report writes under its own heading `heading`, without it
- `.pex_dossier_switch()` [L376–424]: The buttons that switch the results between the inputs' values, and each combination's results (pex_precompute()), by HTML and CSS alone: a radio button and its label for each value, all before the..

**`R/pex_cells_f.R`** — Parameters linked to cells of a workbook (survey D19, D403)
- `pex_update_from_xlsx()` [L42–75]: Update a model's parameters from the cells of a workbook
- `.pex_cell_links_plan()` [L91–119]: The links of the model that can be used (`links`: parameter, field, cell) and the problems of the others, named by their row (.pex_check_cell_links() reports them as warnings): an unknown parameter..
- `.pex_check_cell_links()` [L123–131]: The model's warnings about its links to cells, which change no result until pex_update_from_xlsx() reads them: a link that cannot be used is left out
- `.pex_xlsx_cell_values()` [L137–196]: The numbers in the cells `cells` of the workbook `file` (`values`) and what stops any of them being read (`problems`): a sheet or name the workbook does not have, an empty cell, text that is not a ..
- `.pex_xlsx_defined_names()` [L201–210]: The names a workbook defines for one cell or range, their targets as text (such as "Inputs!$C$5"), without names local to one sheet's view of others (the first of a name defined twice is kept)
- `.pex_xlsx_formula_refs()` [L213–217]: The references of a sheet's cells that hold a formula

**`R/pex_merge_f.R`** — Two edited copies of a model merged against their original (survey M29, D405)
- `pex_merge()` [L36–79]: Merge two edited copies of a model
- `.pex_merge_keys()` [L84–93]: Each row's key in a section, as pex_changes() keys it (numbers exact, a correlation's two parameters in either order), with its occurrence among rows of the same key
- `.pex_merge_rows()` [L97–156]: A section merged row by row (see pex_merge()): the merged `rows` and the `conflicts`, each a list of item, field and the three values
- `.pex_merge_text()` [L159–164]: A value as short text for the list of conflicts

**`R/pex_rl_sim_f.R`** — Reinforcement learning on simulations: decide() and pex_rl() (survey F08, D412)
- `.pex_decide()` [L7–10]: A decision's option at a decision point (survey F08): `options` choices, numbered from 1, for the patient's observed `state`, a whole number
- `.pex_decide_check()` [L12–27]: Checks decide()'s state, options and default in a simulation's formulas (D412)
- `.pex_rl_sim()` [L44–248]: pex_rl() on a simulation (survey F08): Monte Carlo control over the decisions of decide(), each strategy learning its own
- `.pex_rl_sim_name()` [L251–255]: A strategy's name as part of a table's name
- `print.pex_rl_sim()` [L258–271]: Prints the learned policy of a simulation and its check
- `plot.pex_rl_sim()` [L274–280]: Plots the learning of a simulation's policy

**`R/pex_des_discount_f.R`** — Simulations' discount rates that change after some years (L8, D413)
- `.pex_disc_log()` [L13–20]: The logarithm of the discount factor at time t: the first rate before the first change (and before 0), then each rate for the time spent in its period
- `.pex_disc_area()` [L24–35]: The discounted time from 0 to t, the integral of the discount factor (negative for t below 0)
- `.pex_disc_cycle_sum()` [L39–55]: The sum of the discount factors at times prv + j clen for j from j0 to j1 - 1, period by period, each a geometric series
- `.pex_disc_instant()` [L58–61]: A value counted at an event (the engine's disc_instant_v())
- `.pex_disc_ongoing()` [L65–70]: A value counted over time, from lclprvtime to lclcurtime (the engine's disc_ongoing_v())
- `.pex_disc_cycle()` [L75–85]: A value counted once per cycle (the engine's disc_cycle_v()): the engine's own count of the cycles, its undiscounted sum, and the cycles discounted as it discounts them, the j-th at lclprvtime plus..
- `.pex_des_disc_steps()` [L97–113]: The steps of a simulation's settings, or NULL for one rate: the changes in years and on the engine's clock, and each period's rates of costs and of effects per year and per unit of the clock
- `.pex_clock_rate()` [L91–91]: A yearly discount rate per unit of the engine's clock (item 221): (1 + r)^(1 / k) - 1, or r itself on a clock in years, where the power would move it by a rounding error (3% would become 0.03000000..
