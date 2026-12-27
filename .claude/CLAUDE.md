## R package development

### Key commands
Be careful with segfault errors when running bash or powershell and executing R code, likely caused by either Rcpp or by very long commands (you may want to create temporary scripts instead or similar).

```
# To run code
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::load_all(); code"

# To run all tests
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::test()"

# To run all tests for files starting with {name} (e.g., 'input_f')
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::test(filter = '{name}')"

# To redocument the package
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::document()"

# To check pkgdown documentation
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "pkgdown::check_pkgdown()"

# To check the package with R CMD check
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::check()"

```

### Coding

* Use the base pipe operator (`|>`) not the magrittr pipe (`%>%`) whenever possible.
* Use `\() ...` for single-line anonymous functions. For all other cases, use `function() {...}` 

### Testing

- New tests for `R/{name}.R` go in `tests/testthat/test-{name}.R`. 
- All new code should have an accompanying test.
- If there are existing tests, place new tests next to similar existing tests.
- Strive to keep your tests minimal with few comments.

### Documentation

- Every user-facing function should be exported and have roxygen2 documentation.
- Wrap roxygen comments at 80 characters.
- Whenever you add a new (non-internal) documentation topic, also add the topic to `_pkgdown.yml`. 
- Always re-document the package after changing a roxygen2 comment.
- Use `pkgdown::check_pkgdown()` to check that all topics are included in the reference index.

### `NEWS.md`

- Every user-facing change should be given a bullet in `NEWS.md`. Do not add bullets for small documentation changes or internal refactorings.
- Each bullet should briefly describe the change to the end user and mention the related issue in parentheses.
- A bullet can consist of multiple sentences but should not contain any new lines (i.e. DO NOT line wrap).
- If the change is related to a function, put the name of the function early in the bullet.
- Order bullets alphabetically by function name. Put all bullets that don't mention function names at the beginning.

### GitHub

- Commit and push to the working branch as and where required (permission given on 2026-12-11). Do not open pull requests, merge, or comment on GitHub unless asked.
- Side chats (D158): the main working branch is `claude/magical-faraday-im7csx`. Another chat starts its own branch from it, pushes only there, never merges, and writes its notes in `notes/side-<topic>.md`, never in DECISIONS.md, NEWS.md, `notes/progress.md` or `.claude/`. The main chat merges its branch, folds the notes in and tests the parts changed. Previews start by themselves only from the main working branch (`preview.yaml`); a new main working branch changes the name there.

### Writing

- Use sentence case for headings.
- Use US English.

### Proofreading

If the user asks you to proofread a file, act as an expert proofreader and editor with a deep understanding of clear, engaging, and well-structured writing. 

Work paragraph by paragraph, always starting by making a TODO list that includes individual items for each top-level heading. 

Fix spelling, grammar, and other minor problems without asking the user. Label any unclear, confusing, or ambiguous sentences with a FIXME comment.

Only report what you have changed.

### Workflow Guidance

Populate and maintain .claude/CLAUDE.md within the with all relevant project-wide context so you can resume work efficiently without me repeating context each session. Include:
- Project summary & active features
- Tech stack
- Location of all functions in each file within R/ folder for easy retrieval with a one line summary
- Code style & naming conventions
- Known bugs and next TODOs
- Test scenarios we haven’t completed yet (if any)
Keep it under 5k tokens total.

The workflow will always follow the following steps: 1) design, with questions, brainstorming, 2) general specifications, 3) detailed implementation plan (saved within progress.md), 4) plan-review against specs, 4) test writing, 5) implementation, 6) testing. If test fails, modify implementation until tests work (do not modify tests at this stage without my explicit permission), 7) code-review against plan.

Do not add additional dependencies without explicitly asking me so. Speed is vital in this code, make sure your implementation tries to be as efficient as possible. 

Write high quality, efficient code as if the code failing could imply human life losses. Code should be human readable and clear, avoid ai-ism and wrapping too many functions, make the code as simple and intuitive as possible while keeping the other criteria true.

