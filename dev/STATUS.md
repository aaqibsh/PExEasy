# Status

31 December 2026. PExEasy 1.0.0, not yet released. The live site,
https://pexeasy.ipen.page, runs main; Claude's working branch is
`claude/magical-faraday-im7csx`.

## Where things stand

- The structure of D379 (D380) and the five largest files split (D381) are
  on main (pull requests 3 and 4, 28 December); main takes pull requests
  only, with the check `pkgdown` required (set by the owner). On 29
  December: UK spelling everywhere (D382) and the credit note as on
  IPEN.Page (D383), one pull request.
- Now: the live Excel model (MASTER item 72) built completely where
  feasible, as the owner asked on 30 December (D385): simulations with
  resources and linked patients in the macro (stage 7, done on 30
  December: patients on one clock with every kind of resource, pre-emption
  and units over time included, and linked patients, beds_sim, clinic_sim,
  carers_sim and their variants matching PExEasy patient by patient), then a simulation's
  DSA, the population tables with a second key, access to care, the two-way
  DSA and threshold analysis, subgroups and scenarios, POMDPs and
  reinforcement learning, and where PExEasy's method cannot be copied (a
  simulation's PSA re-run, the EVSI: stages 8b and 8c, 30 December, the macro PEX_RunPSA running each sample with the base case's random numbers and Live EVSI by the Gaussian approximation with a linear regression) an alternative whose numbers differ, as
  the owner allowed on 30 December. A simulation's DSA needed none: the
  macro PEX_RunDSA gives PExEasy's own results, each patient's random
  numbers going on from its stream as R's past the recorded draws (stage
  9a, 30 December; a general population's table with a second key, found
  to stop pex_run(), is now refused in plain words). Nor did the two-way
  and threshold analyses (stages 9b and 9c, 30 December: two-way data
  tables, the threshold's curve by a data table and its thresholds by the
  macro PEX_RunThreshold, R's uniroot() ported; in a simulation, the
  macro's runs; pull request 28). Nor did scenarios and subgroups (stages
  9d and 9e, 30 December: Live scenarios and Live subgroups, each change by
  IF() on a run cell, the time horizon by the cycles of each run, the
  correction and the discount timing and steps too; a simulation's by the
  macros PEX_RunScenarios and PEX_RunSubgroups). Nor did access to care
  (stage 10a, 30 December: Live places and Live access, the roads and the
  capacities by the macro PEX_RunAccess), nor reinforcement learning (stage
  10b, 30 December: Live RL, the macro PEX_RunRL learning the policy again
  with R's own random numbers) and POMDPs (stage 10c: Live POMDP and the
  macro PEX_RunPOMDP). Nor did the EVPPI (stage 8a, 30
  December: Live EVPPI by two of pex_evppi()'s own methods, binning and the
  linear regression, matching cell by cell). After it, the work before
  the testing pass that Claude listed (the owner, 30 December: "work on the
  other things that you think can be done before the testing pass"): item
  86 profiled with no change, as the engine runs near R's speed (base cases
  under 0.1 s); gap L44 built, `pex_ipcw()` and the bootstrap of the three
  adjustments for treatment switching, in R and on the fit page (D386); the
  "i" buttons (item 73) and `extract_from_reactions()` (L25) were already
  done; gap L34 in part, the one-way and scenario analyses of outcomes in
  their own units and simulations' outcomes compared (D387); item 88, the
  app's server and page functions split inside into parts that run in their
  environment, the parse trees identical before and after (D388). On 31
  December the owner answered every open choice (MASTER.md, section 6,
  in Claude's order, a pull request each): round 1, next_event_time() on the
  patient's own clock with arrivals (D389), done (pull request 37); round 2a,
  characteristics gained during the builder's simulations, each person
  keeping their luck (L47 option (a), D390), done (pull request 38); round 3,
  the rest of L34 (a simulation's PSA, DSA and scenarios with its outcomes
  in their own units, D391), done (pull request 39); round 4, the live Excel
  model's open points: a general population's table by sex mixed by the
  shares still alive (D393) and resources refused in a model that is not
  constrained (D392), done (pull request 40), and R's draws by rejection in
  the macro, seeded draws and shared patients' own streams (D396), done;
  round 5, the UK's 2026 EQ-5D-5L value
  set (L39, D394; EuroQol: free to use by anyone), done; T9, the price data
  rebuilt, unchanged. The owner's answers on the two limits found (31
  December, "1b; 2a"): round 7, each event's own random numbers (7a, the
  setting `event_streams`, D397, done) and then simple queues in the
  builder (7b, a place people wait for in step 4, D398, done); round 8, L42
  (fitted curves with each person's covariates in the builder's
  simulations, before the testing pass): 8a qcurve() and hcurve(), 8b the
  builder's curves, 8c filled from the Fit page, done (D399); the owner's
  answer on the curves beyond the six (L48, "option C"): all the Fit page's
  other curves too, round 8d, done (D400); the owner's answer on the
  EQ-5D mapping ("Build"): round 9, `pex_eq5d_map()` and the app's EQ-5D
  tool map between the EQ-5D-3L and 5L by the NICE DSU's tables, the UK's
  columns shipped (the owner's choice L49 (a), "2a"; D401), done. The
  owner's ask of 31 December: item 256, interactive value dossiers, now,
  before the testing pass, as one web page file without scripts, the reason
  for that given up front ("1a with reason upfront for so"): round 10,
  `pex_dossier()` and the model's dossier rows, done (D402).
  Round 6: the reference
  cases and thresholds checked (T8, L37, D395; no national unit costs,
  L46), done; the drafts of T22 in dev/reports/, for the owner to send.
  Then T30, the survey's recount, done on 31 December: 434 of 476
  features Yes, 18 Partial, 23 No (K30 and K33 Yes, K14 Partial); the
  pages keep the count of 26 December until the testing pass. The owner's
  answer on L50 (31 December): twelve of the survey's missing features
  before the testing pass, rounds 11 to 20 (MASTER.md, section 6):
  round 11, D19, parameters linked to cells of a workbook, done (D403);
  round 12, M14, breakpoints in step-by-step simulations, done (D404);
  round 13, M29, two edited copies of a model merged, done (D405); round
  14, K14, L52 and H37, done (D406); round 15, C31, batches that start
  when full, done (D407); round 16, C41, stocks with a flow, done (D408);
  round 17, C38, patients who move during a run, done (D409); round 18,
  L13, submodels drawn inside one another, done (D410); round 19, A18,
  number ranges and shared rows in network tables, done (D411); round 20,
  F08, reinforcement learning on simulations, done (D412). The owner's
  answer on L50 is built. On 1 January 2027 the owner asked for everything
  that can be done before the testing pass to be done first, so that it
  tests everything once: round 21, L8, simulations' discount rates that
  change after some years, done (D413); round 22, L39, the EQ-5D-5L value
  sets of 42 more countries, India's among them, done (D414); round 23, the
  limits L15, L17 and L18 lifted and a fix to curve averages, done (D415);
  round 24, the release's readiness, done (T24 and T25 found done, T26
  drafted with the mails in dev/reports/, T21's steps in
  dev/release-steps.md, the paper's draft in dev/paper/, the survey's
  twelve new features: 446 Yes); round 25, found when the owner asked which
  calls need them, done (every other EQ-5D value set of the published
  tables, D416; the EVPPI across thresholds in the app, report and methods,
  D246; stale records corrected). Nothing before the testing pass is left.
  The testing pass started on 1 January 2027 at the owner's word ("Start
  testing then, let me know"), the parts left out of rounds 14 and 16 to 20
  kept out (L54); its steps as dev/testing.md orders them, from T1 (D417).
  Step 1, all tests in two locales: 159 failures at first, thirteen faults
  fixed, every test passing. Step 2, R CMD check on Linux, Windows and
  macOS: three warnings and notes everywhere and six faults on macOS and
  R-devel, fixed; the second run Status OK on all five (pull request 66).
  Step 3, the cross-check: 7,394 numbers, all agree. Step 4, the browser
  check: the app did not start in Safari since the offline cache (D327),
  fixed and checked on the published site; Firefox works but reports an
  error of the worker for R.wasm, which the checks tolerate (the owner's
  answer "a and later", D418; R 4.7's fixed rbinom() in the macro after the
  release, L55). Step 5, the code and security reviews (T6): six reviews,
  about 55 findings, each fixed with a test (pull requests 68 and the
  next); T7, the test gaps, and T10, the files opened in LibreOffice, done.
  Claude's part of the testing pass is done; the owner's checks remain
  (T11 to T14, T16, T18).
  The owner, 31 December: the Lab of
  Pharmacoeconomics may be renamed (dev/side-homepage-handoff.md); the
  credit note stays as it is until the owner confirms.
  Stages 1 to 6d (29 December): every
  model type formulas can express, DSA and PSA by Excel's data tables,
  simulations by a macro that replays PExEasy's random numbers, checked in
  LibreOffice here. It goes live in
  stages, a pull request each. Stage 1 (29 December): `pex_write_xlsx(live =
  TRUE)` and the app's button write Markov, partitioned survival and decision
  tree base cases; `tools/check_xlsx_live.R` matches LibreOffice cell by cell
  for 13 examples. Stage 2 (29 December): the rest of the cohort engine
  (rates and the exact correction, tunnels, the general population's risk of
  death, utility norms, cycles of several lengths, surv_from_tp()), checked
  for 14 examples and 14 models made from them. Stage 3 (29 December): the
  DSA and PSA re-run by Excel's data tables, with the acceptability curve
  and the EVPI, checked for six models (LibreOffice computes the tables in a
  hard recalculation, tools/xlsx_recalc.py). Stage 4 in parts: 4a (29
  December) the budget impact live (Live budget), with trees in front of
  Markov models and treatment sequences checked; 4b (29 December) severity
  weights and the distributional analysis live; 4c (29 December) system
  dynamics models, solved step by step in the workbook as by PExEasy's
  solver, checked for four models; 4d (29 December) Bayesian networks and
  influence diagrams (probabilities, joint table, query with evidence, the
  decision tree rolled back), checked for four networks; 4e (29 December)
  Markov decision processes (rewards per state and cycle from the strategy
  sheets, backward induction, the policy run forward), checked for ten
  models; 4f (29 December) POMDPs, reinforcement learning and access to care
  as numbers; 5a (29 December) every remaining curve and function as
  formulas (splines, the generalised F, fractional polynomials, digamma() and
  qpois()); 5b (29 December) macro functions for the non-central beta, in a
  VBA project written in base R (an .xlsm, the code also on a sheet), checked
  in LibreOffice and with olevba (Excel itself is for the testing pass);
  6 (29 December) simulations by a macro that replays PExEasy's random
  numbers, eight examples matching PExEasy patient by patient in LibreOffice;
  6d, first part (29 December): outcomes counted per cycle or backward,
  random streams, WARDEN's conditional Gompertz draws, qpois(), rnbinom()
  and Poisson-gamma event times, matrices and sample() with probabilities
  (by R's own algorithm), and patient data (patients in order), with the
  streams, breast cancer, recurrent events, sick-sicker microsimulation,
  Markov-in-simulation, colon cycles and patient data examples matching
  (pull request 16); 6d, second part (29 December): qtimecov() and adj_val()
  stepping through time, rbeta_mse() and rgamma_mse(), rows of covariates,
  distribution functions of vectors, findInterval() and glibc's log1p() in
  the macro, with the avoiding-cycles and Scottish CVD examples matching
  (pull request 17); 6d, third part (29 December): clocks in months, weeks
  or days, patients drawn from the patient data (Walker's method as R
  draws it), tables read by the calculations and patients who arrive over
  time; 6d, fourth part (29 December): changes at set times; 6d, fifth
  part (29 December): the PSA of a simulation on Live PSA, each sample's
  results as PExEasy's with the summary, acceptability curve and EVPI as
  formulas.
- Testing waits until the website, its look included, is final; until then
  changes go live as their pull requests merge (the owner, 28 December).
  The testing pass starts only on the owner's call, once the work before it
  is done (the owner, 31 December: "Don't do testing pass yet before we
  complete doing these things and all things for pre release start only
  with my call"). Then phase 2: the checks before v1.0.0 ([testing.md](testing.md); master
  list T1 to T7, then the owner's items T11 to T14 and T18, and the pilot
  T16). Phase 4: the release of v1.0.0, then the development version
  1.0.0.9000.
- The last full testing pass was on 22 December 2026 (11.9). Since then,
  over 330 commits added tests that were written but not run (D157); the
  decision tree tests have 4 errors from them (dev/progress.md).
- The side chat's website story went live on 30 December, on the owner's word
  relayed by the side chat: the home page with the live Excel model at the
  front, the Why page, PExEasy as a tool of IPEN (logo before the title, footer
  line) and a picture for link previews (the home page's; pkgdown gives the
  Why page none). Its notes are dev/side-homepage*.md; the side chat closed,
  and the owner's next session on the websites (this one and IPEN.Page's home
  page) starts from dev/side-homepage-handoff.md. Owed by the main chat: the
  survey recount at the testing pass (T30, numbered T20 until 31 December),
  then the home page's numbers
  changed in one go (dev/side-homepage.md, its table "To update after the
  testing pass").

## The plan

- [MASTER.md](MASTER.md), the master list, is the plan (items numbered for
  good): Open, Check test and release, After the release, Gaps and limits,
  Cancelled, Done. Its private page comes from `Rscript dev/master/build.R`.
- Before the testing pass: the owner's answers of 31 December and on L50
  (MASTER.md, section 6), all built; the parts left out of rounds 14 and 16
  to 20 are listed as L54, kept out (the owner, 1 January 2027: "Start
  testing then"). The testing pass started on 1 January 2027.
  After the release: 143, 150 to 153, 253, 257, 261. GitHub Issues collect
  others' bugs and ideas; an item gets an issue only if others could help
  (D379 9C).
- Never: infectious-disease or transmission models; meta-analysis and
  evidence synthesis (a separate project); other languages (74); templates
  of published disease models (7).

## Known bugs and limits

- The example `markov_sim` counts backward (11.13, 11.15; D45).
- WARDEN's own functions used directly in R: `draw_tte()`'s normal draws and
  the directions of `beta_tx` are WARDEN's design (D114, D170); draws'
  parameters are checked for the first patient only (D126), text in
  `rpoisgamma()`'s and `draw_tte()`'s arguments stopping in plain words
  (D415).
- Mori for the parallel engine was evaluated and not used (D332).
- Found while building stage 4c, for the testing pass ([progress.md](progress.md)):
  a test of `pex_sd_run()` whose tolerance is below Runge-Kutta's error.
  (The summary's clash with an outcome named cost, and the side chat's
  "figure margins too large" in the PSA table, two outputs with one name,
  were fixed on 29 December.)
- The old plan's 5.4, postponed by D143
  ([archive/plan-2026.md](archive/plan-2026.md)), is done: its last items
  were built by D186 (two moves in a cycle) and D219 (standardised curves).

## Tests not written yet

- The web version: `tools/check_pexeasy_web.R` covers the start, three
  examples, two DSAs, the PSA, report, methods, files, a link, the curve
  card, the digitiser, samples, a PSA from files, a simulation's files and
  the About card; of the JavaScript, only the grid's reading of numbers has
  a unit test (run in Node against R's, T7), the rest being tested in the
  browser checks. (`run_sim_parallel()`'s edge cases and the app's DSA and
  PSA buttons have tests since T7, D417.)
