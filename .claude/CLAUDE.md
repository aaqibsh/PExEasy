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

**PExEasy** v0.0.0.9000 is a standalone package for PEx Easy (D81). It includes WARDEN 2.0.6 (DES for HTA, NICE TSD 15; Javier Sanchez Alvarez, aut/cph), unchanged except that its compiled code registers as PExEasy (`Rcpp::compileAttributes()` after C++ changes); credits in `inst/COPYRIGHTS`, `inst/CITATION`, `?PExEasy`, README; WARDEN's history `inst/NEWS-WARDEN.md`; reuse audit D82; placeholder maintainer (no personal details in the repo).

**PEx Easy** (files `R/pex_*.R`, `inst/pexeasy/`) is a point-and-click browser app plus R API for **Markov cohort models** (discrete-time, discrete-state) and **partitioned survival models** (`type = "psm"`, D62); **patient-level simulations** (`type = "des"`, D86: items, events, reactions, outcomes translated for WARDEN's `run_sim()` in `R/pex_des_f.R`; examples `warden_` + `ssd`, `markov`, `inputs`, `ssd_stream`, `ebc`, `uncertainty`, `cycles`, `no_cycles`, `ipd`, `colon`, `colon_cycles` (`flexsurv::q*`), `ssd_constrained` (D90: `resources`, `seize()`/`release`, `constrained`), `scotcvd` (D91: `adj_val(vectorized)`); streams: `random_stream()` items, `draw_n()`/`random_n()`, action `set_random_n`; `cycle` accrual; `qtimecov()`/`adj_val()` of `at`; section `patient_data`, `patient_value()`, draws by `patient_rows`/`patient_weight` via `replicate_profiles()`; `psa`, `mvrnorm()`; `pex_replicate()`: plot, card, report, methods; `pex_event_effects()`, event diagram in `pex_diagram_svg()` (D96); yearly `results$cycles`, `survival`); desktop only, run on demand: `sim_res()`, `.pex_des_run_inputs()`; `cores` for PSA/`pex_replicate()`: `run_sim_parallel()`, needs `library(PExEasy)`, options/plan restored). Users: HEOR experts, later non-experts. Decisions: `DECISIONS.md` (`[discuss]` = user's input); plan, status: `progress.md`; article `vignettes/articles/pexeasy.Rmd`. Web version: `tools/build_pexeasy_web.R` builds a static Shinylive/webR app (sources `R/pex_*.R` + `qbeta_mse`/`qgamma_mse`, never the package; options `pexeasy.web`, `pexeasy.version`); the pkgdown workflow puts it in `docs/app` (D43, D44).
- Model: states, strategies, cost categories, parameters (value, distribution, SE/min/max, DSA low/high; SE from a CI: `pex_se_from_ci()`, D60), correlations (PSA only; `pex_set_covariance()`, *Paste a matrix*, D65), calculations (formulas), lookup tables, transitions/state values/entry values per strategy as formulas; complement `C`/`#`; time in the current state (`cycle_in_state`, `time_in_state`; states column `max_cycle_in_state`, NA = whole horizon; D54); partitioned survival (`type = "psm"`: a `curves` row per alive state = share in it or an earlier state, evaluated at cycle boundaries; one dead state; one-off values only on it; a curve above a later one is lowered with a warning; example `cancer_psm`; D62); starting shares per strategy (`initial_shares`, Markov; no row = 0; D97); values at the start (`start_values`: once, undiscounted, in cycle 1; D98); `pex_validate()` also warns about likely mistakes (D67); `pex_checklist()`: done/to do/check (app *Next steps*, step 8, report; D79); observed survival (`observed`; results-neutral; `.pex_observed()`; D68)
- App editing: undo/redo (100 steps, `set_model()` in `.pex_server`; `results_version`/`.pex_same_results()` keep analyses current when only results-neutral sections change, also in `pex_report()`); renaming a state/strategy follows row ids, renaming a parameter/calculation/table rewrites formulas and scenarios (`.pex_rename_symbols`, D27); *Add a copy* of a strategy (`.pex_copy_strategy`, D61); *Model type* on Start shows the type's build steps (`type_pages`, `show_type()`); *Start a new model* dialog builds an outline (`.pex_skeleton_model()`, D64); step *6a. Fit survival curves* (`R/pex_app_fit_f.R`, D77: file or pasted curves; one undo step); web-only *Guide* link (D46); two views (D85, `R/pex_app_guided_f.R`): expert (master), guided (notes `.pex_guided()`, 4 options hidden by `.pex_expert()`); the view is a cookie class set by `pex-app.js`, never an input
- Engine: trace m_t = m_{t-1} P_t vectorized over runs (PSM: shares from the curves, `curves_at()`/`psm_shares()`); trapezoid/start/end correction; discount from cycle start or end; utilities annual x cycle length; costs per cycle; invalid probabilities are errors; a state using the time in it keeps a runs x cycles-in-state tunnel
- Formulas are sandboxed: AST whitelist, `emptyenv()` parent, no function definitions or `$`/`[[`; survival helpers `tp_exponential()` ... `tp_gengamma()` give 1 - S(t + h)/S(t) and `surv_exponential()` ... `surv_gengamma()` give S(t), with flexsurv's parametrizations (`?pex_survival`, D55, D62); Royston-Parmar splines `tp_spline()`/`surv_spline()` and `_odds`/`_normal` forms take `gamma` and `knots` as `c()`, the only place formulas allow `c()` (one row per run; gamma1 > 0; a rising PSA sample stops the model; D70); `pex_survival_fit()` turns a flexsurv fit (read, never called) into parameters, correlations and formulas; `pex_add_survival_fit()` adds them (D74); `pex_fit_survival()` fits seven distributions to data in base R (BFGS, then Newton; plots incl. hazards; D75, D78); `pex_reconstruct_ipd()` rebuilds patient data from a published KM curve (D76)
- Analyses: ICER frontier (strong/extended dominance; `pex_plot_frontier()`, D51), pairwise INMB, by time horizon (`pex_horizon()`; D58), by health state (`pex_by_state()`; D59), survival (`pex_survival_summary()`; D63), vs observed (`pex_compare_observed()`: largest difference; D68), DSA tornado, threshold (`pex_threshold()`: INMB = 0 by grid + `uniroot()`; D49), two-way map (`pex_twoway()`; D52), scenarios (each run as its own model; D47; PSA of one: `pex_run_psa(scenario =)`, D92), PSA (seeded inverse-CDF sampling; heemod's Gaussian copula, D53; `as.data.frame()`: samples CSV), CEAC, expected loss curves (`pex_expected_loss()`, D66), EVPI, EVPPI per parameter (`pex_evppi()`: Strong et al. regression, mgcv's "cr" spline in base R; D50) and of groups of 2-4 parameters (mgcv's `te(bs = "cr")` in base R, `.pex_tensor_fit()`; model section `parameter_groups`, results-neutral; D69), 5+ in R (voi's GP, `.pex_gp_fit()`; D93), EVSI (`pex_evsi()`, `pex_plot_evsi()`: voi's designs by regression; app card, report/methods `evsi`; D106), per person or a population (`pex_population()`; D56), PSA convergence (`pex_convergence()`; D57), budget impact (`pex_budget_impact()`: yearly starters, section `budget`, undiscounted; D72; of a PSA: `costs_by_year`, D94; of scenarios: `costs_by_cycle`, D95), subgroups (`pex_run_subgroups()`: population = weighted means; sections `subgroups`/`subgroup_values`, `pex_set_subgroups()`; app tab, report, methods; D87), calibration (`pex_calibrate()`: shares at times, `keep_trace`; sections `calibration_targets`/`_parameters`; `pex_compare_targets()`, `pex_plot_calibration()`; app, report, methods; D101)
- Save/share: JSON (`jsonlite::parse_json` only, exact numbers; holds `pex_analysis_settings()`, results-neutral; app *Save*, unsaved mark, close warning: `pex-app.js`; D83), links (`pex_to_link()`/`pex_from_link()`: gzipped JSON in URL-safe base64 after `#model=`, length-checked; `pex-web.js` sends the hash as `shared_model`; D73), standalone R script, CSV results, HTML report (`pex_report()`: no scripts, CSP, PNG plots; D48); methods file (`pex_methods()`: fixed sentences and equations, Markdown or HTML; card *Methods*; D84); `pex_changes()`: changes between two versions (app card *Changes*; D80)
- Validated (`pexeasy_validation.Rmd` reads `tools/pex_crossvalidate.R`'s CSV: 4,252 agree): HIV (ICER 6,276), THR (2,199), DARTH Sick-Sicker (weights `w`, D31), simulations (`warden_*` incl. colon PSA = WARDEN articles' code exactly, its timed outputs by year, two cores = one, drawn patients, closed forms, illness-death vs flexsurv `totlos.fs()`, hesim `IndivCtstm`, 3 SE), WARDEN `run_sim()` cohort (exact with `accum_backwards = TRUE`, continuous discount) and microsimulation (1.96 SE; time Sick per person 3 SE), heemod (`state_time`, survival/spline curves, `define_part_surv()`, `define_inflow()` budget impact, vignettes a, c-k; KM as tables, D100; exact; PSA 3 SE, D99), hesim (`Psm`, spline fits exact, their PSA 3 SE, D70; `dr = log(1.06)`; by state exact; THR PSA with correlated coefficients 3 SE; mlogit vignette as formulas and subgroups, `cea()`/`cea_pw()` exact, D102), flexsurv (`pex_survival_fit()` of 11 fits exact, PSA vs `normboot.flexsurvreg()` 3 SE, D74; `pex_fit_survival()` within 1e-5, D75; hazards exact, D78), survHE's `digitise()` (same counts; D76), dampack (expected loss, D66; DSA, D104; CEA, D105), BCEA (D45), mgcv EVPPI/EVSI regressions (`s(bs = "cr")`, `te()`; 1%; D50, D69, D106; EVSI closed forms 3 SE), voi's GP (exact; D93)

WARDEN (included): DES engine, event queue per patient; constrained engine (`shared_input()`, `resource_discrete()`); PSA/DSA/scenarios; `run_sim_parallel()`; debug mode; `random_stream()`.

### Tech stack

- **Language**: R (>= 4.1.0) with Rcpp (C++ in `src/`)
- **Imports/Suggests**: see DESCRIPTION; PEx Easy needs only Suggests `shiny (>= 1.11.0)` (`updateOn = "blur"`), `bslib (>= 0.6.0)`, `jsonlite`
- **PEx Easy front end**: bslib `page_navbar(fillable = FALSE)`, custom JS input binding `pexeasy.grid` (`inst/pexeasy/www/pex-grid.js`), `pex-web.js` (web only: downloads via fetch + Blob), base graphics plots (`plotOutput(fill = FALSE)`), dataviz palette in `.pex_pal`
- **Docs**: roxygen2 7.3.2 (matches `RoxygenNote`; newer roxygen rewrites every Rd)
- **Cloud container**: `Rscript` (R 4.3.3) with scratchpad scripts instead of the Windows paths above; heemod, hesim, dampack, BCEA: cross-check only (scratch library); the locale is C, so also run tests with `LANG=C.UTF-8`; several cores need a scratch install (`R_LIBS`), `test_file(load_package = "installed")`
- **Tests**: testthat (edition 3)
- **C++ (WARDEN's)**: `src/*.cpp`: event queue, conditional quantiles, luck adjustment, discounting, resource constraints, Poisson-gamma

### Function Index

The function index is stored in `.claude/function_index.md`. Make sure to update that file whenever you make changes to the code so the lines are always up to date.

### Test files

- `tests/testthat/test-input_f.R` — `R/input_f.R` (add_item, queues, event wrappers)
- `tests/testthat/test-resource_discrete.R` — `resource_discrete()`, constrained DES
- `tests/testthat/test-queues.R` — event queue operations
- `tests/testthat/test-model_runs.R` — full runs (run_sim, run_sim_parallel)
- `tests/testthat/test-regression_{ssd,ssd_constrained,eBC,inputs_selector}.R` — regression tests of those vignettes (64); `skip_on_cran()`
- PEx Easy: `helper-pex.R` (`pex_test_three_state()`, `pex_add_correlations()`, `pex_thr_vcov()`, hand-built tunnels `pex_tunnel_reference()`/`pex_tunnel_totals()`, PSM `pex_test_psm()`/`pex_psm_hand()`, `pex_add_parameter_groups()`), `test-pex_expr_f.R` (sandbox, conversions, survival helpers incl. splines vs stats/flexsurv), `test-pex_model_f.R` (normalization, checks), `test-pex_engine_f.R` (hand-computed traces, published models, tunnels by hand and heemod, `tp_` helpers, WARDEN cohort, PSM by hand and vs `pweibull()`), `test-pex_analysis_f.R` (every analysis; mgcv, dampack and BCEA reference values), `test-pex_io_f.R` (JSON/link/R script round trips, damaged links), `test-pex_survival_fit_f.R` (vs flexsurv `summary()`, covariates, PSA moments), `test-pex_fit_survival_f.R` (fits vs flexsurv, gengamma near Q = 0, Kaplan-Meier vs `survfit()`), `test-pex_reconstruct_ipd_f.R` (Guyot's code, `bc`), `test-pex_plot_f.R`, `test-pex_report_f.R` (escaping, sections, stale results), `test-pex_methods_f.R` (equations, analyses, escaping), `test-pex_app_grid_f.R` (grid get/set, renames), `test-pex_app_f.R` (UI builds, payloads, simulation pages, web sources run without the package), `test-pex_app_guided_f.R` (notes hold no inputs, expert-only options, switch), `test-PExEasy-package.R` (app path, credits, CITATION), `test-pex_app_fit_f.R` (fit page readers, formulas, `testServer()` flows), `test-pex_des_f.R` (checks, exact WARDEN examples, closed forms, script, cores), `test-pex_subgroups_f.R` (vs hand-changed runs, every type), `test-pex_calibrate_f.R` (bounds, starts, sections)

**Key constraint for regression test deferred expressions**: `add_item()`/`add_tte()`/`add_reactevt()` capture expressions unevaluated via `substitute()`. When `run_sim()` evaluates them, it looks up names in sim_env → `.GlobalEnv` only. Test-level variables are NOT visible. All data values must be inlined in the deferred expressions; use `list(base=..., DSA_min=..., DSA_max=...)[[sens_name_used]]` for sensitivity dispatch.

### Code style & naming conventions

- Use base pipe `|>` not `%>%`
- Use `\() ...` for single-line anonymous functions; `function() {...}` for multi-line
- File naming: `*_f.R` for function files (e.g., `input_f.R`, `calculator_f.R`)
- Test files: `test-{name}.R` mirrors `R/{name}.R` (e.g., `test-input_f.R`)
- Rcpp wrapper functions end with `_cpp` (internal); R-level wrappers drop that suffix
- Vectorised Rcpp versions of discounting functions end with `_v` (e.g., `disc_cycle_v()`)
- `_old` suffix = legacy R implementations superseded by Rcpp
- PEx Easy: exported functions start with `pex_` (plus `run_pexeasy()`, `pexeasy_app()` and the conversion helpers such as `rescale_prob()`); internal helpers start with `.pex_`; error messages name the section and row in plain language; an exported function that takes a model starts with `model <- .pex_read_model(model, "fn")` (normalizes as `pex_model()` does, warns about unknown names; D71)
- Sensitivity/PSA iterations use `sens` (integer index) throughout

### Known bugs & next TODOs

- Update parallel engine with **Mori** package
- Update `"i"` iterator with `pat_i` (clearer, fewer bugs)
- No known bugs in the resource engine (v2.0.5 review)
- PEx Easy: test fixes await permission (`progress.md` 5.1): 1-9 (CEAC ... UTF-8 plots); 10 `|` in methods; 11 HIV discount timing (D85); 12 `pending_analysis()`; 14-15 9.11; 16 analyses of simulations (9.12b); 17 `paste0()` (9.12a); 18 cores under `load_all()`; 19 `$row` (9.14); 20 guided notes (Subgroups); 21-22 9.18 (first-event LYs; `tapply()` dims); 23 10.1 draws below 0; 24 groups of 5+; 25 `psa` shadowed (10.3); 26 10.5 number parsing; 27 10.6 `<code>`; 28 10.7 "at the start"; 29 10.10 `unname()`; 30 10.15 EVSI few values; 31 10.15b quote
- WARDEN article `example_markov.Rmd` counts the start twice, drops cycle 30 (forward accumulation; D45 [discuss])
- `progress.md` 8: 8.4 item 11 open; post-v1: referenced definitions behind the "i" buttons
- `progress.md` 9 (D86): done but 9.12b (5.1 item 16); web engine deferred; Sobol awaits the user
- `progress.md` 10: two-way PSA; 10.12 held (D103); `[discuss]` items in `DECISIONS.md`
- WARDEN's per-patient seeds (L'Ecuyer, affine in `i`) give dependent, biased draws (D103 [discuss])

### Test scenarios not yet completed

- No dedicated test files for `R/calculator_f.R` (distribution helpers) and `R/results_summary_f.R` (CEAC, EVPI, summaries)
- No tests for `run_sim_parallel()` PSA edge cases, `adj_val(vectorized_f = TRUE)`, or `qtimecov()`/`luck_adj()` alone
- PEx Easy server: `shiny::testServer()` covers grid edits, guards, replacing/sharing models, most analyses, report and methods downloads; DSA/PSA buttons and plots only by Playwright walkthroughs
- No automated JS checks; the web build is checked by hand (Playwright, local `python3 -m http.server`)