---

### Project summary & active features

**PExEasy** 1.0.0: health economic models without code, a tool of its own (D174: line "build, check and analyze the decision models that HTA needs, in your browser, free, with every result reproducible in R"; Title "Health Economic Models Without Code"); standalone package (D81), name written PExEasy (D160; saved label "PExEasy model", the old one still read). Its simulations run on "PExEasy's simulation engine (adapted from WARDEN)", then "the simulation engine" (D174), WARDEN 2.0.6 (Javier Sanchez Alvarez, ctb/cph, D159), adapted: unchanged except that its compiled code registers as PExEasy (`Rcpp::compileAttributes()` after C++ edits), each patient draws from a stream of its own (`rng_states()`, D103) and has at most 100,000 events in a strategy (D150); credits: one even "Built with" list and the engine note (8A) in README, `?PExEasy`, About, details in `inst/COPYRIGHTS`; `inst/CITATION`; WARDEN's articles and logos are not included (on its site); Reference by task, WARDEN named only in "Write a simulation in R code"; `inst/NEWS-WARDEN.md`; reuse audit D82; maintainer "PExEasy maintainer" <support@ipen.page> (`.pex_contact`; never the personal email). Launch information (D152): article `about.Rmd`, the Help card `.pex_about_card()`, issue forms, `.github/SECURITY.md`; `.pex_site_url` = DESCRIPTION's URL; the user is named only in the note "made by Claude, from the ideas of Muhammad Aaqib Shamim" (card, page, README; not the footer). Website (D338): home `pkgdown/index.md`, a product page (`pkgdown/extra.css`; images in `pkgdown/assets/img` from `tools/pex_site_shots.js`), articles `features`, `examples` (each opens in the app: `app/index.html#example=<id>`, `input$example_link`) and `r-users`; the README stays for GitHub.

