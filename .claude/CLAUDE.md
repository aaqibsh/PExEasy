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

**PExEasy** v0.0.0.9000: standalone package for PEx Easy (D81). It includes WARDEN 2.0.6 (DES for HTA; Javier Sanchez Alvarez, aut/cph) unchanged, except that its compiled code registers as PExEasy (`Rcpp::compileAttributes()` after C++ edits); credits in `inst/COPYRIGHTS`, `inst/CITATION`, `?PExEasy`, README; `inst/NEWS-WARDEN.md`; reuse audit D82; placeholder maintainer (no personal details in the repo).

**PEx Easy** (`R/pex_*.R`, `inst/pexeasy/`): point-and-click browser app plus R API for Markov cohort models, partitioned survival models (`type = "psm"`, D62), decision trees (`type = "decision_tree"`, D119: `nodes`, `node_values` per strategy; `R/pex_tree_f.R`; app steps 3. Tree, 6. Probabilities, 7. Costs and effects, card Paths; grids `.pex_tree_grids`) and patient-level simulations (`type = "des"`, D86: translated for WARDEN's `run_sim()` in `R/pex_des_f.R`; `warden_*` examples from WARDEN's articles; desktop only, run on demand; `cores` via `run_sim_parallel()`, needs `library(PExEasy)`; values that reach WARDEN's compiled code (event times, `luck_adj()`/`qcond_*()` arguments, outcomes) are refused before the run where written, else checked as it runs, values of formulas bound by `evalq(check, list(.value = ...))`; `time` plus a number and events that set no outcome skip checks, D125; likewise `set_random_n`'s number, `random_n()` before a draw, `shared_add()`'s amount and `adj_val()`'s `from`/`to`/`by`/`discount`, rules in `.pex_des_value_rules`, D126). Users: HEOR experts, later non-experts. Decisions: `DECISIONS.md` (`[discuss]` = user's input); plan and status: `progress.md`; article `vignettes/articles/pexeasy.Rmd`. Web version: `tools/build_pexeasy_web.R` builds a Shinylive/webR app from `R/pex_*.R` + `qbeta_mse`/`qgamma_mse`, never the package; the sources name only shiny, bslib, jsonlite and base R (desktop-only future/MASS by name; a test scans; D113); options `pexeasy.web`, `pexeasy.version`; the pkgdown workflow puts it in `docs/app` (D43, D44); `Rscript tools/check_pexeasy_web.R [appdir]` checks it in headless Chromium against R (D117; Node + Playwright).
- Model: states, strategies, cost categories, parameters (distribution, SE, DSA range; `pex_se_from_ci()`), correlations (D65), calculations, lookup tables, formulas per strategy (complement `C`/`#`); time in state (`cycle_in_state`, D54); PSM `curves` (D62); `initial_shares` (D97); `start_values` (D98); `observed` (D68); `pex_validate()` warnings (D67); `pex_checklist()` (D79)
- App: undo/redo (`set_model()`; `results_version`/`.pex_same_results()` keep analyses when only results-neutral sections change); the browser's late reports of values the app put in inputs are not edits (`expect_echo()`/`is_echo()`, `pex-sync`, D118); grid edits carry the `version` of the rows pushed, and the server refuses edits of replaced rows; a renamed node is followed in the browser and answered with columns only (`echo`, D119); renames rewrite formulas (`.pex_rename_symbols`, D27); copy a strategy (D61); new-model outline (D64); *Build a model step by step* for tier 2 (`R/pex_app_wizard_f.R`, D124): eight steps of plain questions, Next checks each, step 8 runs the model and says what it implies, Create opens a Markov model whose parameters hold the answers (number boxes read by `pex-app.js`'s binding, which reports text that is not a number); *6a. Fit survival curves* (`R/pex_app_fit_f.R`, D77; card *A curve from its parameters* makes `pex_survival_curve()`'s curve, D121; a published curve read off its figure, `R/pex_app_digitize_f.R` + `pex-digitize.js`: the image stays in the browser, R keeps axes and points, D128; *Trace a curve*: the browser sends each column's runs of the clicked color, R follows them, `.pex_dg_trace()`); web-only *Guide* (D46); two views (D85, `R/pex_app_guided_f.R`): expert = master, guided notes `.pex_guided()`, options hidden by `.pex_expert()`; the view is a cookie class set by `pex-app.js`, never an input
- Engine: m_t = m_{t-1} P_t vectorized over runs; trapezoid/start/end correction; utilities annual x cycle length, costs per cycle; invalid probabilities are errors; tunnels for time in state; a tree sums each node's reach probability x values over runs, no time or discounting, and refuses analyses over time (`.pex_assert_not_tree()`)
- Formulas: sandboxed (AST whitelist, `emptyenv()`, no `$`/`[[`); `tp_*()` = 1 - S(t + h)/S(t), `surv_*()` = S(t) in flexsurv's parametrizations (`?pex_survival`, D55); splines take `gamma`/`knots` as `c()` (D70); `pex_survival_fit()` reads flexsurv/flexsurvcure fits (D74, D110; identity-link cure fractions outside 0 to 1 warn, D122); `pex_survival_curve()` makes the same curve from published parameters and an optional covariance (D121); `pex_fit_survival()` fits in base R: 7 distributions, cure, splines (D75, D78, D111, D112); `pex_reconstruct_ipd()` (D76)
- Analyses: frontier (D51), INMB, horizon (D58), by state (D59), survival (D63), observed (D68), DSA, threshold (D49), two-way (D52), scenarios (D47; PSA of one, D92), PSA (Gaussian copula, D53; sets of samples drawn by rows, `pex_set_samples()`, D127; added from files on 5. Parameters, expert view, `R/pex_app_samples_f.R`), CEAC, expected loss (D66), EVPI, EVPPI (D50; groups D69; GP D93), EVSI (D106), ENBS (D107, D109), SEs (D108), population (D56), convergence (D57), budget impact (D72, D94, D95), subgroups (D87), calibration (D101)
- Plots: every app plot but the CE plane (5.1 item 53) has a line under it that reads it at the pointer (Shiny's hover, D123): `.pex_readout_plot()` records the panels the plot functions draw (`.pex_readout_panel()` for curves, `.pex_readout_items()` for points and bars; no-ops outside the recorder) and `.pex_readout_text()` reads the nearest computed point, or the item nearest the pointer
- Numbers: QALYs and life years too small for 3 decimals get the decimals that give a column's smallest value two significant digits (`.pex_fmt_small()`, `.pex_fmt_rows()`, D120)
- Save/share: JSON (`jsonlite::parse_json` only; D83), links (D73), R script, CSV, HTML report (no scripts, CSP; D48), methods (D84), changes (D80)
- Validated: `pexeasy_validation.Rmd` reads `tools/pex_crossvalidate.R`'s CSV (6,365 numbers agree) against WARDEN, heemod, hesim, flexsurv, flexsurvcure, survHE, dampack, BCEA, mgcv, voi and rdecision (trees; scratch library); HIV ICER 6,276, THR 2,199

WARDEN (included): DES engine, constrained engine (`resource_discrete()`), PSA/DSA/scenarios, `run_sim_parallel()`, `random_stream()`.

### Tech stack

- **Language**: R (>= 4.1.0) with Rcpp (WARDEN's C++ in `src/`)
- **Imports/Suggests**: see DESCRIPTION; PEx Easy needs only Suggests `shiny (>= 1.11.0)`, `bslib (>= 0.6.0)`, `jsonlite`
- **Front end**: bslib `page_navbar(fillable = FALSE)`, JS grid binding `inst/pexeasy/www/pex-grid.js`, `pex-web.js` (web only), base graphics, palette `.pex_pal`
- **Docs**: roxygen2 7.3.2 (matches `RoxygenNote`; newer roxygen rewrites every Rd)
- **Cloud container**: `Rscript` (R 4.3.3) with scratchpad scripts instead of the Windows paths above; cross-check packages in scratch libraries; the locale is C, so also run tests with `LANG=C.UTF-8`; several cores need a scratch install (`R_LIBS`), `test_file(load_package = "installed")`
- **Tests**: testthat (edition 3)

### Function Index

The function index is stored in `.claude/function_index.md`. Make sure to update that file whenever you make changes to the code so the lines are always up to date.

### Test files

- WARDEN: `test-input_f.R`, `test-resource_discrete.R`, `test-resource_helpers.R`, `test-queues.R`, `test-utilities.R`, `test-validate.R`, `test-model_runs.R`, `test-regression_{ssd,ssd_constrained,eBC,inputs_selector}.R` (vignettes; `skip_on_cran()`); PEx Easy's tests of WARDEN's code: `test-calculator_f.R` (helpers, and the compiled `qcond_gompertz()`; D114's problems as skipped tests), `test-RcppExports.R` (compiled conditional quantiles, `luck_adj()`, `qtimecov()`; D115's as skipped tests), `test-results_summary_f.R` (summaries, CEAC, EVPI; D116's as skipped tests)
- PEx Easy: `test-pex_{name}.R` per `R/pex_{name}.R` (expr, model, engine, analysis, io, survival_fit, fit_survival, reconstruct_ipd, plot, report, methods, app_grid, app, app_guided, app_fit, app_wizard, app_samples, app_digitize, des, subgroups, calibrate, tree), `test-PExEasy-package.R`; helpers in `helper-pex.R`, `helper-pex-calibration.R`

**Key constraint for regression test deferred expressions**: `add_item()`/`add_tte()`/`add_reactevt()` capture expressions unevaluated via `substitute()`. When `run_sim()` evaluates them, it looks up names in sim_env → `.GlobalEnv` only. Test-level variables are NOT visible. All data values must be inlined in the deferred expressions; use `list(base=..., DSA_min=..., DSA_max=...)[[sens_name_used]]` for sensitivity dispatch.

### Code style & naming conventions

- Use base pipe `|>` not `%>%`; `\() ...` for single-line anonymous functions, `function() {...}` otherwise
- `*_f.R` function files; `test-{name}.R` mirrors `R/{name}.R`
- Rcpp wrappers end with `_cpp`; vectorised discounting with `_v`; `_old` = legacy R superseded by Rcpp
- PEx Easy: exported functions start with `pex_` (plus `run_pexeasy()`, `pexeasy_app()`, conversion helpers such as `rescale_prob()`); internal helpers `.pex_`; error messages name the section and row in plain language; an exported function taking a model starts with `model <- .pex_read_model(model, "fn")` (D71)
- Sensitivity/PSA iterations use `sens` (integer index)

### Known bugs & next TODOs

- Update parallel engine with **Mori** package
- Update `"i"` iterator with `pat_i` (clearer)
- PEx Easy: test fixes 1-61 await permission (`progress.md` 5.1; 42 and 43 index the tree tests wrongly; 45 adds guided notes for a tree's steps; 47 gives the paths table D120's rule; 48 quiets D122's warnings in a frozen block; 49 tests their other wordings; 50 tests the curve card's added refusals; 51 and 52 what the reviews of 10.32b and 10.34a changed; 53 lets the CE plane have the line; 54 tests shares below 1% read off plots; 55: three wizard blocks expect transition rows without a strategy, which `pex_model()` stores per strategy; 56 drops the wizard's unused `age_start` without death from other causes; 57 and 58: `deparse()` breaks the script lines that the 10.38 block and the constrained-engine block look for; 59: at a patient's last event `next_event_time()` gives `numeric(0)`, not NULL as the 10.39 block expects; 60: a lower `hr_new` changes the horizon warning that the 10.41a validate block compares; 61: the 10.41b UI block calls helpers only `test-pex_app_guided_f.R` defines)
- WARDEN article `example_markov.Rmd` counts the start twice, drops cycle 30 (D45 [discuss])
- WARDEN's per-patient seeds give dependent, biased draws (D103 [discuss]); 10.12 held for it
- WARDEN's distribution helpers (D114 [discuss]): `draw_tte()` normal draws 1 lower by default (`pex_validate()` warns), `beta_tx` directions, Gompertz shape <= 0, SE 0, `rpoisgamma()` seeds
- WARDEN's changing curves (D115 [discuss]): `qtimecov()` takes the time left from the previous step (only "exp" exact; `pex_validate()` warns for dt > 0.1), loops for ever with dt <= 0 (checks refuse it, a `max_time` of Inf, a `start_time` not before it and over a million steps: numbers before the run, other formulas as they run, `.pex_qtimecov_checks`), takes any luck, `a` and `b` (checked since 10.36 by `.pex_qtimecov_pars` rules: about 1 us a step), steps that drift off whole years with dt = 0.1, `max_time` chaining off the grid, `luck_adj()` lengths (checked since 10.38)
- WARDEN's results summaries (D116 [discuss]): `ceac_des()` gives 0 where a sample's net benefits are all <= 0, PSA ICERs are means of ratios, unclear errors for an unknown arm, failed (NULL) simulations and one threshold, `summary_results_sens()` uses the first analysis's number of simulations, `evpi_des()` repeats rows; PEx Easy does not call them
- Post-v1: referenced definitions behind the "i" buttons
- After 10.39 (D126): `rpoisgamma()` and `draw_tte()` still give R's own messages for text; R's draws use the first of several parameter values (D126 [discuss]); WARDEN's `extract_from_reactions()` fails on `qtimecov()`'s `function(.time)`
- Deferred or awaiting the user: web simulation engine, 9.12b, Sobol, two-way PSA; `[discuss]` items in `DECISIONS.md`

### Test scenarios not yet completed

- No tests for `run_sim_parallel()` PSA edge cases
- PEx Easy server: `shiny::testServer()` covers most flows; DSA/PSA buttons and plots only by Playwright walkthroughs
- The web version: `tools/check_pexeasy_web.R` (D117) covers the start, three examples (one a tree, with its paths), two DSAs (the HIV tornado read at the pointer, D123), PSA (its CEAC read at the pointer), report, methods, files, a link, a curve made from its parameters (added, then undone), a Kaplan-Meier figure read with the digitizer, a curve of a BMP figure traced (runs, note and box as R's), a set of samples with its PSA and the refusal of a simulation, with nothing to undo or save after each model opened (D118); not in CI (D117 [discuss]); no unit tests of the JS files
