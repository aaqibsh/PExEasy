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

**PEx Easy** (files `R/pex_*.R`, `inst/pexeasy/`) is a point-and-click browser app plus R API for **Markov cohort models** (discrete-time, discrete-state) and **partitioned survival models** (`type = "psm"`, D62); **patient-level simulations** (`type = "des"`, D86: items, events, reactions, outcomes translated for WARDEN's `run_sim()` in `R/pex_des_f.R`; example `warden_ssd`; desktop app only, run on demand: `sim_res()`, `.pex_des_run_inputs()`). Users: HEOR experts, later non-HEOR researchers. Run: `run_pexeasy(pex_example("hiv"))`. Decisions are in `DECISIONS.md` (D01+, `[discuss]` items need the user's input); plan and status in `progress.md`; article `vignettes/articles/pexeasy.Rmd`. Web version: `tools/build_pexeasy_web.R` builds a static Shinylive/webR app (sources `R/pex_*.R` + `qbeta_mse`/`qgamma_mse`, never the package; options `pexeasy.web`, `pexeasy.version`); the pkgdown workflow puts it in `docs/app` (D43, D44).
- Model: states, strategies, cost categories, parameters (value, distribution, SE/min/max, DSA low/high; SE from a CI with `pex_se_from_ci()` or the app's calculator, D60), correlations between parameters (PSA only; SEs and correlations from a covariance matrix with `pex_set_covariance()` or *Paste a matrix*, D65), calculations (formulas), lookup tables, transitions/state values/entry values per strategy as formulas; complement `C`/`#`; time in the current state (`cycle_in_state`, `time_in_state`; states column `max_cycle_in_state`, NA = whole horizon; D54); partitioned survival (`type = "psm"`: a `curves` row per alive state = share in it or an earlier state, evaluated at cycle boundaries; one dead state; one-off values only on it; a curve above a later one is lowered with a warning; `transitions` and `curves` both kept; example `cancer_psm`; D62); `pex_validate()` also warns about likely mistakes (D67); `pex_checklist()`: tasks done/to do/check (app *Next steps*, step 8, report; D79); observed survival (`observed`: strategy, curve, time, survival; changes no result; `.pex_observed()` serves checks, plot and comparison; D68)
- App editing: undo/redo (100 steps, `set_model()` in `.pex_server`; `results_version`/`.pex_same_results()` keep analyses current when only results-neutral sections change, also in `pex_report()`); renaming a state/strategy follows row ids, renaming a parameter/calculation/table rewrites formulas and scenarios (`.pex_rename_symbols`, D27); *Add a copy* of a strategy (`.pex_copy_strategy`, D61); *Model type* on Start shows the type's build steps (`type_pages`, `show_type()`; a PSM states grid hides `initial`/`max_cycle_in_state`); *Start a new model* dialog builds an outline (`.pex_skeleton_model()`, D64); step *6a. Fit survival curves* (`R/pex_app_fit_f.R`, D77: file or pasted published curves, fits, parameters and formula in one undo step); web-only *Guide* link (D46); two views (D85, `R/pex_app_guided_f.R`): expert (master), guided (notes `.pex_guided()`, 4 options hidden by `.pex_expert()`); the view is a cookie class set by `pex-app.js`, never an input
- Engine: trace m_t = m_{t-1} P_t vectorized over runs (PSM: shares from the curves, `curves_at()`/`psm_shares()`); trapezoid/start/end correction; discount from cycle start or end; utilities annual x cycle length; costs per cycle; invalid probabilities are errors; a state using the time in it keeps a runs x cycles-in-state tunnel
- Formulas are sandboxed: AST whitelist, `emptyenv()` parent, no function definitions or `$`/`[[`; survival helpers `tp_exponential()` ... `tp_gengamma()` give 1 - S(t + h)/S(t) and `surv_exponential()` ... `surv_gengamma()` give S(t), with flexsurv's parametrizations (`?pex_survival`, D55, D62); Royston-Parmar splines `tp_spline()`/`surv_spline()` and `_odds`/`_normal` forms take `gamma` and `knots` as `c()`, the only place formulas allow `c()` (one row per run; gamma1 > 0; a rising PSA sample stops the model; D70); `pex_survival_fit()` turns a flexsurv fit (read, never called) into parameters on flexsurv's scales, `fit$cov` correlations and formulas per covariate pattern (as `form.model.matrix()`); `pex_add_survival_fit()` adds them (D74); `pex_fit_survival()` fits seven distributions to data in base R (BFGS, then Newton; a group acts on the location parameter; plots of curves, hazards, log cumulative hazards; D75, D78); `pex_reconstruct_ipd()` rebuilds patient data from a published Kaplan-Meier curve (Guyot 2012: the authors' code's counts exactly, `hist()` included; its five failures guarded; D76)
- Analyses: ICER frontier (strong/extended dominance; `pex_plot_frontier()`, D51), pairwise INMB, results by time horizon (`pex_horizon()`: running totals of `results$cycles`; D58), results by health state (`pex_by_state()` from `results$by_state`; D59), survival curves from the trace (`pex_survival_summary()`, `pex_plot_survival()`; D63), comparison with observed survival (`pex_compare_observed()`: largest difference within the horizon; D68), DSA tornado, one-parameter threshold (`pex_threshold()`: INMB = 0 by grid + `uniroot()`; D49), two-way map of the optimal strategy (`pex_twoway()`, `pex_plot_twoway()`; D52), scenarios (named sets of changes to parameters, calculations or settings, each run as its own model; D47), PSA (seeded inverse-CDF sampling; correlated parameters through heemod's Gaussian copula on the same uniforms, D53), CEAC, expected loss curves (`pex_expected_loss()`, D66), EVPI, EVPPI per parameter (`pex_evppi()`: Strong et al. regression, mgcv's "cr" spline in base R or a line, GCV factor 1.4; D50) and of groups of 2-4 parameters (mgcv's `te(bs = "cr")` in base R, `.pex_tensor_fit()`; model section `parameter_groups`, results-neutral; D69), per person or for a population (`pex_population()`, `population` argument; D56), PSA convergence (`pex_convergence()`; D57), budget impact (`pex_budget_impact()`: each year's starters from the model section `budget`, followed from the model's start, undiscounted, from `results$cycles_by_category`; D72)
- Save/share: JSON (`jsonlite::parse_json` only, exact numbers; holds `pex_analysis_settings()`, results-neutral; app *Save*, unsaved mark, close warning: `pex-app.js`; D83), links (`pex_to_link()`/`pex_from_link()`: gzipped JSON in URL-safe base64 after `#model=`, length-checked; `pex-web.js` sends the hash as `shared_model`; D73), standalone R script, CSV results, HTML report (`pex_report()`: no scripts, CSP, base64 PNG plots; D48); methods file (`pex_methods()`: fixed sentences and equations, Markdown or HTML; card *Methods*; D84); `pex_changes()`: changes between two versions (app card *Changes*; D80)
- Validated (article `pexeasy_validation.Rmd` reads the CSV of `tools/pex_crossvalidate.R`; 1,368 numbers agree): published HIV (ICER 6,276), THR (2,199) and DARTH Sick-Sicker (tutorial weights as calculation `w`, D31), simulations (`warden_ssd` = example_ssd's code exactly, closed forms, an illness-death model vs flexsurv `totlos.fs()` and hesim `IndivCtstm`, 3 SE), WARDEN `run_sim()` cohort (exact with `accum_backwards = TRUE` and continuous-discount factor (1-1/1.03)/log(1.03)) and microsimulation (within 1.96 SE; time spent Sick per person within 3 SE), heemod (incl. `state_time`, survival and spline curves, `define_part_surv()`, open cohorts via `define_inflow()` for the budget impact; exact), hesim (`Psm` and spline fits exact, their PSA within 3 SE, D70; `dr = log(1.06)`; results by state exact; THR PSA with correlated coefficients within 3 SE), flexsurv (`pex_survival_fit()` of 11 fits to `bc` exact, PSA vs `normboot.flexsurvreg()` within 3 SE, D74; `pex_fit_survival()` vs `flexsurvreg(reltol = 1e-15)` within 1e-5, SEs 0.01%, D75; hazards exact, D78), survHE's `digitise()` (identical counts; D76), dampack (incl. expected loss curves, D66), BCEA (D45) and mgcv for the EVPPI regressions (`s(bs = "cr")`, `te()`; within 1%; D50, D69)

WARDEN (included): DES engine with an Rcpp event queue per patient; resource-constrained engine (`shared_input()`, `resource_discrete()`); PSA/DSA/scenarios; `run_sim_parallel()`; Rcpp discounting, conditional quantiles, luck adjustment; debug mode; `random_stream()`.

### Tech stack

- **Language**: R (>= 4.1.0) with Rcpp (C++ extensions compiled via `src/`)
- **Imports/Suggests**: see DESCRIPTION; PEx Easy needs only Suggests `shiny (>= 1.11.0)` (`updateOn = "blur"`), `bslib (>= 0.6.0)`, `jsonlite`
- **PEx Easy front end**: bslib `page_navbar(fillable = FALSE)`, custom vanilla JS input binding `pexeasy.grid` (`inst/pexeasy/www/pex-grid.js`), `pex-web.js` (web only: downloads via fetch + Blob), base graphics plots (`plotOutput(fill = FALSE)`), dataviz palette in `.pex_pal`
- **Docs**: roxygen2 7.3.2 (matches `RoxygenNote`; newer roxygen rewrites every Rd)
- **Cloud container**: `Rscript` (R 4.3.3) with scratchpad scripts instead of the Windows paths above; heemod, hesim, dampack, BCEA only for the cross-check script (scratch library); the locale is C, so also run tests with `LANG=C.UTF-8` (as R on Windows)
- **Tests**: testthat (edition 3)
- **C++ (WARDEN's)**: `src/*.cpp`: event queue, conditional quantiles, luck adjustment, discounting, resource constraints, Poisson-gamma

### Function Index

The function index is stored in `.claude/function_index.md`. Make sure to update that file whenever you make changes to the code so the lines are always up to date.

### Test files

- `tests/testthat/test-input_f.R` — tests for `R/input_f.R` (add_item, queue functions, event wrappers, etc.)
- `tests/testthat/test-resource_discrete.R` — tests for `resource_discrete()` and constrained DES
- `tests/testthat/test-queues.R` — tests for event queue operations (new_event, modify_event, etc.)
- `tests/testthat/test-model_runs.R` — integration tests for full model runs (run_sim, run_sim_parallel)
- `tests/testthat/test-regression_{ssd,ssd_constrained,eBC,inputs_selector}.R` — regression tests of those vignettes (64); `skip_on_cran()`
- PEx Easy: `helper-pex.R` (`pex_test_three_state()`, `pex_add_correlations()`, `pex_thr_vcov()`, hand-built tunnels `pex_tunnel_reference()`/`pex_tunnel_totals()`, PSM `pex_test_psm()`/`pex_psm_hand()`, `pex_add_parameter_groups()`), `test-pex_expr_f.R` (sandbox, conversions, survival helpers incl. splines vs stats/flexsurv), `test-pex_model_f.R` (normalization, checks), `test-pex_engine_f.R` (hand-computed traces, published HIV/THR/Sick-Sicker, tunnels by hand and heemod, `tp_` helpers vs THR/sick_sicker_time, WARDEN cohort, PSM by hand and `cancer_psm` vs `pweibull()`), `test-pex_analysis_f.R` (every analysis; mgcv, dampack and BCEA reference values), `test-pex_io_f.R` (JSON/link/R script round trips, damaged links), `test-pex_survival_fit_f.R` (fitted curves vs flexsurv `summary()`, covariates, PSA moments, refusals), `test-pex_fit_survival_f.R` (fits vs flexsurv, gengamma near Q = 0, Kaplan-Meier vs `survfit()`), `test-pex_reconstruct_ipd_f.R` (Guyot's Table 1 vs his code, its failures, `bc` round trip), `test-pex_plot_f.R`, `test-pex_report_f.R` (escaping, sections, stale results), `test-pex_methods_f.R` (equations, analyses, escaping), `test-pex_app_grid_f.R` (grid get/set, renames), `test-pex_app_f.R` (UI builds, payloads, simulation pages, web sources run without the package), `test-pex_app_guided_f.R` (notes hold no inputs, expert-only options, switch), `test-PExEasy-package.R` (app path, credits, CITATION), `test-pex_app_fit_f.R` (fit page readers, placing formulas, `testServer()` flows), `test-pex_des_f.R` (checks, exact WARDEN `example_ssd`, closed forms, script)

**Key constraint for regression test deferred expressions**: `add_item()`/`add_tte()`/`add_reactevt()` capture expressions unevaluated via `substitute()`. When `run_sim()` evaluates them, it looks up names in sim_env → `.GlobalEnv` only. Test-file-level and test-block-level variables are NOT accessible. All data values must be inlined directly in the deferred expressions; use `list(base=..., DSA_min=..., DSA_max=...)[[sens_name_used]]` for sensitivity dispatch.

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
- Update `"i"` iterator with `pat_i` to make it clearer and less bug-prone
- No known bugs in the resource engine (v2.0.5 review issues resolved in the v2.0.5 patch)
- PEx Easy: test fixes await the user's permission (`progress.md` 5.1): 1-9 CEAC, EVPPI ranking, THR covariance, `pex_compare_observed` (`test-pex_analysis_f.R`), grid matrix round trip, fit groups, rebuilt `bc` round trip, Changes card (15-digit JSON), six plot tests that error in UTF-8 locales (`pex_drawn_text()`); 10 formulas with `|` in the methods file; 11 HIV discounts from the cycle end (D85 premise); 12 `pending_analysis()` in a simulation app test
- WARDEN article `example_markov.Rmd` counts the starting cohort twice and drops cycle 30 under default forward accumulation (D45 [discuss]; not changed)
- Third request (`progress.md` 8): 8.4 item 11 open; 8.5 app coverage (reasons for omissions); post-v1: referenced definitions behind the "i" buttons
- Fourth request (`progress.md` 9, D86): WARDEN's features and vignettes in the app, checked with other packages; 1a (R) and 1b (desktop pages) done; web engine deferred (user); next 9.4 checks (hesim, flexsurv), then phase 2 vignettes
- Roadmap: probabilistic scenarios in the app, EVPPI of > 4 parameters, two-way PSA, PSA of the budget impact, larger diagram font; `[discuss]` items in `DECISIONS.md`

### Test scenarios not yet completed

- No dedicated test files for `R/calculator_f.R` (distribution helpers) and `R/results_summary_f.R` (CEAC, EVPI, summaries)
- No tests for `run_sim_parallel()` PSA edge cases, `adj_val(vectorized_f = TRUE)`, or `qtimecov()`/`luck_adj()` alone
- PEx Easy server: `shiny::testServer()` covers grid edits, guards, replacing and sharing models, most analyses and the report and methods downloads; DSA/PSA buttons and plots only by manual Playwright walkthroughs (scripts not in the repo)
- No automated check of the JavaScript files; the web build is checked by hand with Playwright on a local `python3 -m http.server`