**The app and API** (`R/pex_*.R`, `inst/pexeasy/`): point-and-click browser app plus R API for Markov cohort models, partitioned survival models (`type = "psm"`, D62), decision trees (`type = "decision_tree"`, D119: `nodes`, `node_values` per strategy; `R/pex_tree_f.R`; app steps 3. Tree, 6. Probabilities, 7. Costs and effects, card Paths; grids `.pex_tree_grids`) and patient-level simulations (`type = "des"`, D86: translated for the engine's `run_sim()` in `R/pex_des_f.R`; examples `*_sim` from WARDEN's articles (old ids `warden_*` in `.pex_example_aliases`), `thr_sim` (hesim), `sick_sicker_microsim` (Krijkamp et al.); app list grouped by type; run on demand (the web builds and saves them; *Run simulation* gives JSON + R script, D146); `cores` via `run_sim_parallel()`, needs `library(PExEasy)`; patients who arrive over time (`settings$arrival`: engine on the analysis's clock, formulas on the patient's, D330); values reaching WARDEN's compiled code (event times, `luck_adj()`/`qcond_*()` arguments, outcomes) are refused before the run where written, else checked as it runs (`evalq(check, list(.value = ...))`; D125); likewise `set_random_n`'s number, `random_n()` before a draw, `shared_add()`'s amount and `adj_val()`'s `from`/`to`/`by`/`discount`, rules in `.pex_des_value_rules`, D126; `draw_tte()` by `.pex_draw_tte_dists`, 10.47; lists by `unlist()`, D130; example `exacerbations`, D131). Users: HEOR experts, later non-experts. Decisions: `DECISIONS.md` (`[discuss]` = user's input; Claude's calls on them: `notes/calls.md`, D232); plan and status: `notes/progress.md`; article `vignettes/articles/pexeasy.Rmd`. Web version: `tools/build_pexeasy_web.R` builds a Shinylive/webR app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse`, never the package; the sources name only shiny, bslib, jsonlite and base R (desktop-only future/MASS by name; a test scans; D113); options `pexeasy.web`, `pexeasy.version`; the pkgdown workflow puts it in `docs/app` (D43, D44); simulations run in the browser with the engine the workflows build into `<app>/wasm` (`.github/actions/web-engine`, `tools/build_pexeasy_engine.R`), installed at the first Run (`R/pex_app_engine_f.R`, option `pexeasy.web_engine`; else D146's dialog; D181); Cloudflare Pages serves it, never GitHub Pages (D156); the build's service worker caches every file in the background once the app starts, so it works offline after the first visit (D327); a simulation's PSA runs in up to 4 browser workers, each a webR with the engine, results identical to one run (D331); checks by level (D157): previews (`preview.yaml`, D158) none, a publication `check_pexeasy_live.js docs` (Chromium), a release all by hand (R CMD check, macOS, `check: full`, `check-live.yaml`); `Rscript tools/check_pexeasy_web.R [appdir] [--browsers=]` checks it against R (D117; Node + Playwright).
- Model: states, strategies, cost categories (`unit` per cycle or per year, D178), parameters (distribution incl. beta-PERT, truncated normal D209, gamma and lognormal D329, SE, DSA range, `source` D234; `pex_se_from_ci()`), correlations (D65; rank ones, D208), Dirichlet groups of probabilities that add up to 1 (`dirichlet`, D183), calculations, lookup tables, formulas per strategy (complement `C`/`#`); time in state (`cycle_in_state`, D54); PSM `curves` (D62); `initial_shares` (D97); `start_values` (D98); `observed` (D68); `pex_validate()` warnings (D67); `pex_checklist()` (D79); black-box checks `pex_verify()` (D224); risk of death at least the general population's (`mortality_table`, `start_age`, D225); utilities that fall with age, UK EQ-5D norms (`pex_utility_norms()`, `utility_norms`, D226); reference cases of 20 HTA bodies (`pex_apply_preset()`, D190, D248, D328); rates that change after some years (`discount_after`, D249); life tables of 237 countries (`pex_add_life_table()`, UN WPP 2024, D191); treatment sequences (`pex_sequence_model()`, D230); costs from other years and countries (`pex_inflate()`, `pex_convert_currency()`, D228); outcomes counted in their own units (`natural_outcomes`: name, unit, discount, better; values like costs; `pex_outcomes()`, D255); `pex_distribution()`/`pex_set_distribution()` (D256); ready-made pieces: an adverse event at the start, a waning ratio, death from other causes (`pex_add_adverse_event()`, `pex_add_waning()`, `pex_add_background_mortality()`, D345); decisions inside a tree as policies, logic nodes as conditions (`pex_tree_policies()`, D346); linked subtrees (nodes `link`, `.pex_tree_expand()`), `pex_insert_node()`, `pex_risk_profile()` (D354); cycles that change length (`cycle_after`, `R/pex_cycles_f.R`, D353); expected results kept and checked (`expected`, `pex_check_expected()`), `pex_cycle_matrices()`, `pex_to_r_script(all)`, results kept in files (`R/pex_results_io_f.R`), decimal commas, `combine_prob()` (D353); `pex_import_inputs()`, own templates, the Present page (D356); `pex_optimize()` (D357); the survey's other gaps, items 155-206 (D358-D363): survival fits with shape covariates, cure links and covariates, fixed values, interval censoring (D358); FP curves, general population survival, curve tools, Aalen-Johansen checks (D359, `R/pex_survival_tools_f.R`, `R/pex_multistate_f.R`); EVPPI by linear and binning methods, variance VOI, metamodels, stress tests, antithetic PSA (D360, `R/pex_stress_f.R`); trees' best policies, decision rules, summation and label nodes (`kind`), collapsed diagrams (D361); lifetime horizon, carbon, resource use per period, `leave_queue()`, patient statistics, transition counts, multinomial logits, forecasts, tables with a second key `by` (D362, `R/pex_cohort_tools_f.R`, `R/pex_sim_tools_f.R`, `R/pex_data_tools_f.R`); app animation, run on demand, watch window, tints, chart builder, templates, precomputed results, drag to zoom, `clinic_sim`, developer guide (D363, `R/pex_custom_f.R`); items 146-250 chosen 26 Dec (D364-D371): Bayesian and poly-Weibull fits, own distributions, truncation (D364); `pex_mdp()` (D365); matrix functions, copulas, combined distributions (D366); exact correction, DSA of tables, node VOI, logic nodes (D367); `pex_fit_regression()`, data panel, forecasts, own EVSI designs, SMAA, JSON (D368); clock units, `start_date`, group sessions, `pex_join_simulations()`, `pex_profile()` (D369); the part `present` and `#present=` links, `pex_seal()` (part `sealed`, `set_model()` guard), screening/stopping/tunnel pieces, `pex_formula_parts()`, version authors (D370); queue priorities lower first (`.pex_res_rank()`, corrected) and pre-emptive resources (`preempt`), `pex_hybrid()`, `pex_tree_front()`, `pex_simulation_from_log()`, `pex_check_units()` (D371); password-locked files (`R/pex_lock_f.R`, AES-256-GCM, PBKDF2 in `src/pex_crypto.cpp`, D372); `pex_pomdp()` and `pex_rl()` (`R/pex_pomdp_f.R`, D373); simulations stepped, saved and resumed, inputs changed at set times (`pex_simulation_start()`, part `timed_changes`, engines split into run/step/output, D375); networks and influence diagrams (`pex_network()`, D376); EVPPI by MARS, BART, INLA-SPDE in base R (D377); without transmission: system dynamics (`pex_sd_model()`), access to care (`pex_access()`), continuous values (`level_at()`), linked patients (`group_item`, action `signal`), app menu More models (D378)
- App: undo/redo (`set_model()`; `results_version`/`.pex_same_results()` keep analyses when only results-neutral sections change); late browser echoes of inputs are not edits (`expect_echo()`/`is_echo()`, `pex-sync`, D118); grid edits carry the pushed rows' `version`; edits of replaced rows are refused; a renamed node is followed in the browser and answered with columns only (`echo`, D119); renames rewrite formulas (`.pex_rename_symbols`, D27); copy a strategy (D61); new-model outline (D64); *Build a model step by step* for tier 2 (`R/pex_app_wizard_f.R`, D124): eight steps of plain questions, step 8 runs the model, Create opens a decision tree (step 2: branches as indented lines, `R/pex_app_wizard_tree_f.R`, D202), a Markov model, a partitioned survival model (curves read at two times, Weibull through them, D195) (two or more ways out of a state compete: `rescale_competing()`, D179), or a simulation (`type = "des"`, D162: rates from the yearly numbers, reactions per strategy, never a strategy's name in a formula; step 8 runs up to 10,000 people, none on the web), whose parameters hold the answers (number boxes: `pex-app.js`'s binding), with one-off costs (at the start per strategy, on arriving in a state) and drops in quality of life for some weeks (loss = drop × weeks × 7/365.25, counted when it starts; Markov `start_values`/`entry_values`, category `one_off`; simulation instant outcomes; D163), and events that happen again and again in a state (yearly rate per state, rate ratio per strategy, a cost and a drop; Markov: expected values per state, category `events`; simulation: drawn at the highest rate, kept per strategy by its ratio, outcomes `n_<event>`, at most 52 a year; names avoid WARDEN's; D164), and moves that differ in the first year in a state (`p_first_<from>_<to>`, a blank box is the later number; Markov: `ifelse(time_in_state < 1, ...)`, time in state tracked for a year's cycles plus one; simulation: first-year rates on arriving, later rates at `year_in_<state>`; D165), and, in a simulation, yes/no characteristics (step 3; step 5: shares, hazard ratios of moves and other death, rate ratios; patient items `has_<c>`, products `hr_person_*`/`rr_person_*`; Markov refuses; D166), and years that a strategy's effect and yearly costs last (steps 5, 6; Markov: shares `effect_share_<s>`/`cost_share_<s>` weight ratios and costs; simulation: `hazard_draw` draws, `ifelse(time < years, rr, 1)`, event `treatment_end`; D167), and step 3's death from other causes filled in from a life table (Gompertz fit, `.pex_gompertz_from_life_table()`; R sets number boxes by `receiveMessage`; D192) or the table itself (`qpiecewise()` in simulations; PSM floor; D237), and step 7's range either way for every number (beta-PERT and DSA values kept valid, `.pex_wizard_ranges()`, D200); *6a. Fit survival curves* (`R/pex_app_fit_f.R`, D77; card *A curve from its parameters* makes `pex_survival_curve()`'s curve, D121; a published curve read off its figure, `R/pex_app_digitize_f.R` + `pex-digitize.js`: the image stays in the browser, R keeps axes and points, D128; *Trace a curve*: `.pex_dg_trace()` follows the browser's runs of the clicked color); web-only *Guide* (D46); two views (D85, `R/pex_app_guided_f.R`): expert = master, guided notes `.pex_guided()`, options hidden by `.pex_expert()`; the view is a cookie class set by `pex-app.js`, never an input; English only (other languages withdrawn, D231); *Replace* in every formula (`pex_replace_in_formulas()`, D341); *Pieces* dialog (D345); named versions kept in the browser (`pexeasy_versions`, D344); *Follow patient* (`pex_patient_history()`, D343)
- Engine: m_t = m_{t-1} P_t vectorized over runs; transitions as yearly rates give P_t = exp(Q h) (`transitions = "rates"`, D186); trapezoid/start/end correction or Simpson's rule (`.pex_cycle_weights()`, D193); utilities annual x cycle length, costs per cycle; invalid probabilities are errors; tunnels for time in state; a tree sums each node's reach probability x values over runs, no time or discounting, and refuses analyses over time (`.pex_assert_not_tree()`)
- Formulas: sandboxed (AST whitelist, `emptyenv()`, no `$`/`[[`); `tp_*()` = 1 - S(t + h)/S(t), `surv_*()` = S(t) in flexsurv's parametrizations (`?pex_survival`, D55); splines take `gamma`/`knots` as `c()` (D70); `waning_hr()` is WARDEN's, vectorized, its type the one text Markov/PSM formulas take; `surv_from_tp(p)` builds a PSM curve cycle by cycle, only in curves: the engine swaps it for running products (`.pex_split_products()`, D129); `pex_survival_fit()` reads flexsurv/flexsurvcure fits (D74, D110; identity-link cure fractions outside 0 to 1 warn, D122); `pex_survival_curve()` from published parameters, also survreg's or Stata's (D121, D204); `pex_km_tail()`: a Kaplan-Meier curve with a fitted tail (D184); `pex_average_curves()`: AIC/BIC/best weights (D253), `pex_add_curve_scenarios()` (D254); `pex_fit_survival()` fits in base R: 7 distributions, cure, splines (D75, D78, D111, D112); `pex_reconstruct_ipd()` (D76); treatment switching: `pex_rpsftm()` (D304), `pex_two_stage()` (L44); several ways out: `competing_prob()`, `rescale_competing()` (D142); gamma, beta and trigonometric functions (`.pex_special_funs`, allowed, not reserved, D340); a formula over the cycles (`pex_formula_over_time()`, `.pex_base_env()`, D342)
- Analyses: frontier (D51), INMB, horizon (D58), by state (D59; a simulation's by its `state_item`, D176; its trace `state_trace`, D177), survival (D63), observed (D68; a simulation's base case: step curve, years, budget, D168), DSA, threshold (D49), optimal strategy over each range (`pex_oneway()`, D198), two-way (D52; a simulation's: the same patients in every run, D169; maps of the INMB and a two-way PSA, D203), scenarios (D47; PSA of one, D92; of all at once, D185; of every subgroup, D187), PSA (Gaussian copula, D53; Latin hypercube, D196; sets of samples drawn by rows, `pex_set_samples()`, D127, added from files, `R/pex_app_samples_f.R`; made elsewhere, `pex_psa()`, D137, `R/pex_app_external_f.R`), CEAC, expected loss (D66), EVPI, EVPPI (D50; groups D69; GP D93; over thresholds D246), EVSI (D106; more designs D247), ENBS (D107, D109; smoothed, D213), SEs (D108), population (D56; continuous, D213), convergence (D57), budget impact (D72, D94, D95; outcomes, states, market shares D206; price changes, scenarios of the table D214; people already in a state D222), severity: NICE's QALY shortfall weights (`pex_severity()`, `pex_general_qalys()`, D223), distributional (`pex_dcea()`, D229), subgroups (D87), calibration (D101; Bayesian, its posterior a set for the PSA, D205; predictive intervals, priors and posteriors drawn, D207; counts as targets, binomial, D250); use of resources of units in a simulation's base case (`.pex_res_seize()`/`.pex_res_release()`, D339; priorities, warm-up, costs, D355); survival diagnostics and PSA bands (D349); weighted and truncated fits, generalized F, multi-state fits (D350); PSA constraints, chosen inputs, extremes, DSA links, left-out strategies, one-page summary, distributions fitted to data (D351); nested EVPPI, regression checks, EVIC, EVSI by importance sampling, Gaussian approximation and moment matching (D352); units over time (`resources$schedule`, the run's `.pex_capacity_plan` applied by the constrained engine before events at its times, rises served one by one, falls only of freed units, D347)
- Plots: PNG/SVG/PDF links under every app plot (`.pex_plot_downloads()`, `.pex_plot_file()`, D257), with a title and axis ranges of one's own (`pex_plot_frame()`, option `pexeasy.plot_frame`, read by `.pex_frame()`, L45); every app plot has a line under it that reads it at the pointer (Shiny's hover, D123): `.pex_readout_plot()` records the panels the plot functions draw (`.pex_readout_panel()`, `.pex_readout_items()`; no-ops outside it) and `.pex_readout_text()` reads the nearest computed point, or the item nearest the pointer
- Numbers: QALYs and life years too small for 3 decimals get the decimals that give a column's smallest value two significant digits (`.pex_fmt_small()`, `.pex_fmt_rows()`, D120); text is a number only in decimal notation (`.pex_as_number()`, the grid's `NUMBER`, D133)
- Save/share: JSON (`jsonlite::parse_json` only; D83), links (D73), R script, CSV, Excel workbook (`pex_write_xlsx()`, base R, D227), HTML report (no scripts, CSP; D48), methods (D84; CHEERS 2022 checklist, D189), both also as Word documents (`R/pex_docx_f.R`, base R zip, D212), changes (D80); UTF-8 in any locale (D135)
- Validated: `pexeasy_validation.Rmd` reads `tools/pex_crossvalidate.R`'s CSV (7,354 numbers agree) against WARDEN, heemod, hesim, flexsurv, flexsurvcure, survHE, dampack, BCEA, mgcv, voi and rdecision (trees, Markov; scratch library); HIV ICER 6,276, THR 2,199

