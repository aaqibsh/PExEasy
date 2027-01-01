# Progress

The current plan, round by round, and the tests changed for the owner's
review. The log up to 28 December 2026 is in
[archive/progress-2026.md](archive/progress-2026.md).

## Repository structure and minimal checks: plan (28 December 2026, D379)

Specification: D379 (the user's answers 3A, 4A, 5A, 6B, 7A, 8A, 9C and a minimal test framework).

Phase 1, structure with no code changes (one round, the first pull request; merged on 28 December 2026 as pull request 3, merge commit 1861e7e, with the changes of D380; step 7, main's protection, is the owner's to set in GitHub's settings, T29):
1. AGENTS.md at the root: what PExEasy is; the folder map; the commands; the user's rules from CLAUDE.md, kept word for word (style, tests, documentation, NEWS, writing, workflow, no new dependencies, no transmission models, privacy); the definition of done of a round; the test framework; the branch and pull request flow. Under about 3,000 tokens.
2. CLAUDE.md moves to the root and only imports AGENTS.md, with what is Claude's own (the cloud container, the private pages and their artifacts); .claude/CLAUDE.md goes.
3. dev/: decisions split one file per decision (dev/decisions/D001.md to D379.md, an index README generated); dev/archive/progress-2026.md archived whole as dev/archive/progress-2026.md, and a new short dev/progress.md for the current plan and the "Changed tests" list; dev/STATUS.md, one page; dev/MASTER.md, dev/master/, calls.md, PLAN.md and the surveys moved under dev/; DECISIONS.md and notes/ removed.
4. tools/dev/ in R, no Python: function_index.R (writes dev/function-index.md from the sources; --check fails when it is stale), new_decision.R, news.R (a bullet in its place) and checks.R (line lengths, duplicate names, no personal email, the index fresh, check_pkgdown()).
5. CONTRIBUTING.md, CODE_OF_CONDUCT.md (Contributor Covenant 2.1, contact support@ipen.page), .github/pull_request_template.md, dev/testing.md (the test framework); the README's contributing section.
6. Workflows: pkgdown.yaml also runs on pull requests into main (its publishing step already runs only on main); preview.yaml by hand only; R-CMD-check.yaml adds Windows (by hand, for releases).
7. main protected: pull requests only, the pkgdown check must pass, no reviews required (Claude merges), admins may override; through the API if the token may, otherwise the user sets it in Settings.
8. References updated: README, about.Rmd, developers.Rmd, two R comments, .Rbuildignore (dev/, AGENTS.md, CLAUDE.md, CONTRIBUTING.md, CODE_OF_CONDUCT.md), the master page's build path; labels for issues (bug, idea, help wanted, good first issue).
Checks: check_pkgdown(); the package tarball holds no dev files; the pull request's own check; then the merge.

Phase 3, done before phase 2 on the owner's word of 28 December 2026 (D381): the five largest files split by moving whole top-level definitions into 23 files (plan: the definitions grouped by topic by their first line, the order kept; checked by the lines moved once each, the namespace's fingerprints before and after, the help pages' source lines, an install from scratch and the HIV example; the pull request's site check). The app's server and page functions stay whole until the testing pass.

Phase 2, the v1.0.0 checks (the "before a new version" level): T1 to T7, fixes in the code, changed tests listed; then the user's items (T11 to T14, T18) and the pilot (T16).
Phase 3, the five largest files split by topic (pure moves, at most about 2,000 lines each), on the passing baseline; the tests and R CMD check run again.
Phase 4, release v1.0.0 (T20 to T23), then the development version 1.0.0.9000.

Risks: moved files break references (found by searching for old paths); a renamed check would block merges (the job name stays pkgdown); the split of DECISIONS.md keeps every D number as a file name, so references in the code and notes stay valid.
Plan review against D379: every answer has its step (3A: 5, 7; 4A: 1, 2, 4; 5A: 3; 6B and 7A: 6, 7; 8A: phase 3; 9C: 8; the test framework: 5, 6 and phase 2).

## UK spelling and the credit note (29 December 2026, D382, D383)

The owner's answers of 29 December: UK spelling with -ise for everything people read, code comments and the records; the credit note as on IPEN.Page.
1. Credit: the About card, the About article, the README, the NEWS bullet of the About article and AGENTS.md's privacy rule say "PExEasy was made by Claude, under the ideas of the Lab of Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology, All India Institute of Medical Sciences, Jodhpur." The About card's test follows (below).
2. tools/dev/uk_spelling.R: a list of US words and their UK forms (with every -ize and -yze word but size, seize, prize and the like), applied only to prose: Markdown outside code, comments, roxygen text (not the names tags take, not examples or references) and strings that read as prose (not identifiers, CSS, HTML, selectors, patterns or the values of arguments such as class and style); proper names and titles kept; lines marked `uk-spelling: skip` or between `uk-spelling: off` and `on` kept. Each kind of change reviewed by eye before `fix`; "license" (the noun) and "program" (health programmes) by hand.
3. Kept: code names, WARDEN's status strings, the licence texts, the Contributor Covenant, WARDEN's NEWS, the survey's quoted evidence, and the cross-check's labels (they change with its table at the testing pass, with the validation article's code).
4. tools/dev/checks.R checks the lines a branch adds (check 7); an e-mail address already in a rewritten line is not new (check 3).
5. Paperwork: AGENTS.md (the rule, the command), CONTRIBUTING.md, inst/COPYRIGHTS (WARDEN's files), D382, D383, NEWS, MASTER items 264 and 265, STATUS; the help pages made again; the function and decisions indexes.
Checks: every changed R and JavaScript file parses; the app's page builds; the HIV example gives 44,663 and 50,602 as before; the decision tree tests as on main (318 pass; the same 4 errors, which predate this round: "a decision tree has its sections", "a decision inside a tree", "a linked node takes the branches of its template", "pex_risk_profile()"; for the testing pass); `Rscript tools/dev/checks.R`.

## The live Excel model (29 December 2026, D384, MASTER item 72)

Design and the owner's answers: D384. Stages, a pull request each.

Stage 1: the machinery, the translator, and the base case of Markov, partitioned survival and decision trees.
- Specification. `pex_write_xlsx(model, file, live = TRUE)` adds to the workbook of values: *Live parameters* (each parameter's input, linked to the *parameters* sheet, and the value used, which `psa_run`, `dsa_parameter` and `dsa_side` pick; days, weeks and months made years; one Excel name each), *Calculations* (each formula as PExEasy writes it and as an Excel formula), *Tables* (each table's keys and values, named), a sheet per strategy (a row per cycle: cycle and time, the formulas that depend on the time, each row of transitions with its complement and its clamps, the trace, the occupancy of the within-cycle correction, the values, the discount factors) or per tree, and *Live results* (each strategy's totals discounted and not, the comparison with the comparator, the net benefit at the threshold). The input sheets stay as `pex_read_xlsx()` reads them. Formulas use only functions of Excel 2010 and LibreOffice; a formula the translator cannot write is refused with a message naming it (stage 5 gives those macro functions). The workbook recalculates automatically except data tables. Cached values are PExEasy's, so the file shows the numbers before Excel recalculates.
- The translator turns a formula's tree into Excel: arguments matched by name as R matches them; every operation bracketed (Excel puts unary minus before ^ and reads ^ left to right); numbers with 17 significant digits; R's round() (halves to even), floor, ceiling, %% and %/%; the distributions' d, p and q with their tails and logs; the conversions (rate_to_prob and the rest), lookup() (INDEX and MATCH, the largest key not above) and lookup_linear(); the survival curves and their transition probabilities; ifelse() as IF().
- Plan. (1) R/pex_xlsx_live_f.R: cells with formulas and cached values, Excel names (a name Excel reads as a cell gets "_"), styles (inputs on yellow), the calculation mode. (2) The translator and its context (each name to an Excel name or to a column of the cycle's row). (3) The Markov sheet, following `.pex_engine()` for one run; then partitioned survival; then trees. (4) tools/check_xlsx_live.R: every example of these types written live, recalculated by LibreOffice (recalculation on load forced, no cached values), read back and compared with `pex_run(keep_cycles = TRUE)`: totals to 1e-9 relative, traces to 1e-12. (5) The app's download, docs, NEWS.
- Plan review against D384: inputs round-trip (input sheets unchanged); Excel 2010 functions only; no macros at this stage; the examples are the check.
- What stage 1 refuses (each named, for later stages): tunnels, rates, the general population's floor, utility norms, cycles of several lengths, values on entry and at the start, Simpson's rule and the exact correction, subgroups and scenarios.
- Result (29 December 2026). Built as planned in R/pex_xlsx_live_f.R and R/pex_xlsx_live_sheets_f.R, with the app's button "Download live workbook (.xlsx)". Values on entry and at the start, strategies' own starting shares and Simpson's rule came in stage 1 too; the refusals are now tunnels, rates, the floor, utility norms, cycles of several lengths, the exact correction, curves built with surv_from_tp() and confidential values; a model's subgroups are left out with a note, as pex_run() leaves them out of the base case. tools/check_xlsx_live.R: 13 examples passed (every formula cell matches LibreOffice's recalculation, worst relative difference 6e-14; totals match pex_run(), worst 4e-15), sick_sicker_time refused. Tests written and run once: test-pex_xlsx_live_f.R (20 passed) and test-pex_xlsx_live_sheets_f.R (13 passed); test-pex_xlsx_f.R still passes (33).
- Stage 2 next: tunnels, rates (matrix exponential in blocks), the floor, utility norms, cycles of several lengths, the exact correction, surv_from_tp().

Stage 2: the rest of the cohort engine.
- Specification and plan. Rates: a sheet of matrices per strategy computing exp(A) as `.pex_rates_expm()` does (scaling by 2^s with s computed in the workbook, Taylor polynomial of degree 14 by Horner's rule, s squarings, 3 spare squarings and a check), with J = phi1(A) for the exact correction; a block per cycle when anything changes between cycles. The general population's risk of death: rates and cumulative hazards on Live tables, the age, cumulative hazard and probability of death per cycle on Live cycles, the transitions raised to it on each strategy's sheet (rates: on the matrices; partitioned survival: curves kept at most 1 - g of their last value). Utility norms: the factor per cycle on Live cycles. Cycles of several lengths: times and lengths fixed, cycle_length per cycle. Tunnels: people by cycle in the state, transitions and values by cycle in the state (a row, or a column per cycle in the state when they change with the cycle too), Live time in state. surv_from_tp(): probabilities and running products on Live boundaries. The strategy sheet moves to R/pex_xlsx_live_cohort_f.R.
- Plan review against D384: the engine's arithmetic, step for step; Excel 2010 functions; no array formulas; the check covers each feature with models made from the examples, as no example uses rates, the floor, norms, cycles of several lengths or surv_from_tp().
- Result (29 December 2026). Built as planned. The check found two things, both fixed: values on entry computed as a state's share less those who stayed subtract numbers close to 1 in long models, where LibreOffice (as Excel) gives 0 for numbers agreeing to 15 digits; arrivals now count the moves in (in a partitioned survival model, the fall of the last curve). And stage 1's table of cycles had two empty header labels for models without values on entry or rows of complements that change, which put the later headers out of place; fixed. tools/check_xlsx_live.R: 14 examples (sick_sicker_time now written) and 14 models made from them passed, every formula cell (up to 43,729 a workbook, worst relative difference 1.3e-13) and every total (worst 4e-15). test-pex_xlsx_live_sheets_f.R run once: passed (the tunnel example and a rates model with the exact correction and the floor added to the totals' test; the refusal test now uses a simulation).
- Stage 3 next: the DSA and PSA by Excel's data tables, the CEAC and EVPI.

Stage 3: the DSA and PSA by data tables, the CEAC and EVPI.
- Specification and plan. With `dsa` or `psa` given to `pex_write_xlsx(live = TRUE)` (and the app's DSA and PSA in its live download): Live DSA (each run of the one-way analysis, its value an input; the cell dsa_run), Live PSA samples and Live PSA (the cell psa_run; the means, the probability of being the most cost-effective, the acceptability curve and the EVPI over thresholds); Live parameters' new column "Value in the run" picks the sample, the DSA value (Dirichlet groups rescaled as the engine does) or the input; a data table per strategy; the workbook calculates automatically except tables (F9). R/pex_xlsx_live_runs_f.R.
- Plan review against D384: data tables, no macros; PExEasy's own samples; the run cells on the tables' sheets (Excel needs them there).
- Found while building, in LibreOffice: a plain recalculation does not compute a data table through a chain of cells, a hard one does (tools/xlsx_recalc.py); it converts two columns of a table only; it leaves cells outside a table's chain at its last run. Hence a table per strategy and no cells for the run's parameter or value. D384's plan to leave the tables to Excel is superseded: the check computes them.
- Also found: when a table's first run changes the run's cell, LibreOffice keeps some of the model's cells from before (the tunnel example's first sample was wrong for three strategies; right with the run's cell set to it), so each table starts with run 0, the base case.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for the 14 examples, the 14 stage 2 models and six models written with their DSA and a PSA (hiv, tkr with its Dirichlet group, cancer_psm, migraine_tree, hiv_rates_floor, sick_sicker_time; up to 30,861 cells; the largest relative difference, about 1e-11, in the EVPI's terms, differences of net benefits a million times larger). The app's live download with a DSA and a PSA run once through `shiny::testServer()`. Tests run once: test-pex_xlsx_live_runs_f.R (new) 5 passed, test-pex_xlsx_live_f.R 20, test-pex_xlsx_live_sheets_f.R 21, test-pex_xlsx_f.R 33.
- Stage 4 next: the other model types formulas can express (system dynamics, small networks and influence diagrams, Markov decision processes).

Stage 4a: the budget impact live; a tree in front of a Markov model and treatment sequences checked.
- Specification and plan. Live budget (R/pex_xlsx_live_budget_f.R) for a model with a budget table pex_budget_impact() can use: people from the budget sheet (SUMPRODUCT, rows added in Excel count), price multipliers (a chain of IFs over the price changes in order of year), each cycle's share of each year (constants), per person in each year after starting (SUMPRODUCT of the shares and the strategy sheet's columns, the values at the start in year 1; a tree's totals in year 1), costs by year, mix, strategy and category, the budget impact and its cumulative sum, by strategy and by category, life years and QALYs, people in each state, the scenarios of the budget table; people already in a state as PExEasy's numbers. The strategy sheets return their cycle rows and columns; Live results keeps every strategy's details.
- Plan review against D384: everything formulas can express, linked to the input sheets; what needs a run that starts in a state stays numbers, said so.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for all 43 (the 14 examples; the 14 stage 2 models; a tree in front of a Markov model and treatment sequences; seven models with budgets, whose Live budget totals also match `pex_budget_impact()`; the six with a DSA and a PSA). A budget scenario's numbers match `pex_budget_impact()$scenarios` (4.9e-15). Tests run once: test-pex_xlsx_live_budget_f.R (new) 6 passed; test-pex_xlsx_live_runs_f.R 5, test-pex_xlsx_live_f.R 20, test-pex_xlsx_live_sheets_f.R 21, test-pex_xlsx_f.R 33.
- Stage 4b next: severity weights and the distributional analysis.

Stage 4b: severity weights and the distributional analysis live.
- Specification and plan. Live severity (R/pex_xlsx_live_equity_f.R) for a model with general_qalys: shortfalls, the weight (NICE's, inputs), weighted incremental QALYs, ICERs and net benefits, as pex_severity() with its defaults. Live DCEA for pex_write_xlsx(dcea =) and the app's live download: inputs (patients, threshold, aversions, groups), each strategy's gains, losses and net health benefit by group, health after, the inequality measures before and after (mean, gap, slope index, Atkinson and Kolm indices and their equally distributed health), the welfare changes and the quadrant; the aversion at which the welfare change turns sign as PExEasy's number. The check writes four models with a DCEA (name_dcea).
- Plan review against D384: formulas where they can express it; a search stays a number, said so.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for cancer_severity (Live severity) and four models with a DCEA (hiv, cancer_severity, migraine_tree, tkr; the largest relative difference, 5e-9, in the change of the slope index of inequality, a difference of numbers near 10, absolute 2e-15). Tests run once: test-pex_xlsx_live_equity_f.R (new) 4 passed.
- Stage 4c next: system dynamics.

Stage 4c: system dynamics live.
- Specification and plan. `pex_write_xlsx()` takes a system dynamics model (R/pex_xlsx_live_sd_f.R): a workbook of its own (settings, tables, Results, Trajectory) and with `live = TRUE` Live SD parameters (each parameter by level and strategy), Live SD tables, a sheet per strategy that solves the model as `.pex_sd_solve()` does (a row per time of the solver's grid, each stage of Runge-Kutta's or Euler's method, a column per level, the delays and smooths as hidden stocks, the outcomes discounted continuously), Live SD results; the solver records its stages for them (`stages = TRUE`). The app's system dynamics page gets a "Live workbook (.xlsx)" button. The check writes the two examples and two models made from them (sd_variant: Euler's method, a lookup table, ramp, pulse, third-order delay and smooth; sd_levels: min() and max() of values with levels).
- Plan review against D384: every formula linked to the input sheets; what is fixed when written (the grid, the method, the structure) said so on the sheets and in the help.
- Found while building: a stock with no flow out got a formula ending in "-" (`paste0("-", character(0))` is "-"); fixed. PExEasy's min() and max() are pmin() and pmax(), so formulas are translated level by level as they stand.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for the four (up to 41,430 cells; 0 differ; worst relative difference 1.3e-14; each outcome against the solver, worst 2.6e-15). The app's button run once through `shiny::testServer()`. Tests run once: test-pex_xlsx_live_sd_f.R (new) 5 passed; test-pex_xlsx_f.R 33, test-pex_xlsx_live_f.R 20, test-pex_xlsx_live_budget_f.R 6, test-pex_xlsx_live_equity_f.R 4; test-pex_sd_f.R 24 passed and 1 failed, the failure older than this round (below).
- For the testing pass: (1) test-pex_sd_f.R, "a stock that empties at a constant rate matches its closed form", fails with the committed solver too: its tolerance 1e-8 is below Runge-Kutta's error at a step of 0.125 (5e-8), a test written but not run (D157). (2) `pex_sd_run()`'s summary writes the total of the cost outcomes over the column of an outcome named cost (and likewise effect), while cost_undisc stays that outcome's own (fixed on 29 December 2026: below, "Outcomes that take a column of the summary"). (3) Seen by the side chat in the live app: a Markov model from *Build a model step by step*, Sensitivity > PSA, the table psa_summary showed "Error: figure margins too large" right after Run PSA (fixed on 29 December 2026: below, "The app's ids").
- Stage 4d next: networks and influence diagrams.

Stage 4d: networks and influence diagrams live.
- Specification and plan. `pex_write_xlsx()` takes a network from `pex_network()` (R/pex_xlsx_live_net_f.R): a workbook of its own (tables, the query or the solution) and with `live = TRUE` Live probabilities (table, noisy-OR and noisy-MAX nodes, as PExEasy makes them), Live values, Live joint (every combination of states and options, refused above 4,096), Live query (evidence as likelihoods) for a network, and for an influence diagram Live tree (the equivalent decision tree rolled back as `.pex_net_solve_order()` does, every branch written) and Live results. The app's network page gets a "Live workbook (.xlsx)" button (its evidence and willingness to pay). The check writes the two examples, the diagnosis network with evidence (a state seen and soft evidence) and an influence diagram with noisy-MAX, a first decision that observes a node, a revealed node, three options and a restriction.
- Plan review against D384: inference by sums over the joint table, equal to variable elimination to rounding; the structure (nodes, links, restrictions, the order of the decisions) fixed when written, said so.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for the four on the first run (up to 638 cells; 0 differ; worst relative difference 3.2e-15; the strategies and the policy's value against `pex_network_solve()`, worst 2.1e-16). The app's button run once through `shiny::testServer()`. Tests run once: test-pex_xlsx_live_net_f.R (new) 5 passed; test-pex_network_f.R 18 passed.
- Stage 4e next: Markov decision processes.

Stage 4e: Markov decision processes live.
- Specification and plan. `pex_write_xlsx(mdp = pex_mdp(model))` (and the app's downloads with the best policy found): MDP policy and MDP values sheets, and Live MDP (R/pex_xlsx_live_mdp_f.R): each strategy's cost and QALYs per cycle and state from the strategy sheets' parts (returned now by `.pex_xl_markov_strategy()`), the backward induction with `pex_mdp()`'s tie rule, the policy and each strategy run forward. The check writes ten models (name_mdp).
- Plan review against D384: the engine's rewards term for term; every input linked; the strategies, states, default and start fixed when written.
- Result (29 December 2026): `tools/check_xlsx_live.R` passes for the ten on the first run (up to 28,822 cells; 0 differ; worst relative difference 1.2e-12, in a margin; values against `pex_mdp()`, worst 4.5e-15). The app's two downloads run once through `shiny::testServer()`. Tests run once: test-pex_xlsx_live_mdp_f.R (new) 4 passed; test-pex_xlsx_live_sheets_f.R 21, test-pex_xlsx_f.R 33, test-pex_mdp_f.R 13.
- Stage 4f next: POMDPs, reinforcement learning and access to care as numbers.

Stage 4f: POMDPs, reinforcement learning and access to care as numbers.
- Specification and plan. `pex_write_xlsx(mdp =)` takes `pex_pomdp()` and `pex_rl()` results too (value sheets); `pex_write_xlsx(pex_access(...), file)` writes an access workbook (refusing `live = TRUE`); the app passes its policy card's last result and gets a "Results (.xlsx)" button on the access page.
- Result (29 December 2026): the POMDP, learned policy and access workbooks written; test-pex_xlsx_f.R 37 passed (4 new expectations in one new test).
- Stage 5 next: small macro functions where formulas cannot (the macro file, its code also as text).

Stage 5a: the curves and functions without an Excel formula, as formulas.
- Specification and plan. The translator writes spline curves (s(LN(t)) as .pex_spline()), the generalised F (BETA.DIST(), as .pex_genf_logS() chooses its tail), fractional polynomials (SUMPRODUCT() over ROW(INDIRECT()) steps, the cycle's own sum for tp_fp()), digamma() (asymptotic series after a shift of 10, reflection at or below 0) and qpois() (a count with R's fuzz). Only the non-central distributions stay refused, for stage 5b. Two check models made from the examples, one per model type; a translator test.
- Result (29 December 2026): both check models match LibreOffice cell by cell (1,792 and 4,382 formula cells); test-pex_xlsx_live_f.R 26 passed (one new test; one changed test, below).
- Stage 5b next: macro functions for the non-central distributions, with the macro file's writer (its code also as text), the base for stage 6.

Stage 5b: macro functions where formulas cannot.
- Specification and plan. Only the non-central beta is left (the one formula distribution with `ncp`). A VBA module (ports of R's dnbeta(), pnbeta() and qnbeta(); a Lanczos log-gamma; the incomplete beta's continued fraction) in a VBA project written in base R (R/pex_xlsx_vba_f.R: compound file, MS-OVBA streams); the translator calls PEX_DNBETA/PNBETA/QNBETA; a workbook that calls them is an .xlsm with the sheet Macro code; `pex_write_xlsx()` renames .xlsx to .xlsm with a message; the app's live download names the file by its content. tools/xlsx_recalc.py loads the workbook's macros; the check's profile allows them.
- Result (29 December 2026): a spike first (LibreOffice ran a macro function from a project written in R; olevba decoded it); the module matches R in 25 cases (worst relative difference 3.4e-13); the check model hiv_nbeta matches LibreOffice cell by cell (1,623 cells); test-pex_xlsx_vba_f.R 10 passed; the app's download is .xlsm for that model and .xlsx otherwise (shiny::testServer()).
- For the testing pass: open an .xlsm in Excel (Windows and Mac) to confirm the project loads and the functions run (only LibreOffice and olevba could be used here).
- Stage 6 next: simulations by a macro that replays PExEasy's random numbers.

Stage 6: patient-level simulations by a macro that replays PExEasy's random numbers.
- Design. The owner's choice (round 1, 29 December): exact, by replaying PExEasy's random numbers. A simulation's live workbook gets: its inputs as now; a sheet Random numbers with every number each patient drew in each strategy, in order (the uniform and the value drawn); a VBA module generated from the model (its items, start rows and reactions); a fixed VBA engine (the event queue, the reactions, the outcomes and their discounting, the results); and a sheet Simulation results that the macro PEX_RunSimulation fills (Alt+F8, or LibreOffice's macro dialog). The facts the engine must match (WARDEN's order of draws, queue and ties, reactions, accumulation and discounting) are mapped in the scratch notes of 29 December and summarised here:
  - one event queue per patient and strategy: one pending time per event (scheduling a pending event replaces its time, Inf counts as pending); the next event is the earliest, ties broken by the order of the events' definition; an end sets the time to Inf; no horizon but the model's own;
  - a reaction: the previous time kept, the time set, instant outcomes reset, then the event's rows in table order, each with its strategy and condition (set an item, schedule at an absolute time, change a pending time, remove, end last);
  - outcomes forward from each event to the next: ongoing values discounted continuously, (v / -L)(e^(-L t1) - e^(-L t0)) with L = log(1 + r); instant values v (1 + r)^(-t); life years as an ongoing 1; each patient's totals, then their means per strategy;
  - draws in the order run items, patient items, then per strategy its items, the start rows and the reactions in event order; R's if, ifelse of one value, && and || draw only on the branch taken, so the generated VBA uses If blocks, never IIf.
- Specification. Exact replay: each draw's value is recorded with its uniform (the survival function for times, the step's middle for discrete draws); the macro uses the recorded value when the draw's parameters equal the recorded ones (relative 1e-12), else the uniform through its quantile function, so that a changed input gives the draws R would give for runif, rnorm, rlnorm, rexp, rweibull, rlogis, rgompertz and rllogis, and a close value for the others (rgamma, rbeta, rbinom, rpois and sample draw by rejection or rearrangement). The first subset: models without resources, arrivals, set-time changes or groups, with forward accumulation, years as the clock, ongoing and instant outcomes, items of numbers or numeric vectors, the actions set, schedule, change time, remove and end, get_event(), has_event(), next_event_time(), the q and p functions of formulas, luck_adj() and qcond_exp/weibull/weibullPH/llogis/gompertz; the base case only. Other features are refused with a message that names them, until a later part adds them.
- Plan, in parts, a pull request each:
  - 6a: the recorder. A variant of .pex_draws_checked() wraps every draw with a logger keyed by run, patient and strategy; a replay run of WARDEN with the draws replaced by the recorded values must give PExEasy's results exactly (the proof that the log is complete and in order); uniforms from the recorded values.
  - 6b: the engine module and the code generator: R expressions to VBA statements (temporaries for conditionals, arrays for vectors), the items, start rows and reactions as Subs, the queue and outcomes in the engine, inputs read from the workbook's cells, results written to Simulation results.
  - 6c: the check: tools/check_xlsx_live.R writes the simulation examples of the subset (ranges_sim first, which draws nothing, then ssd_sim, thr_sim, cancer_sim, cycles_sim, colon_sim, chronic_sim, ckd_sim), runs PEX_RunSimulation in LibreOffice through its API and compares each patient's totals in each strategy with pex_run()'s, and the means.
  - 6d and after: random streams, patient data, cycles' outcomes, backward accumulation, matrices, sample() with probabilities, qtimecov() and adj_val(), the PSA; the constrained engine (resources) last or never, as its patients interact.
- Plan review against the specification: the replay is exact only while the draws happen in the same order, which the If blocks and the recorded order secure; VBA's Exp, Log and ^ may differ from R's in the last bit, which could flip a tie or a test such as time < 5: the check compares every patient, so any such flip shows; LibreOffice runs Basic slowly, so the check models keep their patients few; Excel itself is for the testing pass, as for stage 5b.
- Built (29 December 2026) as one pull request, 6a to 6c together, as 6a alone changes nothing users see. As built: the recorder wraps each draw in a function with the draw's own arguments (evaluated as the draw evaluates them); each value's standard value (uniform, standard normal, cumulative hazard or standard logistic, as D384 says) replaces the uniform of the specification, so that times far in a tail keep their precision; draws past a patient's recorded ones take the macro's own uniforms (Wichmann and Hill), counted on the status line; gamma and beta draws stop the macro when their parameters change (no inverse yet). Two lessons from LibreOffice's Basic: it reads -2^2 as 4, so every operation is bracketed, and a procedure that uses a reserved word (base, each) stops the whole module silently in a headless run, so the check compiles procedures one by one when a macro does nothing.
- Result: the recording run is PExEasy's run, and its replay gives it exactly; eight examples (ranges, ssd, thr, cancer, cycles, colon, chronic, ckd, with up to 1000 patients) match PExEasy patient by patient when LibreOffice runs the macro (worst relative difference 2.8e-13), and with ssd_sim's hazard ratio changed in the workbook the macro matches PExEasy's run of the changed model exactly; the other simulation examples are refused with the feature named. test-pex_xlsx_sim_f.R 20 passed; test-pex_xlsx_f.R, test-pex_xlsx_vba_f.R, test-pex_xlsx_live_sheets_f.R and test-pex_xlsx_live_f.R pass (one changed test, below).
- For the testing pass: run a simulation's .xlsm in Excel (Windows and Mac); time a large run.
- Next, 6d and after: random streams, patient data, outcomes per cycle and backward, matrices, sample() with probabilities, the gamma and beta inverses, qtimecov() and adj_val(), the PSA; resources last or never.

Stage 6d, first part: features of simulations the macro did not run.
- Plan: outcomes counted per cycle (WARDEN's disc_cycle_v(), each event row carrying the outcome's cycle length, start and most cycles, from its items or their defaults); outcomes counted backward (each reaction that sets an ongoing outcome marks it, as WARDEN's write flags do; the totals fill each unmarked value back from the next event and count each event from the one before it); random streams (the recorder wraps random_stream() so that its numbers, and those it makes again once they run out, are recorded where they are made; in the macro a stream is numbers kept by stream, which draw_n() takes in turn, random_n() reads and set_random_n sets); WARDEN's rcond_gompertz() as a Gompertz draw with the rate times exp(shape x lower bound); qpois() by R's discrete search with its fuzz; an event's name read at the start as its time so far; the draws' sheet filled in plain vectors (a data frame's columns were copied at each row: ebc_sim at 1000 patients took minutes).
- Also: rnbinom() (its standard value the middle of the value's step, as rbinom's; a mean turned into its probability); the event times of a Poisson-gamma process (draw_tte(1, "poisgamma")), replayed as recorded, with a row of no values for a patient without events, and a stop of the macro if an input changes their parameters (no standard values: the process's own rate is not recorded); sample.int() from more than 1e7 values, as R draws them by hashing (each value a uniform's place; the macro's redraw rejects a value drawn twice, as R does); unlist() of one value as the value.
- Result (29 December 2026): ssd_sim with a cost counted every half year (at most 8 cycles), thr_sim counted backward, ssd_streams_sim, ebc_sim, ebc_psa_sim and exacerbations match PExEasy patient by patient in LibreOffice (worst relative difference 5.0e-15; ebc_sim's 1000 patients replay 417,034 numbers in 58 seconds); the earlier eight examples still match. test-pex_xlsx_sim_f.R 31 passed.
- For the testing pass: a random stream made once per patient is one object for all the strategies (the engine copies each patient's values into each strategy with list2env(), which copies the stream's reference, as WARDEN's env_clone() did), so the second strategy draws on from where the first stopped and the strategies do not share the stream's numbers; check whether WARDEN meant them to (common random numbers) before changing the engine; the macro does as PExEasy does.
- Also matrices: matrix() as a two-dimensional array, x[i, j] (an index left out for all; a row or column dropped to a vector, as R drops it), %*% (a vector by a matrix as a row, a matrix by a vector as a column, two vectors one value), t(), nrow() and ncol(); arithmetic on a matrix and other functions of one are refused. sample() and sample.int() with probabilities draw by R's own algorithm (the probabilities over their sum, R's heapsort revsort() into decreasing order, one uniform a value, with or without replacement), from the very uniforms R drew, which the recording gets by drawing them again from the generator's state before the draw: so a changed probability draws as R does. Walker's method (replacement from more than 200 likely values) is refused.
- Result: sick_sicker_microsim (50,606 draws) and markov_sim match PExEasy patient by patient (4.9e-15, 2.7e-15), and with p_HS1 changed in the workbook the macro matches PExEasy's run of the changed model (4.9e-15).
- Limit, for later: a draw beyond a patient's recorded ones (a changed input that makes a patient live longer) takes the macro's own uniforms, not R's. A later stage could run R's own generator (L'Ecuyer-CMRG, exact in VBA's doubles) from each patient's recorded state with R's algorithms for each draw (inversion for most; exp_rand(), and the rejection methods of rbinom(), rpois(), rgamma() and rbeta() ported), so that every changed input gives R's draws exactly.
- Also patient data, with the patients taken in order: a sheet Patient data (a row for each patient, a column for each variable), which the macro reads at the start, so that a value changed there changes the run; patient_value() reads it; patients drawn from the data (replicate_profiles(), a draw the recording does not see yet) are refused. paste() and paste0() of single values (ipd_sim builds a draw's seed with them; the macro replays the draw and does not use seeds).
- Result: ipd_sim (500 patients from its data), colon_cycles_sim (outcomes per cycle; its covariance matrix used only in the PSA) and ebc_sim with streams of one number, made again in the reactions, match PExEasy patient by patient (4.9e-15, 5.0e-15, 4.7e-15).
- Next, the rest of 6d: patients drawn from the patient data, rbeta_mse(), qtimecov() and adj_val(), linked patients, the PSA; resources last or never.

Stage 6d, second part: formulas of time and the Scottish CVD model.
- Plan: qtimecov() and adj_val() in the macro, each formula of time (of `at`) a function of the macro that a dispatcher calls with each step's time; qtimecov() as WARDEN's stepping over the log of the survival with PExEasy's checks of its parameters, adj_val() as WARDEN's mean over steps (the last step to `to`), weighted by each step's discounted length; gamma refused. Checks: no_cycles_sim, then scotcvd_sim, which also needs WARDEN's rbeta_mse() and rgamma_mse().
- Built: rbeta_mse() and rgamma_mse() as draws of kind "g" (standard value the beta's or gamma's distribution function, shapes from the mean and standard error as WARDEN's); a matrix with one row known when written (nrow = 1, nrow = length() of one value, ncol = the count of c()'s single values, t() of a vector) as a row of covariates, one value times a vector and its values in order in arithmetic; a number or NA as an item's first value before a reaction makes it a matrix; NA on one branch of an if with a matrix on the other; distribution functions of vectors (a function of the macro per distribution, recycled as R does); findInterval(), which.min(), which.max(); x[-i]; a matrix index NA gives NA (b5 of a patient whose first event is a death).
- Found: five of scotcvd_sim's 600 rows differed by up to 2.8e-5. Not the macro's arithmetic (LibreOffice's Basic adds and subtracts as IEEE doubles; its conversion of a whole-number double to an integer on the way back through UNO had looked like rounding) nor the formulas (the workbook's adj_val() on a patient's own values gives R's value on all 210 steps): the event time from qgompertz() was 2 units of the last place off R's, through the macro's log1p() (log(u) y / (u - 1)), and a step of adj_val() that lands exactly on 14 years after the event, where the model's spline stops, fell on the other side. log1p() is now glibc's, step for step (its constants made from their bits, the double's exponent read by exact halving and doubling): it equals R's log1p() on 16,417 of 16,425 values tested (the others one unit in the last place: R's glibc uses an FMA version on this processor), and scotcvd_sim then matches patient by patient.
- Result (29 December 2026): no_cycles_sim (1000 patients) and scotcvd_sim (300 patients, 417 seconds in LibreOffice) match PExEasy patient by patient (5.1e-15, 6.9e-15). test-pex_xlsx_sim_f.R 56 passed. The check tool runs scotcvd_sim with 150 patients.
- For the testing pass: R's last digit depends on the machine (glibc's FMA versions of log1p(), exp() and log() where the processor has FMA; Excel's and Windows' own libraries), so a formula with a jump at a value a time reaches exactly (a knot met by a step of adj_val(), a test such as time < 5) can, rarely, take the other side in Excel; run scotcvd_sim's .xlsm in Excel and compare. expm1() is still an approximation in the macro (it serves the Gompertz distribution's functions and qtimecov()); port glibc's if a case needs it.
- Next: patients drawn from the patient data, linked patients, the PSA; resources last or never.

Stage 6d, third part: clocks, drawn patients, tables and arrival times.
- Plan: a clock in months, weeks or days (the engine's discount rates per unit and its results in years); patients drawn from the patient data (the draw of replicate_profiles() recorded and replayed, patient_value() on the drawn row); then the features no example uses that the macro can run one patient at a time: tables and arrival times. Checks: variants of ssd_sim, cancer_sim, ipd_sim and cycles_sim.
- Built: gClock in the macro (rates per unit, ongoing QALYs and life years divided by it); the patients' rows drawn after the run's items (PexSampleInt or PexSampleProb with the weights' column), PexPatientValue on row gPdRows(patient); Walker's alias method in PexSampleProb; the sheet Live tables in a simulation's workbook; arrival times (gArrival, PexArrival, PexOnClock, the clock shifts of formulas, the start's events moved at its end, cycle starts on the analysis's clock).
- Found: R draws with replacement from more than 200 likely values by Walker's method, and under its default sampling each value takes an index from R_unif_index() and a second uniform, not one uniform; the recording now draws each value's place again as R does (checked against sample.int() on 6,000 draws). A simulation's workbook had no Live tables sheet, so a calculation's lookup named no range. The arrival's translation must run inside its procedure, which declares its temporaries.
- Result (29 December 2026): ssd_sim in months (6.6e-15) and cancer_sim in weeks (5.3e-15); ipd_sim with its patients drawn with replacement, weighted by age (Walker's method), and without (4.9e-15 each); ssd_sim with a calculation that reads a table (4.9e-15); ssd_sim with a random arrival (5.0e-15) and cycles_sim with arrivals in turn (2.8e-13, as cycles_sim) match PExEasy patient by patient in LibreOffice. test-pex_xlsx_sim_f.R 65 passed (one test changed, below).
- For the testing pass: with arrival times, next_event_time reads the analysis's clock in the engine's translation (it becomes next_event()$time, which .pex_des_since_arrival() leaves), where D330 gives formulas the patient's own clock; decide which is right and make the engine and the macro agree.
- Next: changes at set times (the calculations computed again in the macro), the PSA of a simulation; resources and linked patients last or never.

Stage 6d, fourth part: changes at set times.
- Plan: the engine's change event (.pex_change, last in the order of events) in the macro: parameters' changes at the patient's start, items' changes at a strategy's start, the rest at the change event, which reschedules itself while the patient has another event and goes once it is alone; the calculations translated into the macro and computed again after a parameter's change; parameters and calculations saved with the items so that each patient and strategy starts from its own. Check: ssd_sim with a calculation and four changes (a parameter and an item at time 0, a parameter at 3 and an outcome at 6).
- Built: PexChanges (the three modes, the engine's stale flag), PexChangeEvent, PexChangeReal, PexChangeGuard, PexChangeParameter and PexChangeNumber in the engine; PexChangeMake, PexRecalc, PexChangeAt and PexChangeKind made from the model (stubs without changes); PEX_N_MODEL_EVENTS and PEX_CHANGE_EV; the start's check of a finite event leaves out the change event, as the engine's.
- Found: counted backward, WARDEN marks the outcomes a reaction writes with active bindings, which also see the change event's assign() of an item; so a change at the change event marks an ongoing outcome as written (a change at the start does not, as WARDEN does not track the start's writes). Without it the backward variant's totals differed by up to 2.1 times.
- Result (29 December 2026): ssd_sim with changes at set times, and the same counted backward, match PExEasy patient by patient in LibreOffice (5.0e-15 each). test-pex_xlsx_sim_f.R 67 passed.
- Next: the PSA of a simulation; resources and linked patients last or never.

Stage 6d, fifth part: the PSA of a simulation.
- Plan: each PSA sample of a simulation has its own random numbers, which the workbook does not record, so Live PSA holds the samples' costs and QALYs as PExEasy's PSA gave them (the parameters stay on PSA samples), with the net benefits, the summary, the acceptability curve and the EVPI as the cohort's formulas over them, and the base case's row reading the Simulation sheet's means; no data table and no psa_run. Check: ssd_sim with a PSA of 6 samples (ssd_sim_runs), and the cohort's runs cases again, as the writer is shared.
- Built: .pex_xl_runs() and .pex_xl_psa() take `fixed`; the Simulation sheet records its mean rows as the results' rows; the live workbook of a simulation writes Live PSA when a PSA is given. pex_write_xlsx()'s help no longer lists random streams, patient data, arrival times and outcomes per cycle or backward as refused.
- Result (29 December 2026): ssd_sim_runs, 345 formula cells, none differs, and each patient's totals match (5.0e-15). test-pex_xlsx_sim_f.R 72 passed, test-pex_xlsx_live_sheets_f.R 21. The cohort's runs cases again (hiv, tkr, cancer_psm, migraine_tree, hiv_rates_floor, sick_sicker_time), as the writer is shared: every formula cell equal (worst relative difference 1.2e-11), totals 3.3e-15 or less.
- Next: none in stage 6d. Resources and linked patients stay refused (last or never).

The app's ids (29 December 2026).
- Found: the PSA page's one-page summary plot (item 133, 26 December) took the id psa_summary of the PSA's summary table, so the server's plot replaced the table and was drawn in the table's small box ("figure margins too large", the side chat's sighting); the Prices card on the PSA page (D264) and the Present page made pr_text and pr_plot both, so one of them showed the other's; the microsimulation's Run button and the fit page's Fit the moves were both ms_run, so either started both.
- Built: the plot is psa_onepage, the Prices card's ids price_param, price_wtp, price_run, price_text and price_plot, the fit page's button msfit_run. A test renders the page and finds no id twice, and finds no output made twice in the server's files.
- Result: the new test passes (it fails on the code before); test-pex_app_external_f.R 91 passed, test-pex_present_f.R 20, test-pex_app_fit_f.R 351.

Outcomes that take a column of the summary (29 December 2026).
- Found (stage 4c): `pex_sd_run()`'s summary has each outcome's column and its _undisc, then cost and effect as each kind's totals, the comparison's columns and nmb; an outcome named cost beside another cost outcome lost its column to the total (its _undisc stayed its own), and an outcome named strategy, nmb, icer and the like broke the table.
- Built: `pex_sd_model()` refuses an outcome named cost or effect unless it is the only one of its kind, and the names strategy, nmb, status, compared_to, inc_cost, inc_effect, icer, note and names ending in _undisc. The examples keep their outcomes (cost and qalys); the check tool's variant sd_levels, which adds peak_cost to the chronic example, names the example's cost outcome care_cost.
- Result: test-pex_sd_f.R 29 passed with the new test, and the known failure (1) above; sd_levels, sd_waiting_list and sd_chronic pass in LibreOffice.

Stage 7a: patients on one clock, resources of units and shared values (30 December 2026, D385).
- Plan: the owner asked for the workbook built completely where feasible, so resources and linked patients come in after all, in parts: 7a the constrained engine in the macro (one queue for the patients of a strategy, each patient's values kept between its events) with resources of units and shared values; 7b group sessions, units that change over time and pre-emptive resources; 7c linked patients. Checks: beds_sim and clinic_sim patient by patient, a smaller beds_sim with long queues, and ssd_sim on one clock without resources, with random streams and with changes at set times.
- Built: in the macro PexRunShared (each patient's items and start, the events in the queue's order, each patient's totals from its own rows through gIdx), the queue's heap (PexQPush, PexQPop, PexQDrop, versions per patient and event), PexSavePt and PexLoadPt with PexSaveItems and PexLoadItems made from the model (items, patient streams), PexAddRow shared by both runs, PexTotals over a patient's rows; the resources (PexResDim, PexResReset, PexResources made from the model, PexSeize, PexRelease, PexLeave, PexNFree, PexNUsing, PexUtil, PexQSize, PexHadQueue, PexQTime, PexSharedAdd, the queue's heap with its clean-up); the event functions and the change event's checks read the shared queue. In R: .pex_vb_resource() translates the resources' functions, the release action, PEX_SHARED, PEX_N_RES and PEX_N_STATE; .pex_xl_sim_unsupported() takes resources on one clock. The check tool adds ssd_sim_shared, streams_sim_shared (200 patients) and ssd_sim_changes_shared.
- Found: LibreOffice Basic skips the statements after a one-line If whose body is a ReDim when the condition is false (the second strategy's index was never built); written as blocks. PExEasy's patients table has an arrival column the macro does not write (not a kept item).
- Result (30 December 2026): beds_sim (1000 patients, 650 beds, 263 waits; 4.4 seconds a strategy in LibreOffice) and with 60 beds and 200 patients; clinic_sim with 300 and 1000 patients (531 waits, 13 who left the queue); ssd_sim on one clock, with random streams and with changes at set times: every patient's totals and kept values match PExEasy (worst 5.1e-15).
- For the testing pass: patient-level random streams on one clock are copied at every event (11.5 seconds for 200 patients in LibreOffice); keep a slot per patient if a model needs it faster.
- Next: 7b (group sessions, units over time, pre-emption), then 7c (linked patients).

Stage 7b: group sessions, units over time and pre-emption (30 December 2026).
- Plan: the rest of PExEasy's resources in the macro, copying each method of the compiled resource PExEasy calls and PExEasy's layer over them (pex_des_resources_f.R). Checks: the package's own test models (clinic_sim with group sessions, clinic_sim with urgent patients and a pre-emptive resource, beds_sim whose beds fall and rise at set times), and stage 7a's cases again.
- Built: PexRBlock, PexRFree, PexRFirst, PexRUse and PexRUnuse (the units in use in the order taken), PexRPreempt, PexRGive, PexRLose, PexPlanApply and PexQPeek (the plan's changes before the events at their times), PexBook; PexResInfo made from the model (the event that ends a use of a pre-emptive resource, the event a scheduled resource gives the next in line, the sessions' times, the plan's steps); PexSeats; each strategy's units start from gRSize0. .pex_xl_sim_unsupported() refuses only linked patients and resources in a model that is not constrained.
- Found: with arrivals, PExEasy books a session on the analysis's clock and gives its time on the patient's (less the arrival).
- Result (30 December 2026): in LibreOffice, by hand, every patient row and kept value the same as PExEasy's: group sessions (300 patients, 600 rows), pre-emption (400 patients, 6 pre-emptions, 800 rows) and beds that fall and rise (200 patients, 400 rows); tools/check_xlsx_live.R passed for those three (clinic_sim_sessions, clinic_sim_preempt, beds_sim_plan) and again for stage 7a's cases (beds_sim, clinic_sim, ssd_sim_shared, streams_sim_shared, ssd_sim_changes_shared), ssd_sim and carers_sim (not written, as intended); test-pex_xlsx_sim_f.R 80 passed (one test changed, below), test-pex_xlsx_live_sheets_f.R 21 passed.
- Next: 7c (linked patients).

Stage 7c: linked patients (30 December 2026).
- Plan: PExEasy's groups, group functions and signals (pex_groups_f.R) in the macro, on the shared clock of stage 7a. Checks: carers_sim, and a variant with households of three that uses every group function (of items, the clock, the patient's number and a parameter) and a signal after a delay.
- Built: PexGroups (found once per strategy, a heap sort by value then patient), PexGroupMembers, PexGroupCount, PexGroupOf (with Neumaier's sum and R's two-step mean), PexSignal; .pex_vb_group() translates the group functions, the signal row calls PexSignal, PEX_GROUP_SLOT and PexGroupLive() give the item of the groups; .pex_xl_sim_unsupported() no longer refuses linked patients.
- Result (30 December 2026): in LibreOffice, by hand, carers_sim (400 patients, 800 rows) and the households variant (300 patients, 600 rows) the same as PExEasy patient by patient, kept values included; test-pex_xlsx_sim_f.R 82 passed and test-pex_xlsx_live_sheets_f.R 21 passed (three tests changed, below); tools/check_xlsx_live.R passed for carers_sim (1000 patients), carers_sim_groups, clinic_sim_sessions, clinic_sim_preempt, beds_sim, ssd_sim and ssd_streams_sim.

Stage 8a: the EVPPI in the workbook (30 December 2026).
- Plan: the owner allowed alternatives where PExEasy's method cannot be copied; for the EVPPI, two of pex_evppi()'s own methods are formulas (binning and the linear regression), so Live EVPPI gives their numbers exactly. Checks: the PSA cases of tools/check_xlsx_live.R, with sick_sicker (four strategies) and screening_tree added at 100 samples.
- Built: R/pex_xlsx_live_voi_f.R, .pex_xl_evppi(): targets as pex_evppi()'s defaults (parameters with a distribution that vary, then the parameter groups); binning by RANK, COUNTIF, ROUNDUP and SUMIF; the linear regression by INDEX(LINEST()), with the columns lm.fit() keeps; gaps from the strategy best on average. .pex_xl_psa() writes Live PSA samples for a simulation too and returns its rows and net benefits' columns. The check tool compares Live EVPPI's cells at their column's scale.
- Found: pex_evppi() orders its results by the EVPPI, so the sheet matches them by name.
- Result (30 December 2026): the nine PSA cases passed cell by cell (worst relative difference 3.4e-11); test-pex_xlsx_live_runs_f.R 11 passed (one new test), test-pex_xlsx_sim_f.R 82 passed.
- Next: 8b, the EVSI by the Gaussian approximation with a linear regression (an alternative: PExEasy's reads a smooth regression), and 8c, a simulation's PSA run again by the macro.

Stage 8b: the EVSI in the workbook, an alternative (30 December 2026).
- Plan: Live EVSI from a pex_evsi() result passed to pex_write_xlsx() (and by the app's live download), for designs that inform one parameter: the Gaussian approximation as pex_evsi(method = "gaussian") forms the posterior means, with a linear regression in place of the smooth one; sizes and the study's inputs live; PExEasy's EVSI beside it. Checks: six studies in tools/check_xlsx_live.R (each single-parameter design).
- Built: .pex_xl_evsi_linear() (the method in R) and .pex_xl_evsi() in R/pex_xlsx_live_voi_f.R; `evsi` in pex_write_xlsx(), .pex_xlsx_workbook(), .pex_xlsx_live() and .pex_xl_runs(); the app passes evsi_current().
- Result (30 December 2026): the six studies passed cell by cell (worst relative difference 3.4e-11); test-pex_xlsx_live_runs_f.R 19 passed (one new test). Against PExEasy's own: 17 against 12 at 200 people, 65 against 51 at 1,000 on cancer_psm's hazard ratio (D384).
- Next: 8c, a simulation's PSA run again by the macro with the base case's random numbers.

Stage 8c: a simulation's PSA run again by the macro, an alternative (30 December 2026).
- Plan: PEX_RunPSA runs each PSA sample with the base case's random numbers (psa_run sets the sample, the workbook recalculates, draws with changed parameters are made again), puts the means on Live PSA runs and switches Live PSA to them (psa_use); checked against PExEasy run with each sample's parameters and the base case's seed.
- Built: the macro's run as PexRunAll, shared by PEX_RunSimulation and PEX_RunPSA, and PexWhere for the messages; PexPsaInfo written after the PSA's sheets (.pex_xlsx_live()); for a simulation .pex_xl_psa() writes psa_run, psa_use and Live PSA runs, Live PSA's samples' cells choose by psa_use, and .pex_xl_runs() gives each sampled parameter's value in the run; tools/xlsx_recalc.py runs the macro PEX_MACRO names; the check tool's PSA re-run cases.
- Result (30 December 2026): ssd_sim_psarun (5 samples, worst relative difference 9.7e-16) and sick_sicker_microsim_psarun (4 samples, 2.1e-15) passed, with the base case after them; ssd_sim_runs and ssd_sim passed again; test-pex_xlsx_sim_f.R 84 passed (one test changed, below), test-pex_xlsx_live_runs_f.R 19, test-pex_xlsx_live_sheets_f.R 21.

Stage 9a: a simulation's one-way analysis, run by the macro (30 December 2026).
- Plan: PExEasy's DSA of a simulation runs each run with the base seed, so the macro, running each with the base case's random numbers, gives its results exactly: Live DSA for a simulation (no data table), dsa_run, and PEX_RunDSA. Checks: two DSA re-run cases against pex_run_dsa().
- Built: .pex_xl_runs() takes a simulation's DSA through the cohort models' path (one loop for the runs' values on Live parameters), .pex_xl_dsa(fixed = TRUE) without data tables, PEX_RunDSA and PexDsaInfo in the macro, the check tool's DSA re-run cases.
- Each patient's stream past the recorded draws (found by the check: patients who live longer drew from the macro's own generator): the recording keeps each patient's L'Ecuyer-CMRG state after its last draw in its events; the macro steps MRG32k3a as R does and makes the draws by inversion, R's exp_rand() and R_unif_index() as R makes them. pex_validate() refuses a general population's table with a second key, which stopped pex_run() with an internal message.
- Result (30 December 2026): test-pex_xlsx_sim_f.R 93 passed (two new tests), test-pex_xlsx_live_runs_f.R 19, test-pex_xlsx_live_sheets_f.R 21, test-pex_engine_f.R 712 passed with the new test of the second key; the test "the risk of death is at least the general population's (D225)", written before and not run until now, has a failure and an error of its own (below, for the testing pass). LibreOffice: see the check in D384.
- For the testing pass: test-pex_engine_f.R, "the risk of death is at least the general population's (D225)", a test written but not run (D157): (1) `expect_equal(pex_run(...)$trace$Base[2, 1], 0.5)` compares a value named Alive with an unnamed 0.5; (2) `pex_test_two_state(..., transitions = "rates")` gives the dead state's move to itself as 1, which rates refuse (it must be C), so the test stops there before its last lines. Both are the test's, not the engine's. Also: a simulation of patients who share resources keeps the macro's own generator past the recorded draws (their engine moves between the patients' streams); give it the streams if a case needs them.

Stages 9b and 9c: the two-way and threshold analyses run again (30 December 2026).
- Plan: pex_twoway() and pex_threshold() run the model with parameters set and the rest at their values, which the workbook can do exactly: two-way data tables of the best strategy and the net benefits (a simulation: the macro PEX_RunTwoway), the threshold's curve by a data table and its thresholds by the macro PEX_RunThreshold with R's R_zeroin2() ported (a cohort model's workbook then an .xlsm). The app's live download passes its own results.
- Built: R/pex_xlsx_live_twoway_f.R and R/pex_xlsx_live_threshold_f.R; two-way data tables in the sheet writer (dt2D); the parameters' fallback cells in .pex_xl_runs(); the macros and their globals; pex_write_xlsx(twoway, threshold); the app.
- Result (30 December 2026): test-pex_xlsx_live_runs_f.R 28 passed (two new tests), test-pex_xlsx_sim_f.R 97 (one new); LibreOffice as in D384 (the input cells as formulas after the check found that LibreOffice's tables do not reach a parameter through ISNUMBER() of an empty cell)). tools/check_xlsx_live.R passed for hiv_twoway, cancer_psm_twoway, ssd_sim_twoway, hiv_threshold and ssd_sim_threshold, and again for 21 simulation cases and hiv_runs.
- Found by the regression run: stage 9a's constant of the streams table, PEX_N_STREAMS, had the name of the random streams' count, so a model with random streams (ssd_streams_sim) stopped at its first patient; it is PEX_N_CONT now (the line of the 9a test that names it, written in this round, follows).

Stage 9d: scenarios and subgroups, live (30 December 2026).
- Plan: pex_write_xlsx(live = TRUE, scenarios = pex_run_scenarios(), subgroups = pex_run_subgroups()) writes Live scenarios and Live subgroups: a run cell (scen_run, sub_run; 0 is the base case); the changes as inputs (a parameter's value, a discount rate, a time horizon in years; a calculation's formula as text, its Excel formula in the calculation's own cell); a data table of each strategy's costs, QALYs and life years in each run (a simulation's by the macros PEX_RunScenarios and PEX_RunSubgroups); each strategy's net benefit and the best strategy, and for subgroups their shares and the population. Each parameter, calculation and discount rate that a run changes takes its value by IF() on the run cell, before the DSA's and PSA's choices; the other members of a Dirichlet group rescale as the engine rescales them. A time horizon: the cycles are written to the longest horizon of the base case and the runs, and every total, check, budget year and optimal policy counts the cycles of the run's horizon (pex_n_cycles). A calculation that a run makes change with the cycle (or the time in a state) is a column on Live cycles in every run (.pex_prepare() takes the other formulas' symbols). Checks: the examples' scenarios (hiv, thr, sick_sicker, sick_sicker_time, vaccination, cancer_psm, diet_tree, ssd_sim, exacerbations) and subgroups (lines_psm, and a model whose subgroups change the time horizon) against pex_run_scenarios() and pex_run_subgroups().
- Built: R/pex_xlsx_live_scen_f.R (the plan of what each run changes, .pex_xl_prepare(), the two sheets, the macro's info); .pex_prepare(alt_calc_vars); the parameters' fallbacks in .pex_xl_runs(); every calculation's cells through .pex_xl_calc_formula(); the discount rates and pex_n_cycles on Live parameters; the totals, checks, Simpson's weights, budget and best policy by the run's horizon; PEX_RunScenarios and PEX_RunSubgroups; pex_write_xlsx(subgroups) with a sheet Subgroup results; the app passes both results.
- Result (30 December 2026): tools/check_xlsx_live.R passed for hiv_scen, thr_scen, sick_sicker_scen, sick_sicker_time_scen, vaccination_scen, cancer_psm_scen, diet_tree_scen, hiv_scen_longer, lines_psm_sub, hiv_sub_horizon, ssd_sim_scen and ssd_sim_sub (each run to 4.8e-15 or closer), and again for 23 base-case cases; test-pex_xlsx_live_scen_f.R 20 passed.

Stage 9e: scenarios of the method settings, live (30 December 2026).
- Plan: the within-cycle correction (Simpson's weights and the exact time in each state's J written when any run uses them), the discount timing and steps, each by IF() on scen_run.
- Result (30 December 2026): cancer_psm_methods, hiv_rates_methods and hiv_rates_exact_methods passed (to 3.7e-15), with hiv_scen, hiv_scen_longer, cancer_psm_scen and four base cases again.

Stage 10a: access to care, live (30 December 2026).
- Plan: pex_write_xlsx(access, live = TRUE): Live places (inputs) and Live access (travel times, people sent, areas' minutes, the summary overall and by region, the patient data) by formulas; the macro PEX_RunAccess for roads (Dijkstra) and capacities (the transportation problem), ported from R; pex_access() keeps speed, detour and capacity; the app's access page gets a button.
- Built: R/pex_xlsx_live_access_f.R; .pex_access_xlsx(live); pex_write_xlsx() for an access result with live = TRUE (an .xlsm with roads or capacities); tools/xlsx_recalc.py runs PEX_RunAccess; the check tool's access cases.
- Found: pex_travel_times() stopped for longitudes and latitudes (pmin() lost the matrix), fixed, with a test.
- Result (30 December 2026): eight access cases passed in LibreOffice (to 3.5e-15, two with PExEasy's numbers zeroed so that only the macro's could pass); test-pex_xlsx_live_access_f.R 8 passed; test-pex_xlsx_f.R 37 passed (one test changed, under Changed tests); test-pex_spatial_f.R 78 passed and one older test, written and not run (D157), fails for the testing pass: "site choice by swaps finds the best set on a large problem" expects the swaps of pex_locate_facilities() to find the best set, which its documentation says they often but not always do (it fails without this round's changes too).

Stage 10b: a policy learned by simulation, live (30 December 2026).
- Plan: R's Mersenne-Twister and sample.int() in Basic, checked against R first; pex_rl() keeps its seed and full policy; Live MDP takes an RL result (choices in every state) and runs the learned policy forward; Live RL holds the macro's inputs and outputs with the values, regret and agreement as formulas; the macro PEX_RunRL ports pex_rl().
- Built: R/pex_xlsx_live_policy_f.R; .pex_xl_mdp(extra); .pex_xlsx_live() attaches PExEasyPolicy; tools/xlsx_recalc.py runs it; the check tool's RL cases.
- Found: R's Walker's method draws each place by R_unif_index() and a uniform (R 3.6.0 and later); the simulation macro's recorder already did so.
- Result (30 December 2026): five RL cases passed in LibreOffice (hiv, sick_sicker, thr, two written from another seed); hiv_mdp, sick_sicker_choice_mdp, hiv_simpson_mdp and hiv passed again; test-pex_xlsx_live_policy_f.R 6 passed, test-pex_xlsx_f.R 37, test-pex_pomdp_f.R 28.

Stage 10c: a policy by what is seen, live (30 December 2026).
- Plan: Live MDP for a POMDP result; Live POMDP with the observation matrices as inputs and the macro's outputs, values by formulas; the macro PEX_RunPOMDP ports pex_pomdp() with R's round() and order() reproduced; the input reader shared with PEX_RunRL.
- Built: .pex_xl_pomdp(), .pex_xl_policy_inputs(), the shared reader .pex_vba_policy_read, .pex_vba_pomdp_code; the check tool's POMDP cases.
- Found: LibreOffice's Basic shares assigned arrays (a ReDim of the same bounds clears both); fixed by copying.
- Result (30 December 2026): five POMDP cases passed in LibreOffice (to 4.5e-15); RL cases passed again after the shared reader; test-pex_xlsx_live_policy_f.R 11 passed.

## Before the testing pass (30 December 2026)

The owner: "work on the other things that you think can be done before the
testing pass". Claude's order: item 86, item 88, gaps L44, L34 and L42/L47;
the "i" buttons (item 73) and `extract_from_reactions()` (L25) turned out to
be done already.

### Item 86: the engine profiled

- Every cohort example's base case runs in under 0.1 s; 5,000-sample PSAs
  take under 3.5 s (sick_sicker_time, with a 75-cycle tunnel, the slowest);
  a 600-cycle model's 2,000-sample PSA takes 2.6 s with no line of the
  engine above 10% of the time.
- Tried: the tunnel loop on the occupied cycles only (`.rowSums()` over the
  first w columns, the shift by `c()`). The 14 cohort examples' results,
  PSAs, traces, matrices and rewards were identical before and after
  (`identical()`), but not faster: R copies the columns it narrows to.
  Smaller chunks of runs did not help either. No change made; compiled code
  would break the web build's one source.

### L44: IPCW and the bootstrap of adjustments for switching (D386)

- Plan: `.pex_cox()` (Breslow, weights, (start, stop] rows, robust variance
  by patient) in base R; `pex_ipcw()`; the hazard ratio of the adjusted data
  in `pex_rpsftm()` and `pex_two_stage()`, which keep their arguments;
  `pex_switching_bootstrap()` for the three; the fit page's card for the
  three methods and the bootstrap.
- Found while building, by simulation: a time-only logistic numerator
  fitted on the eligible periods undid the correction (it conditions on
  eligibility); the numerator is now the Kaplan-Meier share not yet
  switched. Switching at the moment of becoming eligible is a regression of
  its own, as one model for it and for later switching over-corrected (log
  hazard ratio -1.15 against -0.38). Long periods understate the weights
  when many switch in them: a warning above 10% in many periods.
- Checks: `.pex_cox()` against survival::coxph() to 1e-13; three simulation
  studies (D386). Tests run once: test-pex_switching_f.R (31 expectations),
  the RPSFTM block of test-pex_fit_survival_f.R, the new block of
  test-pex_app_fit_f.R.

### L34: outcomes in their own units in the DSA, scenarios and simulations (D387)

- The DSA and scenario runs keep each run's outcome totals; `pex_tornado()`
  and `pex_compare_scenarios()` take `natural` for the difference and the
  cost per outcome avoided; a simulation's outcomes have a column `better`
  and `pex_outcomes()` compares those of kind "other"; the app's DSA list,
  scenario table and results card follow.
- Checks: Tegaderm's cost per CRBSI avoided -8,310 in the base case and the
  tornado; the exacerbations example with exacerbations counted, 1,436 per
  exacerbation avoided. Tests run once: test-pex_outcomes_f.R (55); the
  analysis, files, model, plot, app and simulation tests fail as before the
  change (their failures predate it), but for the simulation test of the
  outcomes' columns, changed for the new column (under Changed tests).
- Left (put to the owner): a simulation's PSA, DSA and scenarios do not yet
  give its outcomes in their own units.

### Two currency reports of the side chat (30 December 2026)

- The acceptability curves stopped at the default 100,000 whatever the
  model's threshold: a threshold set in the app (the box or a country's
  preset) or by a builder above the curves' highest threshold now raises it
  to a round number at least twice the threshold (`.pex_curves_max()`); a
  model opened keeps its saved range, so opening a file changes nothing.
- The builders' step 8 wrote "372,621 ₹" where the results write
  "₹372,621": it now uses `.pex_money()`, as the results do.
- Left as it is: the R script writes "₹" as the escape "\u{20b9}", the same
  text in R, so that the script reads the same in every locale (a literal
  character can fail to parse in some multibyte locales).
- Checks: the new tests of `.pex_curves_max()` (6), the builder's model and
  the app's threshold box pass; the app test "the website's workflow checks
  the built app in Chromium..." fails, before and after: it predates D379,
  which runs the site's check on pull requests (for the testing pass).

### Item 88: the app's server and page split inside (D388)

- The function of each session (about 6,800 lines) keeps its core (about
  1,000); five parts move verbatim to `R/pex_app_server_tools_f.R`,
  `_results_f.R`, `_dsa_f.R`, `_psa_f.R` and `_files_f.R`, each
  `function(server_env) with(server_env, {...})`, called in their order.
  `.pex_ui()` moves the Build pages, the Results tab and the Sensitivity
  tabs to `R/pex_app_ui_build_f.R`, `_results_f.R` and `_sensitivity_f.R`.
  The largest file is now 1,801 lines. Gap L32's four other long files move
  a tail of whole definitions to `pex_fit_survival_tools_f.R`,
  `pex_methods_analyses_f.R`, `pex_plot_diagram_f.R` and
  `pex_report_analyses_f.R` (each file now 644 to 2,229 lines); load-time
  constants stay in place.
- Checks: the parse trees of the 689 statements of the session function and
  the 24 of `.pex_ui()` are identical before and after; the 6,765 code and
  comment lines moved verbatim; the page's HTML is identical (903,058
  characters); none of the moved code uses `parent.frame()`, `sys.call()`,
  `on.exit()` or a top-level `return()`, which `with()` would change. R CMD
  check skips the code inside `with()` (`skipWith = TRUE`), so the shared
  names give no notes. All 2,440 objects of the namespace are identical
  before and after (but the eight new functions, `.pex_server()` and
  `.pex_ui()`; the 60 compiled-code handles differ only in their addresses);
  the help files change only in the file they name. The app's eleven test
  files ran before and after.

## The owner's answers of 31 December 2026: the work before the testing pass

The owner chose, on Claude's views (MASTER.md): L47 option (a), the events
a person is waiting for drawn again from the new risk, each keeping their
luck, with L42 and simple queues in the builder; the rest of L34 now; item
72's three points (a general population's table by sex taken with the
cohort's share of men and mixed by the share of each sex still alive, "2b
is fine because we are both detailed strong and also ethics or right";
resources in a model that is not constrained refused; R's four rejection
draws in the macro and streams for patients who share resources);
next_event_time() on the patient's own clock (D330); the UK's 2026
EQ-5D-5L value set before the release if its licence allows, no national
unit costs shipped (L39, L46); the data checks T8, T9 and L37, the survey's
recount T30 and the drafts of T22 before the testing pass, which starts
only on the owner's call. Claude's order, a pull request each: D330's
clock; L47 with L42 and queues; L34; item 72's three points; the UK value
set; T8, T9 and L37; T30 and T22.

### Round 1: next_event_time() on the patient's own clock (D389)

- Plan: `.pex_des_since_arrival()` subtracts the arrival from
  `next_event()$time`, as from get_event(); adj_val()'s check keeps its words
  for a patient's last event on the new form; the macro writes
  `(PexNextEventTime() - gArrival)` with arrivals; the help of `arrival`
  names next_event_time(). Checks: a test model whose reaction records
  next_event_time() - time, with and without an arrival, and on one clock;
  every example before and after; the Scottish CVD model with arrivals in
  LibreOffice (a new case of the check tool).
- Result (31 December 2026): the test model's gap is 1 year with an arrival
  at 2, on its own and constrained (3 before the change); every one of the
  35 examples' base cases identical before and after; scotcvd_sim_arrival
  (100 patients), ssd_sim_arrival and cycles_sim_arrival passed in
  LibreOffice (to 6.9e-15, 5.0e-15 and 2.8e-13). Tests run once: the two
  arrival blocks of test-pex_des_f.R (12 expectations) and the arrival block
  of test-pex_xlsx_sim_f.R (9). Found: no_cycles_sim cannot take arrivals
  as it stands (its cycles start at the run level, which D330 refuses).

### Round 2a: characteristics gained during a builder simulation (L47, option (a))

Round 2 is split in three, a pull request each: 2a the characteristics people
gain, 2b simple queues, 2c L42 (fitted curves with each person's covariates,
larger than first thought: the builder's simulations take no curves yet).

- Spec (the owner's option (a)): when a person gains a characteristic partway
  through a health state, the times of the moves, the death from other
  causes and the events they are waiting for are drawn again from the new
  risks, each person keeping their luck (their random numbers).
- Answers: step 5's characteristics get `trait_gains` (of 100 people without
  it, how many gain it in a year, in any living state) and
  `trait_gain_events` (an event of step 2 at which people gain it, the first
  time it happens to them); both may be given. Checks: a number from 0 to
  below 100; an event that happens somewhere. Simulations only (the
  builder's Markov models take no characteristics, L12).
- The model: a parameter `p_gain_<key>` and a calculation `r_gain_<key>`;
  a patient-level item of the time of gaining it, `qexp(runif(1), rate)`,
  the same in every strategy; an item `with_<key>` (patient_strategy, at
  first `has_<key>`); the person's ratios of moves and events that the
  characteristic changes become patient_strategy items (the ratio of death
  from other causes stays patient level: it serves the first draw alone);
  an event `gain_<key>`, scheduled at the start for people without it, and
  at the trigger event (after its count is set, for those who have it then).
- The event `gain_<key>`: `with_<key>` set to 1, the ratios set again; then
  each pending move of the person's state that the characteristic changes,
  each strategy's formula by its hazard shape g(s) (the strategy's hazard
  ratio while its effect lasts, fading, 1 after): what is left of the
  cumulative hazard, J = integral of g from now to the pending time, divided
  by the characteristic's hazard ratio, then the time at which the new
  hazard uses it up (draw_move's inverse with a rate of 1); a constant g
  gives time + (T - time) / hr. Death from other causes: Gompertz,
  log(1 + (exp(s (T - time)) - 1) / hr) / s; a life table, qpiecewise() of
  1 - exp(-J / hr) from the age now, J from a new `hpiecewise()`, the
  cumulative hazard between two times. Events of step 2: their rate times
  the rate ratio, the pending time time + (T - time) / rr. Rows only where a
  ratio is not 1; conditions on the state and `has_event(, exclude_inf =
  TRUE)` (an event pending at Inf stays there, and the macro's 1E+300 does
  not overflow).
- The workbook: the macro translates qpiecewise() and hpiecewise() (builder
  simulations with a life table could not be written live before).
- Checks: the redraw formulas evaluated against numerical integration and
  root finding; the share who move by a time against the closed form for a
  constant hazard that changes at an exponential time; the structure of the
  model; a builder model with every kind in LibreOffice, patient by patient.
- Plan review against the spec: luck kept (no new random number at a gain;
  the gain's own draw at the patient level); every hazard the builder makes
  covered (constant, piecewise, fading, Gompertz, life table, events); rows
  only where a ratio changes, so models without gains are unchanged.
- Found while testing: R's `$` read `trait_gain` as `trait_gain_event` when
  only the event was given (partial matching), so the answers are named
  `trait_gains` and `trait_gain_events`, neither the start of the other.
  The macro had no qpiecewise(), so builder simulations with a life table
  could not be written live before this round.
- Result (31 December 2026): the redraw formulas match numerical
  integration and root finding in 112 cases (to 1e-9); the share alive at 5
  years matches the closed form (4,000 people, within 4 standard errors,
  and 10 or more from the share without gains); nine builder models without
  gains identical before and after; the 35 examples identical; qpiecewise()
  identical to before for u, and hpiecewise() equal to a sum by hand to
  2e-16. LibreOffice: wizard_gain_life and wizard_gain_gompertz (300
  people each, about 10,000 random numbers) match PExEasy patient by patient
  (1.0e-14, 1.2e-14). Tests run once: the new blocks of
  test-pex_app_wizard_f.R (8 blocks, 157 expectations) with the seven older
  blocks of characteristics (76), the new block of test-pex_des_f.R and of
  test-pex_xlsx_sim_f.R.

### Round 3: a simulation's PSA, DSA and scenarios with outcomes in their own units (L34, D391)

- Plan: the engine keeps each run's totals of the outcomes of kind "other"
  with a direction (`oc_disc`, `oc_undisc`); `.pex_psa_end()` puts a
  simulation's into `natural_outcomes`, so the browser workers' jobs and
  merge carry them; `pex_outcomes()` takes a simulation's PSA;
  `.pex_counted_outcomes()` and `.pex_natural_choice()` read
  `.pex_natural_list()`, for every model type; the app's DSA list and
  scenario table use it. Checks: the exacerbations example with
  exacerbations counted, the workers' merge, every example before and after.
- Result (31 December 2026): the PSA keeps the counts (6 samples, 2
  strategies), pex_outcomes()'s means equal them, the workers' merged PSA is
  identical to the PSA, the DSA's base counts equal pex_run()'s, and the
  tornado's and scenarios' base cost per exacerbation avoided equal the base
  case's; the 35 examples identical. Tests run once: the new block of
  test-pex_outcomes_f.R and the whole file (12 blocks, 62 expectations,
  none failing), and the browser workers' block of test-pex_des_f.R.

### Round 4: item 72's three points (D392, D393, and the macro's draws)

- 4a, resources in a simulation that is not constrained refused (D392):
  pex_validate()'s warning becomes an error, in plain words, naming the
  setting; the help of `constrained` and the guide say so. Tests run once:
  the resources blocks of test-pex_des_f.R, the two workbook blocks and the
  app's block of the setting (9). Three tests changed (below). Found, for
  the testing pass: in test-pex_des_f.R's block on resources, the row added
  to the resources table has fewer columns than the table now has, so its
  rbind() fails (a test written but not run, D157).
- 4b, a general population's table by sex (D393). Plan: the setting
  `population_shares` ("key: share" pairs, formulas of the parameters),
  compiled with the age at the start; checks in plain words (no shares, keys
  missing, utilities by key without the risk of death by the same keys,
  shares not adding up to 1 at run time); the engine's floor and norms per
  key, mixed by the shares still alive (the death curve) and by the time
  alive in each cycle (the utilities), a single table computed as before;
  the workbook's Live parameters, Live tables (from column 5) and Live
  cycles; the app's box; the methods' sentence. Also fixed: the check of
  unused inputs left out the settings' tables and the formulas of the age
  and shares at the start.
- Result (31 December 2026): by sex with shares 0.6 and 0.4 equals
  pex_life_table("GBR", "both", male_share = 0.6) (trace to 4e-16), shares 1
  and 0 equal the men's table, utilities by sex equal a hand computation (to
  2e-16); fixed shares instead would give 0.024 life years less at age 50.
  The 35 examples identical. LibreOffice: hiv_floor_norms_by_sex,
  cancer_psm_floor_by_sex and hiv_rates_floor_by_sex passed (totals to
  3.5e-15), with hiv_floor_norms, cancer_psm_floor, hiv_rates_floor,
  sick_sicker_floor, cancer_psm_norms_varying, built_curves_floor,
  sick_sicker_time_floor and hiv again. Tests run once: the two blocks of
  test-pex_engine_f.R (9; the older block of D225 fails as before, for the
  testing pass) and the new block of test-pex_xlsx_live_sheets_f.R.

### Round 5: the UK's EQ-5D-5L value set of 2026 (L39, D394)

- Plan: the licence and form checked first (the owner's condition); then
  `"uk_5l"` in `.pex_eq5d_sets` (additive, no constant, no N3 term), the
  help with NICE's position and the reference, the app's EQ-5D tool, a test
  of the published states and one of the app's tool. The default stays
  `"uk_3l"` (D394).
- Result (31 December 2026): EuroQol states that the value set is free to
  use by anyone, and two CRAN packages ship it; the coefficients equal
  EuroQol's scoring code; all 3125 states equal its Excel tool's table (to
  1.7e-16) and the paper's states. Tests run once: test-pex_utility_norms_f.R
  (34) and the new block of test-pex_app_f.R (3). No changed tests.
- Also on 31 December: T9, the price data rebuilt from the World Bank,
  unchanged (its data of 16 December 2026 were already in the snapshot).

### Round 6: the reference cases and thresholds (T8, L37, D395) and T22

- Plan: each reference case, NICE's severity weights and the thresholds of
  Ireland and Poland checked against the current documents; the values,
  sources and help changed where a document changed; the drafts of the
  reports to other packages' authors (T22) in dev/reports/.
- Result (31 December 2026): 16 of 20 bodies hold; TLV's and C2H's sources
  are their 2026 documents (C2H's scenarios 0% and 4%); Poland's threshold
  is 270,624 PLN (the notice of 29 October 2026); Ireland's note names the
  agreement of 2026; NICE's weights hold, and pex_severity()'s help says
  NICE's 2026 rule on the shortfall's utilities. Four bodies' sites refuse
  automated reading (CDA-AMC, HIQA, HITAP, HIRA): their numbers agree with
  indirect sources, to check by hand at the testing pass. Tests run once:
  the four blocks of the presets and thresholds in test-pex_model_f.R (16).
  One changed test (below). T22: eight drafts, each checked against the
  notes; the book's file name checked in voi 1.0.3.

### Round 4c: R's draws by rejection in the live workbook's macro (item 72, D396)

- Specification: the macro makes R's draws whose uniforms depend on their
  parameters (gamma, beta, Poisson, binomial, negative binomial,
  rgamma_mse(), rbeta_mse(), draw_tte()'s gamma and beta, and sample.int()'s
  R_unif_index()) exactly as R does, (a) past the recorded draws and (b)
  where an input changes a recorded draw's parameters (a one-way, two-way,
  threshold or scenario run, a PSA sample on Live PSA), as PExEasy's own
  run with the base seed does; seeded draws (set.seed() in draw_tte() and
  WARDEN's seeded draws) from the seed's stream; patients who share
  resources each keep their stream, as the constrained engine does.
- Design. The recording: each draw's part, from the engine's stage (1 the
  patient's items, 2 the strategy's items, 3 its events, 0 the run), each
  part drawn by R from its own stream (D103); R's L'Ecuyer-CMRG state before
  each draw of the list above without a seed; each patient's stream after
  its events also for constrained models. The workbook: column L "Part";
  the states before draws in columns V to AB. The macro: VBA copies of R
  4.3's rgamma.c, rbeta.c, rpois.c, rbinom.c and rnbinom.c, their uniforms,
  normal values (inversion) and exponential values from the patient's
  stream while it is in step with R's, else from the macro's own generator
  (no more stops for a changed gamma or beta draw); each part starts at its
  first recorded draw and ends at its last, so that a part's changed count
  does not shift the next; a changed draw of the list loads R's state before
  it (its seed's, if seeded) and skips the rest of its part's recorded
  draws, the part going on with R's stream (the existing path past the
  recorded draws, stage 9a); R's set.seed() (RNG_Init) for seeded draws on
  the stream; on the shared clock, each patient's stream kept between its
  events. rgamma()'s second recorded parameter becomes the scale (R's own
  argument, exact), and rnbinom() with mu records mu (R's rnbinom_mu()).
- Tests: R copies of the four algorithms against R (104 parameter sets, all
  branches, 2000 draws each: 208,000 draws identical, and the stream's state
  after each run identical); the macro's copies against R in LibreOffice by a
  test macro driven from R (tools/check_xlsx_live.R); the recording's parts,
  states and seeds (test-pex_xlsx_sim_f.R); LibreOffice one-way reruns with
  the draws' parameters varied (cancer_sim, scotcvd_sim, exacerbations) and
  a constrained model's (beds_sim), and the earlier cases again.
- Result (31 December 2026): the R copies matched R on 208,000 draws (104
  parameter sets, the stream's state after each run identical); the macro's
  copies matched R in LibreOffice on 53 runs of 300 draws (worst 4.9e-15,
  states identical). Found and fixed on the way: LibreOffice's ^ gives
  infinity for the largest double (now made by doublings), VBA stops at a
  division by an exponential that underflows to 0 and at log(0) (guarded
  where C goes on), and R's shortcuts that take no uniform (a standard
  deviation of 0) had to be followed on the stream, with R's state kept before
  such a draw. One-way reruns against pex_run_dsa(): cancer_sim 3.7e-15,
  beds_sim 8.5e-16, where main's macro differed by 1.9e-2; scotcvd_sim
  2.3e-15 over 8 runs, where main's macro stopped; ssd_sim and
  sick_sicker_microsim as before; the other 52 simulation cases of
  tools/check_xlsx_live.R pass, none with a draw out of step. Tests run
  once: test-pex_xlsx_sim_f.R (107). Also added: seeded draws keep their seed
  as a parameter (the macro makes R's set.seed()); the status line counts the
  parts of patients' draws out of step with R's. Left: Poisson-gamma event
  times stay replay-only (D396).

### Round 7: random numbers per kind of event, then queues in the builder (L47 option (b))

The owner's answers of 31 December 2026: L47 (b) ("1b") and L42 (a) ("2a",
round 8, before the testing pass).

- 7a, specification: a simulation setting `event_streams` (FALSE by
  default, so every existing model keeps its numbers). With it, each
  patient's reactions to each kind of event draw from a stream of their own,
  the same in every strategy: the k-th event of the model's list takes
  substream 1 + (strategies) + k of the patient's stream (D103's layout:
  substream 1 the events, 1 + a the a-th strategy's items), and the start's
  draws stay on substream 1. A wait for a resource, or a strategy that
  changes the order of a patient's events, then changes no other kind of
  event's numbers, and the warning on draws in a constrained model's
  reactions is not given. Both engines (one patient after another, and on
  one clock), the runs that stop and go on, the parallel runs, the R script
  (run_sim(event_streams = )), the methods' text, the app's setting, files;
  the live workbook's macro gives each kind of event a part of its own (its
  rows, place and stream for each patient and strategy).
- 7b: the builder's simple queues, designed once 7a is in: a resource of
  units that people need in a state, waiting in turn when none is free, the
  model constrained with event_streams on.
- Tests: off, every example identical to before; on, each kind of event's
  draws are the same whatever other events a strategy adds or reorders; the
  warning; the script; the macro in LibreOffice (a constrained model with the
  setting, its base case and one-way reruns).
- 7a, result (31 December 2026, D397): with the setting off the 35 examples
  are identical; on, a model whose two events come in either order keeps
  each event's draws in both strategies, in both engines (off, they swap);
  runs in steps, saved and loaded, give pex_run()'s results (thr_sim,
  beds_sim); the R script runs. Tests run once: the new blocks of
  test-pex_des_f.R (with three nearby blocks, 23), test-pex_sim_step_f.R
  (with the saved-run block, 56) and test-pex_xlsx_sim_f.R (the whole file,
  108, and the new block, 12). LibreOffice: thr_sim with the setting and
  sick_sicker_microsim on one clock with and without it match PExEasy;
  their one-way reruns match pex_run_dsa(). Found and fixed: on one clock,
  patients who draw in reactions got each other's recorded numbers in the
  macro (main's macro: sick_sicker_microsim on one clock off by a factor of
  130 in the patients' totals), now each patient's rows are kept together;
  a part of a patient's events that drew nothing in PExEasy's run, made to
  draw by a changed run, now starts where R's stream for it starts (thr_sim's
  one-way rerun with the setting differed by 3.4e-3 before). The full
  simulation suite in LibreOffice (63 cases) passes.
- 7b, specification (D398): step 4 of a simulation may name a place people
  wait for (a living state reached by a move, not the start; the places'
  name; a whole number of places). The model: a resource of that many
  units, constrained and event_streams on, items got_, queued_, waited_,
  the outcome of the years waited; the move to the state asks for a place
  first, and with none free the person waits where they are, the move's
  other reactions held until the place given back brings it; every other
  move and death leaves the queue (leave_queue()) or gives the place back;
  no move to the state drawn again while waiting; the wait counted when
  served, on leaving the queue and at the end. Step 8 runs all the people
  and gives the weeks waiting. Tests: structure, checks, answers, the
  dialogue, step 8; more places than people equal to the model without the
  queue on one clock; the line never longer than those who joined it.
- 7b, result (31 December 2026, D398): as specified. Tests run once: the
  new blocks of test-pex_app_wizard_f.R with their neighbours (the queue's
  four blocks, step 8's people and sentence, the simulation's structure,
  answers, checks and reviews). LibreOffice: wizard_queue (four beds,
  first-year moves, an event) matches PExEasy patient by patient (2.4e-14)
  and wizard_queue_dsarun's reruns match pex_run_dsa() (3.4e-15). Found:
  each seize() is a request for one more unit (WARDEN's design, which the
  macro ports), so the builder asks once; a move drawn again while waiting
  had put people in the line twice (169 longest against 194 joined, after;
  214 against 194, before).
- Found, for the testing pass (written but not run, D157):
  test-pex_sim_step_f.R, "a saved run is plain data and a damaged file is
  refused", greps the saved file for "function", which the model's own
  functions table (item 99) now writes; test-pex_io_f.R, "the R script runs
  the PSA of every scenario and subgroup and a DCEA", expects the DCEA's
  line without the `patients = 1000` the script now writes.
  test-pex_app_wizard_f.R (the whole file run: 103 tests, 4 failing, the
  same on main): ".pex_wizard_review asks about answers that are allowed
  but unusual", "the reviews ask about unusual events, in the order of the
  steps", "the reviews take both years of the moves that differ in the
  first year" and "the reviews ask about years that change nothing and
  count events while effects last" each get one review prompt more than
  they expect.

### Round 8: fitted curves with each person's covariates in the builder (L42 option (a))

The owner's answer of 31 December 2026 ("2a"): L42 now, before the testing
pass. The builder's simulations take no fitted curves yet (every move is a
yearly number), so curves come first, then each person's covariates.

- Design: a move of step 4 may be a fitted curve instead of a yearly
  number: its distribution, its parameters (in years, from the time the
  person arrived in the state, or from the start for the first state) and
  the coefficients of covariates on its location parameter, as flexsurv
  reports them (the scale of the Weibull and log-logistic curves, the rate
  of the exponential, Weibull PH and Gompertz curves, the mean of the log
  of a lognormal curve): each person's age when the curve starts, and
  whether they have each characteristic of step 3. Each person's curve is
  then their own (not the curve at the average person, L42), the strategy's
  hazard ratios of step 5 multiply its hazard (exactly, with S(t)^hr), with
  their years and fading, and a characteristic gained (L47, D390) changes
  the curve from then on, each person keeping their luck.
- The draws, exactly: each move from one number of an exponential
  distribution of rate 1 (the cumulative hazard at which it happens, as the
  builder's rates already do), by two simulation functions in the manner of
  qpiecewise() and hpiecewise(): qcurve(), the time at which a curve's
  cumulative hazard, times a hazard ratio that lasts some years and then
  falls evenly to 1, reaches the number; hcurve(), that cumulative hazard
  between two times. Closed forms where they exist (the exponential,
  Weibull and Gompertz curves' integrals); elsewhere a fixed rule of
  integration; the time in a fading effect by bisection, the same in R and
  the macro.
- Batches: 8a qcurve() and hcurve() in R and the live workbook's macro (six
  families: exponential, Weibull, Weibull PH, Gompertz, log-logistic,
  lognormal); 8b the builder's curves, covariates, effects and gains; 8c a
  curve fitted on the Fit page fills a move's boxes, with the parameters
  named as pex_add_survival_fit() names them, so that adding the fit after
  Create brings its joint uncertainty; 8d other families, on the owner's
  answer (gamma and generalised gamma need R's gamma functions in the
  macro; splines, cure models, the generalised F, poly-Weibull and
  fractional polynomials need inversion by search).
- 8a, result (31 December 2026): qcurve() and hcurve() in
  R/pex_des_curve_f.R, in the formulas' whitelist (a signed like a Gompertz
  shape), the app's help and the macro (PexQcurve, PexHcurve, each step in
  R's order). Each family's qcurve() is its quantile to 1e-13; with ratios
  that last and fade, against integrate() and uniroot() by parts, to 1e-15
  in a first check (1e-9 in the test); hcurve() gives the number back to
  1e-15. The bisection stops when its midpoint is an end, which gives the
  numbers of 100 halvings (lognormal in LibreOffice: 133 seconds for 120
  people before, 72 after). LibreOffice: a simulation per family (each
  person's own curve by age, a ratio that lasts 3 years and fades over 2, a
  gain at year 2 drawn again by hcurve() and qcurve()) matches PExEasy
  patient by patient (5.0e-15 or better). Tests run once:
  test-pex_des_curve_f.R (94), the macro's translation (2), the help (2).
- 8b, result (31 December 2026, D399): step 4 of a simulation takes moves
  given by fitted curves (a section that opens on a click), read by the
  answers, checked in steps 4 and 5, drawn by qcurve() on arriving with each
  strategy's ratio (lasting, fading) and drawn again at a gain by hcurve()
  and qcurve(); the parameters named as a fit's and kept out of the
  ranges; step 8's prompt on a characteristic that changes nothing counts
  the curves' coefficients. An exponential curve with a coefficient equals
  the yearly number with that hazard ratio to 3e-16 (patients' life years
  to 5e-15); one age: the coefficient of age equals the scale at that age.
  LibreOffice: wizard_curves (1.0e-14) and its one-way reruns (1.3e-15).
  Tests run once: the builder's new blocks (51 with their neighbours). The
  moves table keeps its columns, so its test is unchanged.
- 8c, result (31 December 2026, D399): Fill from the Fit page in step 4's
  curves section (the Fit page's server gives its chosen curve to the
  builder's). Each family's parameters in months, converted, give the
  fit's survival at the same times in years to 1e-12; a fit in months and
  the same data fitted in years give the same boxes; refusals in plain
  words. Tests run once: the two new blocks with the dialogue's (45).
- 8d, the owner's answer of 31 December 2026 on L48 ("option C"): the
  builder and qcurve()/hcurve() take every other curve the Fit page fits:
  the gamma and generalised gamma, the generalised F, splines (hazard, odds
  and normal scales), the poly-Weibull and mixture cure models, in R and
  the live workbook (its gamma and beta functions), their times found by
  numerical search where no closed form exists.
- 8d, result (31 December 2026, D400): qcurve() and hcurve() take the gamma,
  generalised gamma, generalised F, poly-Weibull and splines (hazard, odds,
  normal), with mixture and non-mixture cure fractions; times with no closed
  form by bisection on log time. The macro: log Gamma, the gamma and beta
  distribution functions (within about 4e-13 of R's), the spline basis, the
  generalised gamma and F, the search and cure fractions. The builder: a
  third and fourth parameter, a spline's gammas and knots, a share cured
  and its kind, covariates on each family's location (none on the
  poly-Weibull); Fill from the Fit page for every family and cure model.
  Checks: survival at each new family's time is 1 - u to 2e-16; hcurve()
  inverse to 1e-12; in the builder, a spline with no inner knots equals the
  Weibull PH curve and a generalised gamma with Q = 1 the Weibull curve to
  1e-10; each family from months gives the fit's survival in years to
  1e-12. LibreOffice: a simulation per new family (gamma, generalised gamma
  with Q of each sign, generalised F, poly-Weibull, three splines) and with
  a mixture and a non-mixture cure fraction, each person's own curve by age
  with a fading ratio and a gain, match PExEasy patient by patient (4.4e-15
  to 1.8e-14); so does a builder model with a generalised gamma by age and
  a characteristic gained and a cured spline by the age on arrival
  (1.9e-14); on the macro's new code, the six curves of 8a (5.0e-15 or
  better) and the builder's case of 8b and its one-way reruns pass again.
  Tests run once: test-pex_des_curve_f.R (130), the builder's
  curve blocks (158), the whole builder file (114 tests, the 4 failing as
  on main), the help.
- Found: R runs a script by reading it as it goes, so an edit of
  tools/check_xlsx_live.R during a run gives a parse error after its
  results (round 7's suite and 8d's first batch); the results stand, as
  every case ran before it. The checker is not edited during a run.
- Tests: each family's qcurve() against its quantile function (no effect),
  against numerical integration and uniroot() (effects that last and fade),
  hcurve() and qcurve() inverse to each other; the macro's against R's in
  LibreOffice; the builder's curves: with covariates at their means the
  curve is the fit's at the average person, each person's own otherwise;
  a hazard ratio of 1 changes nothing; a gain keeps each person's luck.

### Round 9: the EQ-5D-3L to 5L mapping (L39)

The owner's answer of 31 December 2026 ("Build"): now, before the testing
pass, if its licence allows.

- Found: NICE's interim methods statement of 27 August 2026 (PMG51) asks,
  where only EQ-5D-3L data exist, for the NICE DSU's mapping (Hernández
  Alava, Pudney and Wailoo 2023), whose April 2026 release maps to the UK
  EQ-5D-5L value set of Rowen et al. (2026). The DSU's R commands carry two
  lookup tables (EQ5Dmap_table3.csv, 3L to 5L, 2430 rows; EQ5Dmap_table5.csv,
  5L to 3L, 31250 rows): each health state, age band (16 to 34, 35 to 44, 45
  to 54, 55 to 64, 65 to 100) and sex, with the state's value on its own
  version's set (_U3UK, _U5UK) and its expected value on the other's
  (_EUUKcopula), for 24 countries. A mean value maps to the weighted mean of
  the other version's values over the states of its age band and sex, an
  Epanechnikov weight in the distance of each state's value from the mean,
  the bandwidth 0.1 above 0.6 and 0.4 otherwise (the DSU's default). No
  licence is stated (the page asks only for a citation; the files hold no
  terms); eq5dsuite (GPL) and eq5d (MIT) ship the tables unchanged with
  that citation. Whether PExEasy may ship them goes to the owner (L49).
- Design: pex_eq5d_map(x, age, sex, from = "3L", table, country = "UK",
  bwidth = NULL): profiles (five digits, or five columns) or, with bwidth,
  mean values; age in years from 16 to 100 and sex for each; table the path
  of the DSU's CSV or a data frame read from it (either column names, as
  read.csv() gives them or not); the DSU's own rounding of the states'
  values to 10 places; refusals in plain words, and where to download the
  table where none is given.
- Tests: a small table in the DSU's form: profiles looked up by age band and
  sex, mean values against the Epanechnikov weights by hand, the default
  bandwidth, refusals; the real table checked against an independent
  computation of the DSU's method.
- Done (D401): pex_eq5d_map() and the app's EQ-5D tool (the DSU's table
  given as a file; states or a mean value). On the DSU's own table: its UK
  3L and 5L values equal pex_eq5d()'s "uk_3l" and "uk_5l" (2.2e-16); all
  2430 and 31250 states map to the table's values exactly; mean values equal
  an independent writing of the DSU's method exactly (its test file's cases
  and 1510 means of every band and sex). Tests: test-pex_utility_norms_f.R
  (the mapping) and test-pex_app_f.R (the tool), run once. Changed tests:
  none.
- The owner's choice L49 (a), "2a" (31 December 2026), before the merge:
  the UK's columns of the DSU's two tables shipped, unchanged
  (inst/pexeasy/eq5d_map_uk.rds, tools/build_eq5d_map.R, inst/COPYRIGHTS),
  the default of `table`; the app maps from them, so its upload and the
  larger upload limit went again. The DSU's own R function, run on its test
  file and 240 random cases, gives PExEasy's results exactly. This round's
  own new tests, not yet on main, were rewritten for the built-in tables.

### Round 10: interactive value dossiers (item 256)

The owner's ask of 31 December 2026: item 256 now, after round 9, before
the testing pass; its form option (a), "1a with reason upfront for so": one
web page file without scripts, as the report, the reason for that given up
front.

- Design. A model section `dossier`, saved with the model as the Present
  page is (items 218, 238, 239): a row per part, in order, with `part`,
  `name` and `text`. Parts: summary (key messages), disease (the disease
  and its burden), technology, evidence (clinical evidence), model (the
  economic model), results, uncertainty, budget (budget impact), references,
  custom (a heading of one's own, in `name`) and input (a parameter, in
  `name`, and its values, in `text`, whose results are switched by buttons in
  the results part). `name` replaces a part's heading. The modeller writes
  `text` in a light markup: a blank line between paragraphs, "- " for list
  items, "### " for a subheading, rows between "|" for a table, web
  addresses (https:// or http://) as links, **bold** and *italic*;
  everything escaped first. Without rows: the parts the model fills.
- pex_dossier(model, file, dsa, scenarios, psa, wtp, link, title): one page,
  with the report's Content-Security-Policy (nothing runs, nothing loads):
  the title, the date and PExEasy's version; "About this page" up front, the
  reason it has no scripts (it opens in any browser, offline, and is safe to
  send, as nothing in it can run or load anything; its results are written
  from the model; the results for other inputs were computed in advance;
  the modeller's link to re-run the model, if given); the contents; each
  part open, closing on a click (details and summary). Parts the model
  fills, after the modeller's text: summary, the base case's sentence;
  technology, the strategies; model, the key points, the states and the
  inputs; results, the base case and the switch of inputs; uncertainty, the
  analyses given; budget, the budget impact where the model has one. The
  switch: one row of buttons per input (radio buttons and labels, HTML
  alone), each combination's results (pex_precompute()) shown by CSS
  :checked rules, at most 3 inputs and 200 combinations, for the model
  types pex_precompute() takes; the base case's value chosen at first.
- The model section: its template, reader, checks (warnings, as the page
  changes no result), the file's sections, the changes' names, the
  sections that change no result (results, validate, seals), pex_model()'s
  argument, the app's grid.
- The app: a panel "Dossier" beside "Present page": the grid, the markup and
  the reason, and a button that downloads the dossier with the analyses
  that have run (as the slides).
- Tests: the page (no script, the policy, the note up front, the contents,
  the parts), the markup (escaping, lists, tables, links of http(s) only,
  bold and italic), the switch (its buttons and rules; each panel's numbers
  equal pex_precompute()'s), the checks of the rows, the file round trip,
  the app's download.
- Done (D402): pex_dossier() in R/pex_dossier_f.R; the section `dossier`
  in the model's template, reader, file, checks (both kinds of model),
  changes, seals and the sections that change no result; the app's grid on
  page 8 and the card on Save and export. Found while testing: input rows
  without a results part had nowhere to show (now a warning); the
  simulations' checks did not run the dossier's (now they do); the
  analyses' headings went down two levels instead of one (fixed). Tests:
  test-pex_dossier_f.R (43 expectations) and the app's download test, run
  once; the test files the section touches run once: changes, io, model,
  results_io, seal and report. Changed tests: none. The dossier's column
  `text` got its label in the changes, which the test of labels asks of
  every section. Failures found there that main has too, from tests written
  but not run (D157), for the testing pass: the labels of seven other
  sections (strategies, expected, tables, resources, nodes, present,
  sealed); the JSON's order of correlations and samples; the R script's
  DCEA line; pex_analysis_settings()'s names; the calibration targets'
  column n; the list of distributions in pex_validate(); two warnings of
  Dirichlet groups; the results encoder's attributes; the report's
  resources in a model that is not constrained (now refused, D392).

### T30: the survey's recount

The 43 features still No or Partial after the updates of 27 December,
rated again by the brief (dev/surveys/tools-survey-2/pexeasy-brief.md)
against everything built since: K30 (a model translated into a working
spreadsheet) Yes, the live workbook; K33 (interactive value dossiers) Yes,
pex_dossier(); K14 (simulation statistics as worksheet functions) Partial,
the live workbook's PSA by Excel's own formulas; D19 still Partial and L33
still No, their notes no longer saying the live workbook is planned. E36's
evidence named pex_plot_survival_psa(), which is not a function: now
pex_psa_curves() and pex_plot_psa_curves(). The counts: 434 Yes, 18
Partial, 23 No, 1 out of scope (432, 18, 25 before). results.md changed
by hand in its section on PExEasy alone: build.py report would write the
survey's sources' US spellings back over the UK ones (D382).

### Rounds 11 to 20: twelve of the survey's missing features (L50)

The owner's answer of 31 December 2026: the six Claude advised building
now and the six it would have left until users ask, before the testing
pass. Round 11, D19 (D403): a model section `cell_links` (parameter,
field, cell), pex_update_from_xlsx() reading the cells in base R (names
defined in the workbook, quoted sheets, formulas' kept values; every
problem at once), the checks' warnings, the app's panel on the Parameters
page. The workbook reader's opening and cell parsing taken out of
.pex_xlsx_read() and .pex_xlsx_table() for it; the import's tests and the
live workbook's read-back tests pass unchanged. Tests:
test-pex_cells_f.R (20 expectations, workbooks made with .pex_zip_raw())
and the app's update test, run once. Changed tests: none.
Round 12, M14 (D404): pex_simulation_step(at =, when =), one event at a
time with a test after each; results as pex_run()'s; the app's row of the
card Run step by step. Tests: test-pex_sim_step_f.R (15 expectations) and
the app's breakpoint test, run once. Found there, for the testing pass:
the test of the website's workflow expects no pull_request trigger, which
main's required check (D379) now needs. Changed tests: none.
Round 13, M29 (D405): pex_merge() row by row by pex_changes()'s keys,
conflicts listed with mine kept; the card Merge two edited copies on Save
and export. Tests: test-pex_merge_f.R (14 expectations) and the app's merge
test, run once. Changed tests: none.
Round 14, K14, L52 and H37 (D406): the live PSA's intervals by PERCENTILE()
(checked in LibreOffice on hiv_runs, ssd_sim_runs and sick_sicker_runs,
every formula cell); memory in pex_profile(); pex_run_psa(draws =). Tests:
test-pex_xlsx_live_runs_f.R, test-pex_profile_f.R and the new
test-pex_psa_f.R, run once. Changed tests: none.
Round 15, C31 (D407): resources of kind batches and the action join, in
the engine and the live workbook's macro; batch_sim added to
tools/check_xlsx_live.R and passing in LibreOffice with wizard_queue and
clinic_sim. Tests: test-pex_des_f.R (8 expectations), run once. Changed
tests: none.
Round 16, C41, plan: a resource kind "stock", a continuous level the
strategy's patients share (a tank, a waiting list, a budget), fed by an
inflow and drained by an outflow in proportion to it, dx/dt = a - b x:
its `expression` the level at the start, its `schedule` "a; b" (blank: no
flow). stock_level(s) gives the level now (any formula); in reactions,
stock_add(s, amount) adds to it and stock_flow(s, a, b) changes its flow
from now; time_to_stock(s, level) gives the years until the flow alone
takes it to the level (Inf if never), for an event. Exact: x(t) = e + (x0 -
e) exp(-b t) with e = a / b, or x0 + a t when b = 0, so R and the live
workbook's macro agree to rounding. On one clock (constrained). A rate that
is a general formula of the level stays out (the patients' own continuous
values keep their linear, exponential and logistic laws).
Round 16 done (D408): the stock as planned, its calls kept on the
analysis's clock in .pex_des_since_arrival() (found when the first run
showed no flow between arrivals: the time since arrival had been passed);
stock_sim in tools/check_xlsx_live.R passing in LibreOffice with batch_sim
and clinic_sim. Tests: test-pex_continuous_f.R (43 expectations), run once.
Changed tests: none.

Round 17, C38, plan: patients who move during a run. Their place is an
item (a place's number); a reaction schedules their arrival at another
place at now plus the travel time, read from a table of the model with two
keys (from, to) by lookup(travel, from, to), as formulas already can in R.
pex_travel_table() turns a matrix of pex_travel_times() (roads or straight
lines) into that table's rows, places numbered in its order; an example
simulation of patients transferred from clinics to hospitals by road. The
live workbook's macro reads no tables in simulation formulas yet (tables
are read by the calculations only): lookup() and lookup_linear() with or
without a second key go into the macro, the model's tables written into it
as arrays, so that this and other simulations that read tables run there.
Round 17 done (D409): as planned; tables also reach draw functions'
arguments; the macro reads the tables from the sheet Live tables
(PexLoadTables, PexLookup), transfers_sim passing in LibreOffice with
ssd_sim_tables, scotcvd_sim_arrival, ipd_sim_drawn, ssd_sim_shared,
beds_sim_plan, carers_sim_groups and wizard_queue; the app's Access to care
puts the facilities' times into table travel. Tests: test-pex_spatial_f.R,
test-pex_des_f.R and test-pex_app_f.R, run once. Changed tests: none.

Round 18, L13, plan: submodels drawn inside one another. (a) A tree's
linked subtrees opened level by level: pex_diagram_svg(open = Inf), 0
drawing each linked node closed (a circle with an arrow, its template named
in the hover), k opening k levels of links (.pex_tree_expand(levels = k));
the app's tree card chooses the levels, and its collapse choices include
the copied nodes. (b) A tree in front of a Markov model as one picture:
pex_tree_front() keeps the tree as joined in a section `front` (strategy,
node, parent, probability, state, description), which changes no result;
pex_diagram_svg(front = TRUE) draws the tree, its end nodes into a column
of the Markov model's states, and the states' transitions as arcs beside
the column. (c) The app's Markov diagram card draws it when the model has
one, and a card puts a saved tree in front: the tree's file, each end
node's state, and Join.
Round 18 done (D410): as planned, with a fix to .pex_tree_expand() found
while opening links a level at a time (each pass now copies the tree as it
stood at its start, so a template holding a link opened earlier in the pass
is no longer refused). Tests: test-pex_tree_f.R, test-pex_nested_f.R and
test-pex_app_f.R (26 expectations), run once. Changed tests: none.

Round 19, A18, plan: number ranges and shared rows in network tables. A
row of probabilities or values names a parent's states as now ("A = x",
"*" or left out for every state), or several of them ("Severity =
mild|moderate"), or, for a parent whose states are all numbers, a range
("Age >= 65", "Age < 40", "Age = 40..64"), so that each probability is
written once, as in an algebraic decision diagram. Of the rows that hold
for the parents' states, those naming the most parents win, and of those
the row covering the fewest combinations, so that a row can make an
exception to a wider one; two rows still tied are refused as now. In
.pex_net_resolve(), which the live workbook uses too (its tables follow);
evidence, restrictions and noisy nodes keep single states. The app's
network page says how to write them; a case for tools/check_xlsx_live.R.
Round 19 done (D411): as planned; net_ranges passing in LibreOffice with
net_variant and net_diagnosis. Tests: test-pex_network_f.R (8 new
expectations), run once. Changed tests: none.

Round 20, F08, plan: reinforcement learning on simulations. A formula
function decide(state, options, default = 1) for a simulation's items and
reactions: the option, 1 to options, chosen at a decision point for the
patient's observed state (a whole number its formula works out, such as
1 + (age >= 65) + 2 * progressed); in pex_run() and every analysis it gives
the default (the live workbook's macro too). pex_rl() on a simulation
learns each strategy's choices by Monte Carlo control: patients simulated
in batches (each a base-case run with its own seed), each decision taken at
random with the chance explore (falling from the first value to the
second) and otherwise the option with the best mean net benefit so far in
its strategy and state, ties to the default; each decision's return is the
patient's net benefit, wtp x QALYs - costs (discounted), whose part before
the decision no option changes. Exploration uses numbers of its own, so the
simulation's random numbers are an ordinary run's. The learned policy is
then checked against simulated outcomes: a fresh run of `check` patients
under it and under each option always taken, all with the same random
numbers. Result: the policy (strategy, state, option, decisions met, each
option's mean), the check, the learning curve, and the policy as table rows
for lookup() in place of decide().
Round 20 done (D412): as planned, and the check also corrects: with
patient-level net benefit so noisy, each state's other options are tried
with the check's patients and random numbers, and one with a paired gain
above twice its standard error replaces the learned option. decide_sim in
tools/check_xlsx_live.R passing in LibreOffice. Tests: test-pex_rl_sim_f.R
(17 expectations), test-pex_app_f.R (2), the builder in helper-pex.R, run
once. Changed tests: none.

Round 21, L8, plan and done (D413): the owner, 1 January 2027, everything
that can be done before the testing pass. Simulations take discount_after
and the later rates: PExEasy's .pex_disc_*() in R/pex_des_discount_f.R
(the factor's logarithm, its integral, the cycles' sums by periods), called
by the engine's outputs (engine_helper_f.R, in inst/COPYRIGHTS) when the
model has steps; the results by year split by the same factors; the checks
no longer refuse them; the presets give them; the app shows them; the live
workbook has the later rates as cells and the macro follows R. Checked:
the hand model (ongoing, instant, cycles with the engine's payment at
death, QALYs), one rate's results with equal later rates (1e-12), the
yearly sums; ssd_sim_steps, ssd_sim_steps_months, ssd_sim_cycles_steps,
thr_sim_backward_steps and ssd_sim_scen_steps pass in LibreOffice, with
seven earlier cases. Tests: test-pex_des_discount_f.R (18 expectations),
run once. Changed tests: test-pex_engine_f.R's "discount rates that change
after some years" (a simulation is now accepted, D413).

Round 22, L39, plan and done (D414): India's EQ-5D-5L set first, then each
country's set of additive form, from the eq5d package's table (version
0.17.1, MIT) by tools/build_eq5d_sets.R into R/pex_eq5d_sets_f.R, as India's
paper is closed; pex_eq5d_value_sets() lists them; the app offers them.
Checked against 273 published values (one rounding tie), PExEasy's own UK
and England sets, and India's paper. Tests: test-pex_utility_norms_f.R (8
expectations) and test-pex_app_f.R (2), run once. Changed tests: none.

Round 23, L15, L17 and L18, plan and done (D415): pex_km_tail() with an
average as its tail (fit all or after; the fit page too), after a fix to
pex_average_curves() (groups from a column named group only); pex_enbs()
with log-normal study costs; rpoisgamma()'s count, time observed and
repetitions checked. Tests: test-pex_fit_survival_tools_f.R (6),
test-pex_evsi_f.R (7) and test-pex_des_f.R (3), run once; the existing
average tests (16) and the draws' tests (41) pass. Changed tests: none.

Round 24, release readiness, done: T24 (Cloudflare counts visits, D161)
and T25 (GitHub lists the repository as no fork) found done; T26 drafted
(dev/reports/nice-dsu.md), with the mails of T22; T21's steps with the rest
of the owner's steps at the release (dev/release-steps.md); the paper's
draft (dev/paper/, the Journal of Open Source Software's form, references
only from the validation article and the citation file); the survey's
updates file and results with the twelve features of rounds 11 to 20 (446
Yes, 7 Partial, 22 No, 1 out of scope); T7's tests left for the testing
pass, as it is one of its tasks. No code changed.

Round 25, done (1 January 2027), found when the owner asked which calls need
them, all under their word of that day ("do them"): (a) every other EQ-5D
value set of the eq5d package's tables (D416): the 5L sets of Canada,
Singapore and South Korea and three other versions, the 3L sets of 31
countries by time trade-off and 11 by a visual analogue scale, 95 in all; a
value set's optional start, further terms, multiplicative form and fixed
states; checked against 540 published values (539 match, D414's rounding
tie) and a separate scoring of every state (4e-16); (b) the EVPPI across
thresholds (D246 (2)) in the app's EVPPI card, the report and the methods
(`evppi_curve`, checked to be of the PSA); (c) stale records: D114 to D116
no longer open (answered, D143; corrected, D170 to D172), the points of
D235, D241, D246, D247, D249 and D253 that later work changed, and
dev/calls.md's table of D234 to D253's points for the review (T13). Tests:
the value sets (87 expectations in the file), the EQ-5D tool, the report,
the methods and the EVPPI card pass; three older tests of the report and
methods fail on main too, for the testing pass: two give resources to a
model that is not constrained, refused since D392 ("the report lists the
resources the patients share...", "the methods describe the resources the
patients share"), and "pex_methods writes the methods of the HIV model in
Markdown" expects 11 headings where there are 12.

The testing pass, step 1 (1 January 2027, D417): every test in two
locales, each file in its own R process against the installed package.
The first run, in the UTF-8 locale: 133 files, 2,071 blocks, 15,180
expectations; 159 failed and 28 blocks with errors, in 27 files. Thirteen
faults in the code fixed (D417 lists them): simulations' discount rate on a
clock in years, the draws' check of a run's first patient (rbeta()'s
algorithm and rgamma()'s scale), pick_value() in scripts,
pex_add_life_table(), the risk profiles' legend, pex_changes()' labels,
the fits' columns and message, results kept with a function, the guided
builder's review of competing moves, pex_forecast()'s smoothing warning,
the app's accordion ids, the help of tp_fp() and surv_fp(), and the new
model's template. Every example's base case before and after: the 14
cohort models and trees identical, the 21 simulations identical or within
1.6e-15 of their results before (the discount rate). The other failures were tests that recorded decisions
had changed, or the tests' own mistakes from before their first run, each
listed below. Found for the code review (step 5): the report's and
methods' words for resources in a model that is not constrained are
unreachable since D392. The second run: all files passed in both locales,
once the eight (UTF-8) and four (C) files fixed after it had run again.

The testing pass, step 2 (1 January 2027, D417): R CMD check by the
workflows on Linux (R release, R-devel, R 4.5), Windows and macOS. The
tests passed on Linux release, R 4.5 and Windows (15,341 and 15,323
expectations); each system gave three warnings (twelve arguments without
help, a link made of brackets, tests naming packages not listed) and a note
(object.size(), cover_threshold(), two local functions named one), and
R-devel a note on native routines; macOS had six failures and R-devel two,
six faults in all (D417 lists them), all fixed. Here: R CMD check without
the tests gives one note, the installed size (libraries not stripped); the
changed test files pass. The cross-check stopped at the beds model not
constrained (D392); it compares the article's run with a bed for each
patient, whose numbers are identical.

## Changed tests (for the user's later review)

Tests changed under the standing permission of 24 December 2026 (a
recorded decision changes the expected result, or a rename or wording;
never to make broken code pass), and under D143's answers for D37 and
D142, which allowed these tests to change.

The testing pass, step 1 (1 January 2027, D417): a recorded decision changed
the expected result, or the test's own mistake from before its first run
(what it checks unchanged):

- test-pex_des_f.R, "built-in names become WARDEN's": the patient is pat_i
  (D324), not i.
- test-pex_des_f.R, "the web version stops at the simulation engine, naming no
  package": the message since simulations run in the browser once the engine
  is installed (D181), still naming no other package.
- test-pex_des_f.R, "flexsurv's quantiles can be used in simulation formulas
  and are flexsurv's": the engine's own qllogis() and the other curves (D180),
  no flexsurv:: prefix; the values still flexsurv's.
- test-pex_des_f.R, "a simulation's resources and its constrained setting are
  normalised and saved": the resources' columns since (schedule D347, costs
  D355, preempt D371).
- test-pex_des_f.R, "resources need constrained, and draws in reactions or a
  missing release warn": its added resource through the section's columns.
- test-pex_des_f.R, "WARDEN's constrained article is reproduced exactly,
  constrained or not" and "the two beds' life years count from each patient's
  first event": resources in a model that is not constrained are refused
  (D392); the roomy constrained run compared with WARDEN's run that is not
  constrained.
- test-pex_app_grid_f.R, five tests that add a strategy ("strategies grid
  renames...", "a strategy added in the strategies grid...", "values at the
  start grid round trips...", "observed survival grid offers the curves...",
  "strategies and cost categories carry the node values of a tree"): the row
  has the strategies' column excluded (D351).
- test-pex_app_grid_f.R, "the resources grid has its columns...": the
  resources' columns and kinds since (costs D355, preempt D371, batches D407,
  stocks D408).
- test-pex_app_grid_f.R, "the nodes grid offers the saved nodes as parents":
  the nodes' columns link (D354) and kind (D346).
- test-pex_tree_f.R, "a decision tree has its sections, normalised as the
  other tables" and "a decision inside a tree makes one strategy per choice
  (D346)": the added nodes have the columns link (D354) and kind (D346).
- test-pex_tree_f.R, "a linked node takes the branches of its template, kept
  in step": the migraine example's costs are in categories since, so the test
  changes the hospital cost, not a value named cost.
- test-pex_changes_f.R, "pex_compare_versions puts two versions' results side
  by side (D307)": its misspelt setting discount_cost (the test's own mistake,
  which changed nothing and warned) is discount_costs, so the two versions
  differ as the test means.
- test-pex_model_f.R, "pex_analysis_settings stores the app's defaults and
  rejects bad types": the settings added since, general_qalys (D223),
  psa_target_se (item 100) and decimal_mark (D353).
- test-pex_model_f.R, "pex_model keeps calibration targets and parameters and
  drops blank rows": the targets' column n, people observed (D250).
- test-pex_model_f.R, "pex_validate checks the sets of samples and the
  parameters drawn from them": the distributions added since, truncated and
  shifted (D209 and after), in the message.
- test-pex_model_f.R, "Dirichlet groups are checked": the test's own mistake;
  its model keeps 10.9% alive at the end, which the horizon's check (there
  since 11 December) warns of, so the test now looks for no other warning.
- test-pex_survival_fit_f.R, "pex_survival_fit gives the fit's log-likelihood,
  AIC and BIC": the statistics' list with bic_events, which the test checks on
  its own line (D75, 11.44).
- test-pex_survival_fit_f.R, "pex_survival_fit refuses fits and names it
  cannot use" and "... refuses cure models it cannot read": the generalised F
  and its cure model are read since D400, so the unknown distributions are
  flexsurv's gengamma.orig and gengamma.orig_mix.
- test-pex_calibrate_f.R, "pex_calibrate explains what it cannot do" and
  "pex_compare_targets compares the base case with the model's targets":
  simulations are calibrated since D326, to the states their patients are in,
  so a simulation asks for its state item and a simulation without targets
  compares none; the targets' column n (D250).
- test-pex_engine_f.R, "the risk of death is at least the general population's
  (D225)": two of the test's own mistakes, from before it first ran: it
  compared a share that keeps its column name with a bare number, and its
  model in yearly rates kept Dead to Dead at 1, which D186 (the day before)
  had made C; the values are unchanged.
- test-pex_hybrid_f.R, "a cohort model hands its survivors to a simulation",
  and test-pex_multistate_f.R, "Aalen-Johansen estimates check a multi-state
  model (item 169)": the tests' own mistakes, comparisons that differed only
  in names or dimensions (a share that kept its column's name, a tapply()
  result that kept its dimension, row sums that kept row names); the values
  are unchanged.
- test-pex_io_f.R, "sets of samples survive JSON, links and the R script, and
  older files open": the sections added since (constraints D351, expected
  results D353) come between the correlations and the samples, so the test
  checks their order, not that they are next to each other.
- test-pex_io_f.R, "the R script runs the PSA of every scenario and subgroup
  and a DCEA": the script's DCEA line gives the patients treated when the
  model has no population (D353).
- test-pex_report_f.R, "the report lists the resources the patients share and
  whether they are constrained", test-pex_methods_f.R, "the methods describe
  the resources the patients share", and test-pex_des_resources_f.R, "a
  resource's units change at set times without taking units in use (D347)":
  resources in a model that is not constrained are refused (D392), so their
  last runs expect the refusal.
- test-pex_methods_f.R, "pex_methods writes the methods of the HIV model in
  Markdown": the methods end with the CHEERS 2022 checklist before the
  software (D189).
- test-pex_survival_tools_f.R, "pex_multistate_data and pex_pfs_os_data
  reshape both ways (item 162)": the test's own mistake; by the function's
  documented rules (unchanged since the test was written) its four people give
  9 rows and 4 events (3, 2, 2 and 2 rows; 2, 1, 0 and 1 events), not 7 and 3.
- test-pex_formula_time_f.R, "a formula's PSA interval and the curves' come
  from the samples (item 118)": the test's own mistake; the formula's values
  and the PSA curves both start at time 0 (as the function did when the test
  was written), so the curve is not shifted by a cycle.
- test-pex_xlsx_sim_f.R, "qcurve() and hcurve() reach the macro with R's
  defaults (L42)": the macro's curve functions take the parameters of D400's
  curves (c, d, cure, mixture) since, at their defaults.
- test-pex_analysis_f.R, "Archimedean and t copulas, shifted distributions,
  the generator (items 227, 230, 232)": the test's own mistake; its tolerance
  for the t copula's Kendall's tau was under three standard errors of 4,000
  samples, and seed 1 gives 0.435 (seeds 1 to 8: 0.404 to 0.435, mean 0.415;
  20,000 samples 0.412; the expected 0.410), so the tolerance is about four
  standard errors, as the cross-check takes (D151).
- test-pex_sd_f.R, "a stock that empties at a constant rate matches its closed
  form": the test's own mistake, noted in dev/STATUS.md since stage 4c; its
  tolerance of 1e-8 was below the Runge-Kutta solver's error at its step (5e-8
  here), now 1e-6.
- test-pex_sim_step_f.R, "a saved run is plain data and a damaged file is
  refused": the test's own mistake; its search for the words function and
  environment matched the model's section "functions" (text formulas, item 99,
  older than the test), so the search leaves that section's name aside; a
  saved run holds no R function or environment.
- test-pex_fit_survival_f.R, "pex_fit_survival refuses unknown spline curves
  and spline curves with a cure model": pex_fit_survival() fits the
  generalised F and the poly-Weibull since D400, which its message names.
- test-pex_app_guided_f.R, "the expert-only elements are the listed options
  and hold their inputs": the expert option cycle_after, cycles whose length
  changes (D353).
- test-pex_data_tools_f.R, "pex_forecast() projects past years (item 193)" and
  "pex_forecast() smooths and fits ARIMA models (item 229)": the tests' own
  mistakes; each put a diff() and the forecasts, one value apart in length, in
  one condition, which R recycled with a warning; the conditions are checked
  apart.
- test-pex_spatial_f.R, "site choice by swaps finds the best set on a large
  problem": the test's own mistake; its 24 sites give 10,626 sets of 4, which
  are all tried (the limit is 20,000, set with the test), so the swaps never
  ran; 28 sites (20,475 sets) run them, and they find the best set.
- test-pex_app_f.R, "the website's workflow checks the built app in Chromium
  before it publishes from main, and in three engines only when asked (D157)":
  every pull request into main runs the website's check since D379 (T7 named
  this test).
- test-pex_app_f.R, "the System dynamics page runs a model and its PSA (item
  145)": the test's own mistake; it read result(), which is the page's own
  (.pex_sd_server(), written with the test), so it now reads the page's
  summary table, which shows the same costs.
- test-pex_app_f.R, "the tree page makes a strategy of each choice at a
  decision node (D346)" and "server applies edits of a tree's nodes,
  probabilities and values": the added nodes have the columns link (D354) and
  kind (D346).
- test-pex_des_f.R, "the first patient's draws stop at parameters that are not
  one number for each draw": the check's function takes exactly the arguments
  given, without the draw's defaults (D417).
- test-pex_survival_fit_f.R, "pex_km_tail follows the Kaplan-Meier curve up to
  a time and the fitted curve after it": the Kaplan-Meier table has the
  tables' second key (D393, D417).
- test-pex_tree_f.R, "a linked node takes the branches of its template, kept
  in step", again: the hospital cost has a row for each strategy, so the local
  value is the first strategy's.
- test-pex_app_f.R, "the page gives each element its own id and the server
  makes each output once": the page's HTML by as.character(), the same text as
  htmltools' renderTags(), so the tests name no package the DESCRIPTION does
  not list (R CMD check; step 2, D417).
- test-pex_fit_survival_f.R, "pex_fit_survival fits relative survival as
  flexsurv's bhazard (D302)" and "cure fractions take other links and
  covariates as flexsurvcure's (E16)": flexsurvcure's function reached by
  getExportedValue() (R CMD check; step 2).
- test-pex_network_f.R, "learning scores as bnlearn does": bnlearn's
  functions reached by getExportedValue() (R CMD check; step 2).
- test-pex_app_engine_f.R, "the web version offers its engine, and the
  computer when it cannot install it": webR's package looked for by its
  folder, not by requireNamespace() (R CMD check; step 2).
- test-pex_xlsx_f.R, "pex_write_xlsx() writes the inputs, results and analyses
  of a model": the workbook's number compared as the text the file holds, as
  R's as.numeric() does not read 17 digits back exactly on macOS on Apple's
  processors (step 2).
- test-pex_xlsx_live_policy_f.R, "a policy learned by simulation is learned
  again by the macro PEX_RunRL (D384, 10b)": the critical value is R's
  qchisq(0.95, 1), whose last digit differs between systems, not Linux's
  written in (step 2).
- test-pex_xlsx_sim_f.R, "the recording keeps each draw's part, R's states
  before draws and seeds (D396)": puts back every kind of R's generator, which
  R 4.7 makes four (step 2).
- test-pex_app_f.R, "every plot can be downloaded as PNG, SVG or PDF (D257)":
  SVG is tried where .pex_cairo() says cairo graphics load, as the app now
  decides, in place of capabilities("cairo"), which is TRUE on macOS without
  XQuartz; new expectations for the downloads without cairo (step 2).
- test-pex_des_discount_f.R, "discounting by steps is exact and one rate
  throughout is the engine's (D413)": with steps, a rate of 0 passed to
  .pex_disc_ongoing() gives the stepped area, as a first rate of 0 now takes
  the later rates (the engine review, step 5; the undiscounted values never
  pass through it).

Every other EQ-5D value set (1 January 2027, D416; the owner's word of that
day changes the expected result): tests/testthat/test-pex_utility_norms_f.R,
"pex_eq5d() has 42 more countries' EQ-5D-5L value sets, India's first
(D414)", expected 45 built-in sets, now 95, and expected "canada_5l" to be
refused as unknown; it is now a set, so the refusal is checked with
"atlantis_5l".

Rates that change after some years in simulations (1 January 2027, D413;
the owner's ask of that day changes the expected result):
tests/testthat/test-pex_engine_f.R, "rates that change after some years",
expected a simulation with discount_after to be refused ("A simulation
discounts at one rate"); it now expects the simulation accepted and
pex_apply_preset("has") to give it the later rates.

The help of qcurve() and hcurve() (31 December 2026, L48 answered (c), D400; the owner's
choice changes the expected result): tests/testthat/test-pex_app_f.R, "help lists the draws
from fitted curves (L42)", expects the functions' new arguments in their signatures.

The builder's other curves (31 December 2026, L48 answered (c), D400; the owner's choice changes
the expected results), in tests/testthat/test-pex_app_wizard_f.R: "the checks of a move's
fitted curve say what to change (L42)" gave "gamma" as a curve the builder refuses, now "beta",
which it still refuses; "a curve fitted on the Fit page fills a move's boxes in years (L42)"
refused a gamma fit, now refuses a fit with background hazards, as the builder still does;
".pex_wizard_answers reads the moves given by fitted curves (L42)" expects the answers' new
columns (the third and fourth parameters, the cure fraction and kind, a spline's gammas and
knots) beside the five it had.

The gamma curve taken by qcurve() (31 December 2026, L48 answered (c), D400; the owner's choice
changes the expected result): tests/testthat/test-pex_des_curve_f.R, "qcurve() and hcurve()
refuse what is not a curve", gave "gamma" as a family that is refused; it now gives "beta",
which still is.

Resources in a simulation that is not constrained refused (31 December 2026, D392; the owner's
choice changes the expected result): tests/testthat/test-pex_des_f.R, "a model with resources
warns when it is not constrained, draws in reactions or never releases", renamed "resources need
constrained, and draws in reactions or a missing release warn", expects an error where it
expected a warning; "patients share two beds in a
constrained simulation, as worked by hand" ran the model unconstrained and compared it with four
beds: it now expects the refusal and checks the four beds alone (nobody waits);
tests/testthat/test-pex_xlsx_live_sheets_f.R, "a live workbook keeps its inputs for
pex_read_xlsx() and refuses what it cannot write", and tests/testthat/test-pex_xlsx_sim_f.R, "a
simulation's live workbook is an .xlsm with its random numbers and macro", expected the
workbook's message for the unconstrained clinic and now expect PExEasy's refusal, which comes
first.

Streams for patients who share resources (31 December 2026, D396; the owner's choice changes
the expected result): tests/testthat/test-pex_xlsx_sim_f.R, "the Random numbers sheet keeps
where each patient's stream goes on (D384, stage 9a)", expected no streams for clinic_sim, whose
patients share resources and kept the macro's own generator; it now expects beds_sim's patients
on one clock to keep their streams (clinic_sim draws nothing in its events, so it had none to
keep either way).

Poland's threshold (31 December 2026, D395; the check of L37 changes the expected result):
tests/testthat/test-pex_model_f.R, "pex_thresholds lists thresholds by country with sources
(D273)", expected Poland's threshold to be missing and now expects 270,624 PLN, the value of
Statistics Poland's notice of 29 October 2026 that the AOTMiT preset already had.

A general population's table by sex (31 December 2026, D393; the owner's choice changes the
expected result): tests/testthat/test-pex_engine_f.R, "a general population's table with a
second key is refused in plain words", renamed "a general population's table with a second key
asks for the cohort's shares", expects the request for the shares where it expected the
refusal.

A simulation's outcomes compared in their own units (30 December 2026, D387; the decision adds
the outcomes' column `better`): tests/testthat/test-pex_des_f.R, "a simulation model has its
sections and settings", expected the outcomes' columns variable, kind, accrual, description and
perspective; it now expects `better` after them.

The builders' average costs (30 December 2026; wording: the currency before the amount, as in
the results): tests/testthat/test-pex_app_wizard_f.R, ".pex_wizard_review tells what the model implies for
each strategy" and ".pex_wizard_review_sim tells what a simulation implies for each strategy",
expected "average cost 1,234 EUR"; they now expect "average cost EUR 1,234".

The live Excel model, stage 10a (30 December 2026, D384; the decision's stage 10a changes the
expected result: access to care has a live workbook now): tests/testthat/test-pex_xlsx_f.R,
"pex_write_xlsx() writes a policy learned and access to care as numbers (D384)", expected
live = TRUE to be refused for a result of pex_access(); it now expects the live workbook, an
.xlsm for the example's road network.

The live Excel model, stage 8c (30 December 2026, D384; the decision's stage 8c changes the
expected result: the macro runs a simulation's PSA again): tests/testthat/test-pex_xlsx_sim_f.R,
"a simulation's PSA reaches Live PSA as each sample's results", expected no cell psa_run for a
simulation; it now expects psa_run and psa_use, the samples' cells choosing by psa_use, and the
macro PEX_RunPSA with its PexPsaInfo.

The live Excel model, stage 7c (30 December 2026, D384; the decision's stage 7c changes the
expected result: the macro runs linked patients now): tests/testthat/test-pex_xlsx_sim_f.R, "a
simulation's live workbook is an .xlsm with its random numbers and macro", and
tests/testthat/test-pex_xlsx_live_sheets_f.R, "a live workbook keeps its inputs for
pex_read_xlsx() and refuses what it cannot write", expected carers_sim to be refused for its
linked patients; they now expect clinic_sim with constrained off to be refused (resources its
patients do not share), what the macro still refuses. In test-pex_xlsx_sim_f.R, "resources the
patients share reach the macro, run on one clock" no longer expects carers_sim to be refused (the
new test "linked patients reach the macro: their groups, group functions and signals" checks it).

The live Excel model, stage 7b (30 December 2026, D384; the decision's stage 7b changes the
expected result): tests/testthat/test-pex_xlsx_sim_f.R, "resources the patients share reach the
macro, run on one clock" (added in stage 7a): it expected a pre-emptive resource to be refused,
which the macro runs now (that line is gone; the new test "group sessions, units over time and
pre-emption reach the macro" checks it), and the line of a resource's units, which stage 7b
writes to gRSize0 (the units at the start of each strategy), now expects gRSize0.

The live Excel model, stage 7a (30 December 2026, D384, D385; the decision's stage 7a changes
the expected result): tests/testthat/test-pex_xlsx_sim_f.R, "a simulation's live workbook is an
.xlsm with its random numbers and macro": its last line expected beds_sim, which has resources,
to be refused; the macro runs it now, so the line expects carers_sim, which has linked patients
(still refused), to be refused. The same for the line of tests/testthat/test-pex_xlsx_live_sheets_f.R,
"a live workbook keeps its inputs for pex_read_xlsx() and refuses what it cannot write", that
expected beds_sim's refusal.

The live Excel model, stage 6d, third part (29 December 2026, D384; the decision's stage 6d
changes the expected result): tests/testthat/test-pex_xlsx_sim_f.R, "patient data and paste()
reach the macro": patients drawn from the patient data were refused; the macro draws them now,
so the test expects no refusal and the macro's line that draws the patients' rows.

The live Excel model, stage 6d (29 December 2026, D384; the decision's stage 6d changes the
expected result): tests/testthat/test-pex_xlsx_sim_f.R, "formulas become macro code that keeps
R's order and lazy evaluation": its last line expected matrix() to be refused, which stage 6d
translates; it now expects arithmetic on a matrix, which is still refused, to be refused.
tests/testthat/test-pex_xlsx_live_sheets_f.R, "a live workbook keeps its inputs ... and refuses what it
cannot write": markov_sim (outcomes counted backward, matrices) is now written, so the refusal is
checked with beds_sim, a simulation with resources, which the macro still refuses.

The live Excel model, stage 6 (29 December 2026, D384; the decision's
stage 6 changes the expected result):
- test-pex_xlsx_live_sheets_f.R, "a live workbook keeps its inputs for
  pex_read_xlsx() and refuses what it cannot write": simulations are written
  now, so markov_sim's refusal names what the macro does not run yet
  (outcomes counted backward) where it said simulations are not written
  yet. Run and passing.

The live Excel model, stage 5a (29 December 2026, D384; the decision's
stage 5a changes the expected result):
- test-pex_xlsx_live_f.R, "formulas become Excel formulas that keep R's
  precedence and arguments": digamma() has an Excel formula now, so the
  refusal of a function without one is checked on surv_from_tp() outside a
  curve. Run and passing.

The live Excel model, stage 2 (29 December 2026, D384; the decision's
stage 2 changes the expected result):
- test-pex_xlsx_live_sheets_f.R, "a live workbook keeps its inputs for
  pex_read_xlsx() and refuses what it cannot write": the tunnel example
  (sick_sicker_time) is written now, so the refusal is checked on a
  simulation (markov_sim, "is not written yet"). Run and passing.

UK spelling and the credit note (29 December 2026, D382, D383; wording):
- test-pex_app_f.R, "the About card says who made PExEasy": the new credit
  note (D383), run and passing.
- Test names and comments in UK spelling across tests/testthat (D382), with
  the texts the tests match where the messages changed: "Hospitalisation"
  (the migraine example's node, test-pex_tree_f.R, test-pex_app_f.R,
  test-pex_app_grid_f.R), "centred on its value" (test-pex_methods_f.R),
  "generalised gamma" (test-pex_fit_survival_f.R), "a digitiser"
  (test-pex_app_digitize_f.R) and "licence: OGL v3" (test-pex_prices_f.R).
  The tree tests ran: as on main.

Batch 13 (26 December 2026, not run): test-pex_tree_f.R ("a decision tree
has its sections"): the nodes have the columns `link` (linked subtrees,
D346/item 106) and `kind` (summation and label nodes, D361) besides name,
description and parent.

T1, T6 (testing pass, 26 December 2026). Tests written without being run
(D157) and stale since later decisions:
- Parameter rows built in the tests lack the columns `source`, `unit` and
  `confidential` (D234, D262, D277), so `rbind()` fails; each gains
  `source = "", unit = "", confidential = FALSE`: test-pex_analysis_f.R
  (two places), test-pex_changes_f.R, test-pex_des_f.R, test-pex_engine_f.R
  (two), test-pex_model_f.R (two), test-pex_tree_f.R.
- test-pex_analysis_f.R: the refused sampling is "halton", not "sobol"
  (D299 made Sobol points valid); the design refused by pex_evsi() is
  "unknown", not "survival", and the follow-up message is "'followup' is
  only for the designs" (D247 added designs); pex_enbs()'s message is
  matched without its final period, as it now goes on to EVSIs estimated
  elsewhere; `pex_run(low)$results$cost` (no such field) is
  `pex_run(low)$summary$cost`, and likewise for QALYs.
- test-pex_app_f.R ("the parts of the app that need time or states"):
  the calibration targets' grid is shown for every model but a tree, not
  only for models with cycles (D326, calibration of simulations).
- test-pex_des_resources_f.R ("the use of a resource is averaged over
  time"): the hand-built log has a fifth column (0, a patient's change), as
  the log now marks the scheduled changes (D347, T6); the expected numbers
  are unchanged.
- test-pex_app_grid_f.R: the grids gained columns and choices under later
  decisions: cost categories' *perspective* (D278), the scenarios' input
  `discount_steps` (D09, 11.45), the subgroups' `time_horizon` (D220), the
  calibration targets' `n` (D250) and the resources' `schedule` (D347).

11.223 (D339; test-pex_des_f.R, "resource functions, release and
next_event_time() are written for WARDEN's constrained engine"): the
translation writes `seize(beds)` as `.pex_res_seize(beds, "beds")` and a
release as `.pex_res_release(beds, "beds", ...)`, so two expected texts
read so (lines 2760 and 2765, and 2777 for a release without an event).
In the same test, the expectation for `shared_add(count, patient)` reads
`shared_incr(count, pat_i)`: D324 (11.191) writes the patient's number as
`pat_i` and this line was left with `i`, so the test failed since then.
Run once, passes (16 expectations).

11.213 (D335; test-pex_expr_f.R, "plogis() and pnorm() give probabilities
from logits and probits"): formulas now take the d, p and q functions of
ten distributions with all their arguments, so `plogis(b0, 2)`,
`plogis(q = b0)`, `pnorm(b0, lower.tail = FALSE)`, `pnorm(b0, 0, 2)`,
`qlogis(b0)` and `dnorm(b0)` move from refused to accepted; `plogis()` is
still refused, now as missing its argument `q`, and `rnorm(b0)` as not
allowed. The test's title lost "of one value". Run once, passes.

11.191 (rename, item 90; test-pex_des_f.R lines 1159 and 2743): the
translation writes the patient's number as `pat_i`, so the expected text
reads `patient_data[["w"]][pat_i]` and `if (pat_i == 1L)`. Both run once
and pass.

11.188 (rename; test-pex_lay_f.R): the summary's money helper is
`.pex_lay_money()`, as `.pex_money()` was already the analysis's helper,
which the new one had replaced (summary() of results failed). Run once: 8
passed.

11.39 (D37; test-pex_app_grid_f.R):
1. "a blank share is zero, text is missing, and optional numbers refuse
   text" is now "a blank share is zero, and every number cell refuses
   text": "0,5" as a share at start is refused with its message and the
   model unchanged, where it was kept as missing (NA) with a check error.
2. "the grids read numbers as the browser marks them, in decimal notation
   only": a value "0x1A" is refused with its message, where it was kept as
   missing.
3. "parameter grid coerces numbers and keeps blanks as NA": the value made
   missing is now a blank, and "abc" is refused with its message.

11.39 (D142, D179; test-pex_app_wizard_f.R; new helpers `wizard_two_ways()`
and `wizard_competing()` at the top of the file):
4. ".pex_wizard_model builds a Markov model from yearly numbers": Healthy's
   formulas are the competing ones, and Statin's trace uses the competing
   probabilities (Statin's Healthy to Dead is 2.05%, not 2%).
5. "death from other causes doubles every 8 years and comes before the
   disease": the three Healthy formulas of the model with two ways out.
6. "the wizard takes moves back to an earlier state": Sick to Healthy's
   formula.
7. "a Markov model's one-off costs and drops agree with closed forms":
   Statin's yearly share that falls sick.
8. ".pex_wizard_model adds moves that differ in the first year to a Markov
   model": Statin's trace, and the formula and first two shares of `both`.
9. ".pex_wizard_model adds how long effects and yearly costs last to a
   Markov model": the two formulas of Statin's Healthy to Sick.
10. "a Markov model's effects and yearly costs stop after their years": the
   hand trace takes each cycle's hazard ratio.
11. (11.44, D75 answered in D143) "summary sorts the fits by AIC and print
   shows the data and the best fits" (test-pex_fit_survival_f.R): the
   summary's names gain `bic_events`.
12. (11.53, D183) "pex_validate checks the sets of samples and the parameters
   drawn from them" (test-pex_model_f.R): the expected list of distributions
   gains `dirichlet`.
13. (11.56, D186) "the expert-only elements are the listed options and hold
   their inputs" (test-pex_app_guided_f.R): the expected options gain
   `transitions`, whose element holds `set_transitions`.
14. (11.63, D193) "pex_settings returns defaults" or its first block
   (test-pex_model_f.R): the refused correction is "midpoint", where it was
   "simpson", which is now accepted (and checked to be kept).
15. (11.63, D193) the scenario-warnings test (test-pex_model_f.R): the
   unknown correction of a scenario is "midpoint", where it was "simpson".
16. (11.64, D194) the check of an unknown distribution
   (test-pex_model_f.R, "Use one of: ..."): the list gains `pert` after
   `triangular`.
17. (11.64, D194; wording) the methods of the PSA of a scenario
   (test-pex_methods_f.R): "its mode for triangular and PERT distributions",
   where it was "for triangular distributions".
18. 11.66 (D196 adds an analysis setting): test-pex_model_f.R "pex_analysis_settings stores the
    app's defaults and rejects bad types" expects the names to end with `psa_sampling`.
19. 11.68 (new test, corrected before its first commit): test-pex_app_f.R "server runs every
    strategy over each range and shows one parameter" chose c_lami, which has no DSA range in
    the HIV example; it now chooses the analysis's first parameter.
20. 11.78 (D208 adds the correlations' `kind`): test-pex_model_f.R "pex_model keeps
    correlations and drops blank rows" expects `kind = c("normal", "normal")` in the two
    tables it compares (after pex_model() and after pex_set_covariance()).
21. 11.91 (D221 takes a plain data frame as an EVSI estimated elsewhere):
    test-pex_analysis_f.R "pex_enbs explains what it needs" expects, for
    `pex_enbs(data.frame(n = 10, evsi = 1), 0, 0, 10)`, the message "give 'wtp', the
    threshold at which 'evsi' was estimated." where it was "'evsi' must be the result of
    pex_evsi()." (same input).
22. 11.102 (test question 4; test-pex_app_wizard_f.R) ".pex_wizard_model adds how long effects
    and yearly costs last to a simulation": the start rows expect `max(0, years_effect_statin)`
    in the move and `max(0, years_cost_statin)` for `treatment_end`.
23. 11.102 (question 5; D168, D176; test-pex_app_f.R) "the parts of the app that need time or
    states are shown for models with cycles": `res_survival`, `res_horizon` and `res_by_state`
    move from the check over models with cycles to the check over every model but a tree.
24. 11.102 (question 6; test-pex_io_f.R): removed "the R script of a simulation runs its
    threshold and its base case's budget impact", which tested a misread design.
25. 11.102 (question 7; test-calculator_f.R): "draw_tte's normal draws are around coef1 unless
    beta_tx is given" no longer skipped; "draw_tte's normal draws with beta_tx = 0, as its
    warning advises, are R's" renamed "draw_tte's draws with beta_tx = 0 are R's, and no beta_tx
    has no effect", with two expectations that leaving out beta_tx equals 1 ("exp") and 0
    ("norm").
26. 11.102 (question 7; test-pex_des_f.R): "a normal draw of draw_tte() without beta_tx warns
    that it is 1 lower than coef1" is "a normal draw of draw_tte() without beta_tx gives no
    warning", expecting no warning that names beta_tx.
27. 11.102 (question 8; test-pex_model_f.R) "pex_validate does not warn about normal parameters
    where simulations take any number": `cg_sh`, a conditional Gompertz shape, leaves the
    expected warnings.
28. 11.102 (question 9; test-pex_des_f.R): "qtimecov() warns of a distribution other than
    "exp" with dt above 0.1, refuses dt or max_time of 0" is "qtimecov() gives no warning about
    its steps, and refuses dt or max_time of 0", expecting no warning that names qtimecov.
29. 11.102 (question 10; test-pex_des_f.R, the checks of qtimecov()'s parameters): the refused
    Gompertz shape of 0, with its message, is replaced by a refused shape of Inf, and shapes of
    0 and -0.2 join the formulas that pass.
30. 11.102 (question 10; test-RcppExports.R): the error for a Gompertz shape of 0 is replaced by
    the exponential time for a shape of 0, the conditional Gompertz time for -0.1, `max_time`
    for a luck beyond the share that ever has the event, and an error for Inf.
31. 11.102 (question 11; test-results_summary_f.R) "the PSA summaries give the ratio of the mean
    increments as the ICER and ICUR": the cells are "7,167", "5,375" and "7,385" exactly, where
    they started "7,167 (" and so on.
32. 11.102 (D176 point 5; test-pex_app_wizard_f.R): the builder's simulations gain the item
    `state` (after the others in the 11.20, 11.21 and 11.22 tests, whose item lists, levels,
    expressions and outputs say so; the first also checks `settings$state_item`), and the full
    lists of reactions gain the rows that set it on arriving in a state and at death (the
    11.20 test, the 11.21 test's deaths and both 11.23 tests).
33. 11.103 (D234; test-pex_model_f.R) "pex_checklist lists what a model has and what it still
    needs": the source task's message reads "6 parameters have no source: ..." where it read
    "no description", and the second model sets `source` rather than `description` to have
    the task done.
34. 11.103 (D234; test-pex_prices_f.R) "a cost parameter is converted with its ranges": the
    conversion's note is expected in `source` ("Converted from 100"; "Study A; converted from
    100"), with the descriptions unchanged, where it was expected in `description`.
35. 11.107 (D238; test-RcppExports.R) "qtimecov() refuses values of a and b that are not one
    finite number of their range": the messages expected are the new ones, which name the
    parameter, what it is, the value and the time; text has a message of its own.
36. 11.107 (D238; test-pex_des_f.R) "qtimecov()'s luck, a and b are checked before the run and
    as it runs": the run-time messages expected are qtimecov()'s own, and the translated code
    has the formula of b without `.pex_value` (matched across deparse()'s line break).
37. 11.107 (calls.md D115/D171, 11.102; test-pex_des_f.R) "qtimecov() takes \"weibullPH\"...":
    no warning about qtimecov()'s steps, which 11.102 removed (the test still expected one).
38. 11.116 (D248; test-pex_model_f.R) "pex_apply_preset gives a model an HTA body's reference
    case": the unknown preset of the refusal is "aifa", as "zin" is now a preset.

### 11.188 A clash of helpers fixed (after D320)

D320 defined `.pex_money()` in R/pex_lay_f.R, a name R/pex_analysis_f.R
already used with another signature; the later file won, so `summary()` of
results, and with it the report and the workbook, failed from D320's commit
until this fix. The summary's helper is now `.pex_lay_money()`; a test in
test-PExEasy-package.R fails when a name is defined twice in R/ (the only
other one, `.pex_join_problems()`, defined the same way in two files since
D214, is now defined once). Run once: test-pex_lay_f.R, test-PExEasy-package.R
and test-pex_xlsx_f.R pass.

### 11.216 Tools survey 2: the checks of the results and PExEasy after the snapshot

The three checks of deviation 6 came back (`work/check-*.csv`). Check A:
53 of 60 checkable marks supported, 5 in part, 2 not (DARTH H02, K29).
Check B: 4 of 49 Not documented features documented (8.2%), 6 in part.
Check C: the blind second rating agreed on 48 of 50 (kappa 0.93), both
differences rating PExEasy higher (D03, D05). REPORT.md: deviation 6 in
2.7, section 3.6 (the checks and a robustness table: PExEasy keeps the most
features in full except when 34.3% of the other tools' Not documented
features count in full), 3.7 (PExEasy after the snapshot), summary,
discussion, limitations, files, use of AI. `build.py report` computes the
checks and the updates into `results.md`; `pexeasy-updates.csv` records the
8 features built since the rating (D12, H04, H43, G05, H42, H45, H34, G16),
dated and apart from the snapshot. The agents' reports are condensed in
`work/agent-reports.md`; the rating's worktree was removed.