The simulation engine (WARDEN's code, included and adapted): DES engine, constrained engine (`resource_discrete()`), PSA/DSA/scenarios, `run_sim_parallel()`, `random_stream()`. Examples: 32 (`pex_example()`; templates by decision problem in *Start a new model*, `.pex_templates`, D210), new in D174 `heart_valve`, `tkr`, `diet_tree`, `tegaderm_tree`, `thr_sim`, `sick_sicker_microsim`; in D175 `cancer_sim` (hesim paper's oncology example); in D333 `lines_psm` (hesim's partitioned survival vignette, its three patients as subgroups); in D334 `cancer_severity` (`cancer_psm` with the severity weight's and the distributional analysis' settings).

### Tech stack

- **Language**: R (>= 4.1.0) with Rcpp (WARDEN's C++ in `src/`; PExEasy's `pex_signals.cpp`, `pex_crypto.cpp`)
- **Imports/Suggests**: see DESCRIPTION; PExEasy needs only Suggests `shiny (>= 1.11.0)`, `bslib (>= 0.6.0)`, `jsonlite` (openssl only for locked files in R, D372); flexsurv is in Suggests (its fits, examples, tests): its distributions are PExEasy's own, `R/distributions_f.R`, unexported (D180)
- **Front end**: bslib `page_navbar(fillable = FALSE)`, JS grid binding `inst/pexeasy/www/pex-grid.js`, `pex-web.js` (web only), base graphics, palette `.pex_pal`
- **Docs**: roxygen2 7.3.2 (matches `RoxygenNote`; newer roxygen rewrites every Rd)
- **Cloud container**: `Rscript` (R 4.3.3) with scratchpad scripts instead of the Windows paths above; cross-check packages in scratch libraries; the locale is C, so also run tests with `LANG=C.UTF-8`; several cores need a scratch install (`R_LIBS`), `test_file(load_package = "installed")`; `devtools::test()` quits after 10 failures and skips the remaining files: run with `testthat::set_max_fails(Inf)`
- **Tests**: testthat (edition 3)
- **Test frequency** (user, 24 December 2026; D157): "Please keep on developing with very minimal test ... just do the testing later"; "keep validations minimal, paperwork just as much as required, and you take decisions". So: write tests with the code but do not run them while building (at most one quick call that the new code runs); test and validation runs wait for a testing pass or the release (full suite, R CMD check, cross-check with large runs, web checks, macOS); before a merge into main, one browser check. Short notes; decision entries only for real choices; test changes allowed when a recorded decision changes the expected result or for renames/wording, never to make broken code pass, each listed in the commit and in progress.md's "Changed tests" for the user's later review

### Function Index

The function index is stored in `.claude/function_index.md`. Make sure to update that file whenever you make changes to the code so the lines are always up to date.

### Test files

- WARDEN: `test-input_f.R`, `test-resource_discrete.R`, `test-resource_helpers.R`, `test-queues.R`, `test-utilities.R`, `test-validate.R`, `test-model_runs.R`, `test-regression_{ssd,ssd_constrained,eBC,inputs_selector}.R` (vignettes; `skip_on_cran()`); PExEasy's tests of WARDEN's code: `test-calculator_f.R` (helpers, compiled `qcond_gompertz()`; D114's problems as skipped tests), `test-RcppExports.R` (compiled conditional quantiles, `luck_adj()`, `qtimecov()`; D115's corrected), `test-results_summary_f.R` (summaries, CEAC, EVPI; D116's corrected), `test-regression_markov.R` (corrected Markov article, D45)
- PExEasy: `test-pex_{name}.R` per `R/pex_{name}.R` (expr, model, engine, analysis, io, survival_fit, fit_survival, reconstruct_ipd, plot, report, methods, app_grid, app, app_guided, app_fit, app_wizard, app_samples, app_external, app_digitize, des, subgroups, calibrate, tree, life_table, docx, switching, plot_psa, multiway, survival_predict, sim_step, network, evppi_methods, sd, spatial, continuous, groups), `test-PExEasy-package.R`; helpers in `helper-pex.R`, `helper-pex-calibration.R`

**Key constraint for regression test deferred expressions**: `add_item()`/`add_tte()`/`add_reactevt()` capture expressions unevaluated via `substitute()`. When `run_sim()` evaluates them, it looks up names in sim_env → `.GlobalEnv` only. Test-level variables are NOT visible. All data values must be inlined in the deferred expressions; use `list(base=..., DSA_min=..., DSA_max=...)[[sens_name_used]]` for sensitivity dispatch.

### Code style & naming conventions

- Use base pipe `|>` not `%>%`; `\() ...` for single-line anonymous functions, `function() {...}` otherwise
- `*_f.R` function files; `test-{name}.R` mirrors `R/{name}.R`
- Rcpp wrappers end with `_cpp`; vectorised discounting with `_v`; `_old` = legacy R superseded by Rcpp
- PExEasy: exported functions start with `pex_` (plus `run_pexeasy()`, `pexeasy_app()`, conversion helpers such as `rescale_prob()`); internal helpers `.pex_`; error messages name the section and row in plain language; an exported function taking a model starts with `model <- .pex_read_model(model, "fn")` (D71)
- Sensitivity/PSA iterations use `sens` (integer index)

### Known bugs & next TODOs

- main = the branch at 585ba8b (fast-forwarded 27 Dec, live site published); after each round, fast-forward main once the branch's preview passes (each push to main republishes the site)
- Mori for the parallel engine: evaluated and not used (D332)
- Update `"i"` iterator with `pat_i` (clearer)
- Tools survey 2 (bottom-up, 26 Dec): `notes/tools-survey-2/REPORT.md` (protocol, briefs, data, `build.py`); its candidate features are MASTER.md items 93-109 (Proposed, the user's choice)
- MASTER items 147 and 207-250 (Recommended, Optional, Large) built 26 Dec, batches 16-22 (D364-D371), tests written not run; 251 built 27 Dec (password-locked files, openssl in Suggests, D372), 262 built 27 Dec (`pex_pomdp()`, `pex_rl()`, D373); tests written not run. 27 Dec (D374-D378): 144, 148, 254, 258, 260 built, and 145, 252 without transmission (tests written not run); 143, 150-153, 253, 257, 261 after the release; 255 done by design
- Next: `notes/MASTER.md`, the master list (regrouped 27 Dec, D374): 1. Open (your choice; to build after the testing pass: 86, 88), 2. Check, test and release (T1-T28; T27 holds item 108), 3. After the release, 4. Gaps and limits (L items by kind), 5. Cancelled (one status for all that will not be done), 6. Done (11 topic groups, hidden unless "Show done items"); item numbers fixed; the page has a clickable contents box. After any change: `Rscript notes/master/build.R`, then republish the private artifact 911277d9-3015-450e-8ac9-9033326a3c01 (publish_files, `index.html` from `notes/master/index.html`, base_version from get_artifact). User (25 Dec): tool improvements, testing passes later; pilot just before release; live Excel after it (72, built last); no infectious-disease or transmission models ever; meta-analysis and evidence synthesis a separate project (8-11 cancelled); other languages (74) and templates of published disease models (7) cancelled
- Example `markov_sim` counts backward (11.13, 11.15; D45; report A3); WARDEN's articles left the site (D174)
- WARDEN's distribution helpers (D114, D170): corrected (11.28); `draw_tte()`'s `beta_tx` has no effect when left out (11.102); `beta_tx`'s directions are WARDEN's design
- WARDEN's changing curves (D115, D171): `qtimecov()` and `luck_adj()` corrected (11.29); no dt warning, any Gompertz shape (11.102); PExEasy's checks: `.pex_qtimecov_checks`, `.pex_qtimecov_pars`
- WARDEN's results summaries (D116, D172): corrected (11.30), PExEasy does not call them; ICER cells without "(NA; NA)", a dplyr message (11.102)
- Post-v1: referenced definitions behind the "i" buttons
- After 10.39 (D126): `rpoisgamma()` and `draw_tte()` give R's own messages for text; draws' parameters are checked for the first patient only (D126, 11.34); WARDEN's `extract_from_reactions()` fails on `qtimecov()`'s `function(.time)`
- Postponed (D143): notes/PLAN.md 5.4

### Test scenarios not yet completed

- No tests for `run_sim_parallel()` PSA edge cases
- PExEasy server: `shiny::testServer()` covers most flows; DSA/PSA buttons and plots only by Playwright walkthroughs
- The web version: `tools/check_pexeasy_web.R` (D117) covers the start, three examples, two DSAs, PSA, report, methods, files, a link, the curve card, the digitizer, samples, a PSA from files, a simulation's files, the About card; nothing to undo after a model opens (D118); it runs by hand before a release (`check: full`); no unit tests of the JS files
