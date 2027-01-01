# PExEasy master list

Everything left to do in PExEasy, in one place: what waits on your choice, what to build, check
and release, what waits until after the release, the known gaps of the code, what was
cancelled, and what is done. Claude keeps it. Item numbers never change, so items can be
picked by number; done and cancelled items keep theirs, as decisions and notes cite them.

**Waiting on you:** the authors' names and the description (T18); your checks, trial and pilot (T11 to T14 and
T16); the mails, all at once (T22, T26); R-universe's repository (T21, at the release); your call to start the
testing pass, the work before it being done (1 January 2027).

**The release waits on:** the testing pass (T1 to T7), the checks by hand (T8 to T10), your
checks, trial and pilot (T11 to T16), the names and the description (T18), and the tutorial
and videos (T27).

**Your standing choices:** infectious-disease and transmission models never; meta-analysis and
evidence synthesis are a separate project; the live Excel model (72) built in full where
feasible, with an alternative where PExEasy's method cannot be copied (30 December 2026);
testing once the website and its look are final, with a pilot just before the release; the
testing pass starts only on your call, once the work before it is done (31 December 2026).

Last change, 1 January 2027: everything that can be done before the testing pass, at your word of that day:
simulations' discount rates that change after some years (L8, D413), the EQ-5D-5L value sets of 42 more countries,
India's among them (L39, D414), three small limits (L15, L17, L18, D415), and the release's readiness (T24 and T25
found done, T26 drafted with the mails, T21's steps, the paper's draft, the survey's twelve new features); then,
found when you asked which calls need you, round 25: every other EQ-5D value set of the published tables (D416),
the EVPPI across thresholds in the app, report and methods (D246), and stale records corrected; then the
ten rows of rounds 11 to 20 moved to section 6, all built, and their parts left out listed as L54. Before,
31 December 2026: what is done moved out of section 1, which now lists only what
is open (the choices you answered and the features built before the testing pass are in
section 6, the gaps they closed under "Gaps closed"); round 9, the EQ-5D-3L to 5L mapping
(L39), done (D401), the UK's columns of the DSU's tables shipped (your choice L49 (a)); round
10, the interactive value dossiers (256), moved to now as you asked and done as one web page
file without scripts, the reason at its top (your choice (a), D402). Then T30, the survey's recount:
434 of 476 features Yes, 18 Partial, 23 No. Earlier that day: rounds 1 to 8d built from
your answers to every open choice (D389 to D400); your rule that the testing pass starts on
your call; the survey's recount renumbered T30, as T20 was taken. Before, on 30 December
2026: the live Excel model done where feasible (72); the engine profiled, with no change (86);
the largest files and functions split (88, L32); treatment switching adjusted by IPCW (L44);
outcomes in their own units in the DSA and scenarios (part of L34); the website's story live
(266).

## 1. Open: your choice and what to build

Value: how much users would gain. Size: S is about one batch of work, M two to four, L five
or more.

### Waiting on your choice

Nothing waits on your choice. Your answers of 31 December 2026: L47 (b), L42 (a), L48 (c), L49
(a) and 256 (a), all built (section 6, "Built before the testing pass"); L50, the survey's
missing features: the six Claude advised building now and the six it would have left until
users ask, all before the testing pass ("'Build now: worth it, feasible, fits PExEasy', 'Feasible,
but I'd wait until users ask', work on these"), rounds 11 to 20, all built (section 6).

Taken as Claude advised, unless you say otherwise: item 86 closed with no change (a compiled
engine for the desktop only would break one source for two builds); the limits of
`pex_ipcw()` kept as documented (periods short enough for one weight each; switching in the
experimental arm not adjusted); the parts left out of the survey features of rounds 14 and 16
to 20 (L54), which should have come to you before they were left out (D385); you answered
"Start testing then" (1 January 2027).

### To build now, before the testing pass

Nothing. Your answers of 31 December 2026 and your answer on L50 (twelve of the survey's
missing features, rounds 11 to 20) are all built: section 6, "Built before the testing pass".
The testing pass started on 1 January 2027, at your word ("Start testing then, let me know").

| # | Feature | Your choice | Size | Status |
|---|---|---|---|---|

### To build after the testing pass

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|

## 2. Check, test and release

Work that checks the tool or puts it out, not new features. Who: Claude, you, or both.

### Testing pass

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T1 | The full test suite in both locales | Started 1 January 2027 (D417): the first run, 133 files and 15,180 expectations, had 159 failed and 28 blocks with errors; thirteen faults in the code fixed (simulations' discount rate in years, the draws' check of a run's first patient, scripts with pick_value(), the life table, and more), the other failures tests that recorded decisions had changed or their own mistakes, each listed (T13). The second run passed in both locales. | Claude | Before release | Done (1 January 2027) |
| T2 | R CMD check | 1 January 2027 (D417): the workflows on Linux (R release, R-devel, R 4.5), Windows and macOS. The first run: all tests passed on Linux, Windows and R 4.5; three warnings and a note everywhere, R-devel's note on native routines, and six faults on macOS and R-devel, all fixed. The second run: Status OK on all five (no errors, warnings or notes), every test passing. | Claude | Before release | Done (1 January 2027) |
| T3 | The full cross-check against eleven other packages, with its large runs | 7,354 numbers agreed at the last full run. 1 January 2027 (D417): the script stopped twice, at the beds model not constrained (refused since D392; now compared with a bed for each patient, the same numbers) and at parameter rows and tables built without the columns models have gained; then 7,394 numbers, all agree, with hesim's oncology example and partitioned survival vignette, and a simulation's PSA on several cores. The validation article updated. | Claude | Before release | Done (1 January 2027) |
| T4 | The web check in Chromium, Firefox and WebKit | With the screens added since 11.9: EVSI designs, discount changes, calibration counts, curve averages and scenarios, outcomes in their own units, the distribution calculator, plot downloads, accessibility; and the site's simulation engine. Run 1 January 2027 (D417): Chromium passed every step; Firefox and WebKit failed at the start, as on the published site, where the app did not start in Safari: the offline cache's worker (D327) gave the page the headers of cross-origin isolation, not the app's frame. Fixed in the build: the run in three engines again passed in Chromium and WebKit; on the published site after the merge, WebKit passes too (Safari fixed). Firefox starts the app with R's ICERs on a first and a return visit but reports the worker's interception of R.wasm as failed on each. Your answer of 1 January 2027, "a" (D418): the two browser checks do not count that one Firefox error, which they print as not counted; every other error still fails them. With D418, the check in three engines passed on 1 January 2027 (Chromium, Firefox with its one error not counted, WebKit). | Claude | Before release | Done (1 January 2027) |
| T5 | The macOS check | With T2 (D417): six faults found on macOS and R-devel (numbers read back from text, the gamma fit's precision, plot downloads without XQuartz, R 4.7's random numbers), fixed; the second run passed on macOS. | Claude | Before release | Done (1 January 2027) |
| T6 | A code review and a security review of everything changed since 11.9 | Then everything that fails is fixed. 1 January 2027 (D417): six reviews, each reading one part without the others' findings (the curves, the app, the simulation engine, the analyses, and security twice: the formulas' sandbox, and model text reaching the files and pages PExEasy writes). About 55 findings, each reproduced, fixed with a test; among them two critical in security (a formula could call any function through `outer()` and `kronecker()`; names could add code to the live workbook's macro), one in the analyses (the EVSI of a PSA's subset reused the PSA's random numbers) and the app's tables left showing a model from before changes made elsewhere. One kept as documented: a lookup past a table's last row takes the last row. | Claude | Before release | Done (1 January 2027) |
| T7 | The test gaps filled | The PSA edge cases of `run_sim_parallel()`, the DSA and PSA buttons in `testServer()`, tests of the browser code; tests that name the EVSI by moment matching, the noisy-OR and noisy-MAX nodes of `pex_network()` and `pex_plot_formula()` (found by the side chat, 30 December); the app test of the site's workflow, written before D379 ran the site's check on pull requests. 1 January 2027 (D417): new tests of `run_sim_parallel()` with one run and with more cores than runs, the EVSI by moment matching (its sizes independent), the noisy-OR and noisy-MAX nodes against their formulas, `pex_plot_formula()`, and the grid's reading of numbers run in Node against R's with a point and a comma; the DSA and PSA buttons and plots were already pressed and drawn in `testServer()`, and the workflow's test was changed in step 1. The rest of the browser code is tested by the browser checks in three engines (T4). | Claude | Before release | Done (1 January 2027) |
| T30 | The tools survey's count made again (numbered T20 until 31 December 2026, a number the release already had) | The owner, 30 December: the homepage, the Why page and the videos keep the count of 26 December until the testing pass. The recount takes in everything built by then (the updates file ends on 27 December; K30, the live workbook, is now in full); E36's evidence names `pex_plot_survival_psa()`, which is not a function. The side chat then changes the pages, the videos and the narration in one go. | Claude | Done on 31 December 2026; anything built later added at the testing pass | Done: 434 Yes, 18 Partial, 23 No and 1 out of scope of 476 features (432, 18 and 25 on 27 December): K30 and K33 now Yes, K14 Partial, D19's and L33's notes, and E36's evidence (pex_psa_curves()) corrected (dev/surveys/tools-survey-2/results.md). The pages keep the count of 26 December until the testing pass, as you chose. On 1 January 2027 the twelve features of rounds 11 to 20 were added: 446 Yes, 7 Partial, 22 No and 1 out of scope |

### Checks by hand

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T8 | The reference cases and NICE's severity values against the current documents | Checked on 31 December 2026 (D395): 16 of 20 bodies hold; TLV's and C2H's documents of 2026 cited (C2H's scenarios 0% and 4%); NICE's weights hold. CDA-AMC, HIQA, HITAP and HIRA agree with indirect sources only, their sites refusing automated reading: check by hand at the testing pass. | Claude | Before the testing pass | Done |
| T9 | The price index snapshot rebuilt | The inflation and currency data. Rebuilt on 31 December 2026: unchanged, as the World Bank's data of 16 December 2026 were already in it. | Claude | Before the testing pass | Done |
| T10 | The workbook and the Word files opened in LibreOffice | 1 January 2027 (D417): 22 files of every kind PExEasy writes (workbooks plain and live for a Markov model, a tree, a partitioned survival model, severity weights, a simulation's .xlsm, system dynamics and a network; the report in full and short, the methods, the lay summary, the submission tables, the survival report): every XML part parses, each opens in LibreOffice 24.2 and prints, and no cell shows an error. 14 live workbooks recalculated by LibreOffice match PExEasy in every formula cell (`tools/check_xlsx_live.R`: Markov, tree, partitioned survival, severity, simulations with and without resources, a network, system dynamics, the DSA and PSA tables, scenarios, the threshold, reinforcement learning, a POMDP, a simulation's PSA run by the macro). Excel and Word themselves: T11. | Claude | Before release | Done (1 January 2027) |
| T11 | One workbook opened in Excel and one report in Word | Claude has neither. The live workbook matters most, as the pages lead with it: a Markov example (change an input, then F9 on Live DSA and Live PSA) and a simulation's .xlsm (allow macros, run the macro); a file Excel offers to repair is Claude's to fix. | You | Before release | Waiting on you |
| T12 | Your trial of the preview | After the testing pass. | You | Before release | Waiting on you |
| T13 | The changed tests and Claude's calls reviewed | `dev/progress.md` "Changed tests" (40, then 49 from the testing pass, D417) and `dev/calls.md`. | You | Before release | Waiting on you |
| T14 | The site tried on a phone | The About page then says whether a computer works better. | You | At release | Waiting on you |
| T16 | Pilot testing with other modellers | Just before the release. | You | Before release | Waiting on you |
| T17 | An accessibility check with a screen reader | Beyond the basics of D240. | Both | After release | Optional |

### Release and hosting

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T18 | The author's names (F2) and the marketing description (D174) |  | You | Before release | Waiting on you |
| T19 | Each round merged into main through a pull request | The pull request's check builds the site and opens the app in a browser; each merge publishes the live site (D379). | Claude | Each round | Done |
| T20 | Release v1.0.0 on GitHub with a DOI from Zenodo | Through your account. | Both | At release | To do |
| T21 | R-universe | You create its small registry repository; the steps are in dev/release-steps.md (D153). Its builds also cover Windows and macOS. | Both | At release | Steps written (1 January 2027); yours to create |
| T22 | Reports to WARDEN's author and the other packages' authors | Claude drafts, you send (A2, A3; and hesim's partitioned survival vignette, whose medical costs take the states in alphabetical order, D333). Drafted on 31 December 2026: eight reports in dev/reports/ (WARDEN, dampack, rdecision, voi, flexsurv, heemod, hesim, the book's chemotherapy code), each checked against the notes; nothing sent. | Both | At release | Drafted; yours to send |
| T23 | The check of the live site | `check_pexeasy_live.js`: the website's workflow checks the built site before each publication (D157); against the live address on 1 January 2027, after round 24: passed in Chromium (the app starts, the HIV example's ICERs, no errors). Every check by hand at a release. In three engines on 1 January 2027 (D417): Chromium passed; WebKit failed (the app did not start in Safari) and Firefox logged an error of the service worker, both from the offline cache (D327), fixed in the build; after the merge, Chromium and WebKit pass, Firefox works but reports the worker's error for R.wasm, not counted (D418). With D418, the published site's check passed in the three engines on 1 January 2027. | Claude | Each publication | Done (1 January 2027); again at the release |
| T24 | Visitor counts (G3) | Cloudflare Web Analytics counts the visits (D161, 23 December 2026); the plan for GoatCounter was dropped then. | You | Done | Done |
| T25 | GitHub's "forked from WARDEN" label removed | GitHub lists the repository as no fork (checked on 1 January 2027). | You | Done | Done |
| T26 | An email to NICE's Decision Support Unit about the utility norms | D226: permission to include its EQ-5D-3L and 5L norms, whose spreadsheets state no licence. Drafted on 1 January 2027 (dev/reports/nice-dsu.md), to go with the reports of T22. | You | With the mails | Drafted; yours to send |
| T27 | A tutorial and short videos (item 108) | Screen recordings of building and analysing a model, made after the pilot's feedback, just before the release (your choice, 26 December 2026). | Both | Just before release | To do |
| T29 | main protected: pull requests only, the check `pkgdown` required | Set by you; seen on 31 December 2026: main protected, the check `pkgdown` required, admins may bypass (D379). | You | Done | Done |
| T28 | CRAN | If ever: the maintainer's details, WARDEN's author's view of the corrected copy, `R CMD check --as-cran`. | Both | If ever | Optional |

## 3. After the release

Work that waits until version 1.0.0 is out, as you chose (104 on 26 December 2026; the rest on
27 December 2026). The live Excel model (72) moved to now on 29 December 2026, the
interactive value dossiers (256) on 31 December 2026.

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 104 | A paper describing PExEasy | A software paper in a journal, citable; 8 of the surveyed tools have one (N22). Needs you as an author; right after the release, citing its DOI. Drafted on 1 January 2027 in the Journal of Open Source Software's form (dev/paper/paper.md), its validation numbers and names to fill in. | Med | M | Drafted; after release |
| 143 | Runs on a server | Survey L35, L43. A hosted server that runs models for users, and saving to cloud drives through it; simulations already run on a cluster from R (item 241). It must stay apart from the free website, which keeps models in the browser. | Low | L | After release |
| 150 | User code, outside programs, plug-ins and databases | Survey H37, L39, L40, D18. Against the formula sandbox that keeps strangers' model files safe (D21); in R, users can already write their own code around PExEasy. | Low | L | After release |
| 151 | Several people editing one model, access control, approvals, hosted security | Survey M29 to M31, M33. They need accounts and a server. | Med | L | After release |
| 152 | Services of a commercial product | Survey N02 to N08, N10: licences, plans, trials, support contracts and consulting, which a free tool needs few of. | Low | S | After release |
| 153 | A user community, courses and a book | Survey N11, N20, N21. Yours to start after the release; the videos are T27 and the paper 104. | Med | M | After release |
| 253 | Routing by trained machine-learning models | Survey C26. Models in other languages cannot run inside the formula sandbox; a fitted regression's coefficients already can. | Low | L | After release |
| 257 | An AI assistant | Survey L05. Needs a server and an API key, and would send models elsewhere; the website keeps them in the browser. | Low | L | After release |
| 261 | Version control from inside the tool | Survey M27. Needs git in the browser or a server; model files and R scripts go into git outside. | Low | L | After release |

## 4. Gaps and limits of the code

What the code cannot do, or has not proved, as it stands. Missing features are in sections 1
and 3; closed gaps are under Done.

### Not proved yet

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L1 | Over 250 test blocks have not run together since 11.9 | A change may have broken an older feature unseen. | Untested | T1 |
| L2 | Screens added since 11.9 were checked in Chromium only, or not at all | A screen may fail in Firefox or Safari. | Untested | T4 |
| L3 | No tests of the browser code | The grid, digitiser and website scripts are checked only by click-throughs. | Untested | T7 |
| L4 | The workbook and Word files have not been opened in Excel or Word | They follow the file formats, unproved in the programs. | Untested | T10, T11 |
| L6 | Several cores' probabilistic analyses of simulations are untested at their edges |  | Untested | T7 |

### Limits by design

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L7 | At most 100,000 events per patient in a strategy | Guards the website against runaway files; no real model needs more. | By design | Keep (D150) |
| L8 | Simulations kept one discount rate for the whole time horizon | Rates that change after some years applied to cohort models only. | Done | Done (round 21, D413): simulations discount at rates that change after some years, exactly, in the live workbook's macro too |
| L9 | Decision trees have no time | No discounting and no analyses over time; they are refused with a message. | By design | Keep; a tree can lead into a Markov model (item 1) |
| L10 | Formulas run in a sandbox | Listed functions only, no `$` or `[[`, at most 5,000 characters each. | By design | Keep (D21); D219 if the length limit bites |
| L11 | Partitioned survival curves cannot use the time since entering a state |  | By design | Keep |
| L12 | The builder's Markov models take no yes/no characteristics | Its simulations do. | By design | Keep; the builder's simulations take them |
| L13 | The builder's repeated events: at most 52 a year; its step 8 runs up to 10,000 people |  | By design | Keep (D164) |
| L15 | A Kaplan-Meier curve with a tail took one fitted curve, not an average |  | Done | Done (round 23, D415): pex_km_tail(distribution = "average"), on the fit page too; a fix to pex_average_curves() on the way |
| L16 | Random draws' parameters are checked on each run's first patient only | Faster; a value that goes wrong only for later patients is not checked by PExEasy. | By design | Keep (D126) |
| L17 | A study's costs in the ENBS were normal, not log-normal |  | Done | Done (round 23, D415): pex_enbs(costs = "lognormal") |
| L18 | Text in some simulation helpers' arguments gave R's own messages | `rpoisgamma()`'s count, time observed and repetitions. | Done | Done (round 23, D415): plain words |
| L19 | Links leave out patient data | Model files keep it. | By design | Keep (D73) |
| L20 | The website's first visit downloads 52 to 62 MB, and simulations download their engine at the first run | Long runs are better in R on a computer. | By design | Keep; works offline after the first visit (item 61); D182 |
| L21 | Several cores only on a computer | The website runs a simulation's PSA in up to 4 browser workers (item 87, D331), and other runs on one. | By design | Keep |
| L22 | The website is built from the R sources, not the package | A new package dependency would break it; a test scans for them. | By design | Keep (D113) |
| L23 | The app is in English only | Other languages were cancelled. | By design | Keep: other languages were cancelled (item 74) |
| L35 | SVG downloads only where R can write them (cairo) | The website may offer PNG and PDF only; so does R on macOS without XQuartz, where cairo is built in but does not load (the PDF is then R's pdf(); D417). | By design | Keep (D257) |
| L41 | Person-by-person runs keep time in state but no counts of past events | `pex_microsim()` gives each person's own time in a state; models whose risks depend on past events are patient-level simulations, whose items count events (D292, 11.206). | By design | Keep (D292) |
| L54 | Parts left out of the survey features built in rounds 14 and 16 to 20 | A stock's flow is first-order, dx/dt = a - b x, exact, not any formula of the level (C41, D408); a patient's place is known at its events, not moving across a map between them (C38, D409); a tree in front of a Markov model is drawn joined to it, not as a Markov node (L13, D410); a network's parents have states, a number grouped into bands first (A18, D411); reinforcement learning keeps each patient's strategy and takes whole-number states (F08, D412); the user's own code on a PSA's samples is in R only, as model files never hold code (H37, D406). | By design | Keep: Claude's advice of 1 January 2027 (each needs a solver, agent-based movement or function approximation, or would let model files run code), and your answer of that day, "Start testing then" |
| L55 | On R 4.7, the live workbook's binomial draws that an input makes again follow R 4.6's algorithm | R 4.7 (due April 2027; R-devel now) fixes rbinom()'s BTPE algorithm (PR#19049; RNGkind(binom.kind)). The macro ports R 4.3's rbinom.c, so a draw with n min(p, 1 - p) of 30 or more that a changed input makes again differs from R 4.7's (recorded draws are replayed as PExEasy drew them); R 4.6 and earlier, and R 4.7 with RNGversion("4.6"), match (D417). | Found in the testing pass | After the release: your answer of 1 January 2027, "later" (D418): the fixed algorithm ported once R 4.7 is out |

### Not built yet, or only in part

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L39 | EQ-5D value sets | `pex_eq5d()` has the UK 3L, the UK 5L of 2026 (D394), England 5L and the 5L sets of 42 more countries, India's among them (D414), then every other set of the published tables: the 5L sets of Canada, Singapore and South Korea and three other versions, and the 3L sets of 31 countries by time trade-off and 11 by a visual analogue scale, 95 in all (round 25, D416), which `pex_eq5d_value_sets()` lists with their papers; `pex_eq5d_map()` maps between the 3L and 5L (D401). | Done | Done (rounds 22 and 25, D414, D416) |
| L46 | No unit costs by country shipped | `pex_unit_costs()` and `pex_add_unit_costs()` bring a user's table of unit costs to one price year and currency and record sources and licences; PExEasy ships no national lists. | Partial | Keep: no national lists shipped, as their licences and yearly updates would put stale or unlicensed figures into models (D317; your choice, 31 December 2026) |

### The simulation engine (WARDEN's code)

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L24 | `draw_tte()`'s `beta_tx` follows WARDEN's directions |  | Engine | Keep (D170) |
| L26 | WARDEN's own Markov article counts the starting cohort twice | PExEasy's copy is corrected; WARDEN's site still shows the original. | Engine | Report (T22) |
| L27 | The engine's parallel runs need `library(PExEasy)` |  | Engine | Keep (item 89 was cancelled) |

### Data

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L31 | The inflation and currency data are a snapshot | They age until rebuilt. | Data | T9 |
| L37 | Ireland's and Poland's thresholds (settled) | Checked on 31 December 2026 (D395): Poland's is 270,624 PLN per QALY from Statistics Poland's notice of 29 October 2026, until the next one each autumn; Ireland's agreements of 2021 and 2026 name none, and the NCPE still reports at 20,000 and 45,000 EUR. | Data | Done: the values and notes updated (D395) |

### Code health

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L32 | Two functions over 2,000 lines | Split on 30 December 2026 (item 88, D388): the app's server and page functions into parts that run in their environment, and the four files of 2,600 to 3,700 lines into two each; no function is now over about 1,800 lines and no file of R code over about 2,250 (`pex_xlsx_simvba_f.R`, 5,084 lines, holds the simulation macro's VBA source as three text constants), and the namespace is identical. | Done | Done |
| L33 | The engine's build cache misses after most commits | Its key covers every R file, kept for correctness; previews take minutes longer. | Code health | Keep (D239) |

## 5. Cancelled

What will not be done, each with its reason. Infectious-disease and transmission models:
never (your decision, 25 December 2026).

| # | Item | Why it was cancelled | Status |
|---|---|---|---|
| 7 | More templates and copies of published models | Your choice, 25 December 2026; templates by decision problem are in *Start a new model* (D210). | Cancelled |
| 8 | Meta-analysis of an input | Your choice, 25 December 2026: evidence synthesis is a separate project. | Cancelled |
| 9 | Indirect comparison (Bucher) | Your choice, 25 December 2026: evidence synthesis is a separate project. | Cancelled |
| 10 | Network meta-analysis in the tool | Your choice, 25 December 2026: evidence synthesis is a separate project; the samples of a network meta-analysis made elsewhere can be loaded. | Cancelled |
| 11 | Population-adjusted comparisons (MAIC, STC) | Your choice, 25 December 2026: evidence synthesis is a separate project. | Cancelled |
| 74 | Languages | Your choice, 25 December 2026: the app is in English only; its menus in Spanish, French and Portuguese were removed (D231). | Cancelled |
| 89 | The engine's parallel runs on the Mori package | Evaluated on 25 Dec 2026 and not used (D332): it would save milliseconds, needs R 4.3 and compiled code, and cannot help the website. | Cancelled |
| 259 | Exact fractions | Your choice, 26 December 2026 (survey L51): rounding errors are far below any decision's precision. | Cancelled |
| T15 | A native reader for each language | The languages were cancelled (item 74). | Cancelled |
| L5 | The translations have not been read by native readers | The languages were cancelled (item 74). | Cancelled |

## 6. Done

Built, and kept here because decisions and notes cite their numbers. Hidden unless *Show done
items* is ticked.

### Built before the testing pass

Your answers of 31 December 2026 to every open choice, a pull request each; then your answer on
L50, twelve of the survey's missing features (rounds 11 to 20, from D19 below).

| # | Feature | Your choice | Status |
|---|---|---|---|
| D330 | next_event_time() with arrivals | The patient's own clock, as every other time in formulas (D389). | Done (round 1) |
| L47 | The builder's characteristics that change | Option (a): when a person's risk factor changes partway through a health state, the times of the events they are waiting for are drawn again from the new risk, each person keeping their luck (exact, as the simulation pages work), through first-year rates, effect durations and fading. The others were (b) a check and new draw once a year and (c) characteristics that change costs and quality of life only. Characteristics gained by year or at an event (D390). | Done (round 2a) |
| L47 | Queues in the builder | Simple queues: a number of places, first come first served, in step 4 of a simulation; people wait where they are, still able to move or die, and the years waited are counted (D398). | Done (round 7b) |
| L42 | Each patient's covariates in the builder | Fits with covariates evaluated at each person's age and characteristics. Larger than first thought: the builder's simulations took no fitted curves, so this adds curves to them. | Done (rounds 8 and 8d, D399, D400): a move of step 4 can be any curve the Fit page fits, each person's own by age and characteristics, with each strategy's hazard ratio, its years and fading, and characteristics gained, exactly (`qcurve()`, `hcurve()`, also in the live workbook); filled from the Fit page |
| L48 | More curves in the builder | Option (c): the generalised gamma and gamma, splines (on the hazard, odds and normal scales), mixture cure models, the generalised F and the poly-Weibull, as the Fit page fits them, in R and in the live workbook, their times found by numerical search where no closed form exists. | Done (round 8d, D400): every curve the Fit page fits, with mixture and non-mixture cure fractions, in `qcurve()`, `hcurve()`, the builder, Fill from the Fit page and the live workbook |
| L34 | The rest of L34 | A simulation's PSA, DSA and scenarios with outcomes in their own units (D391). | Done (round 3) |
| 72 | The live Excel model's open points | (1) A general population's table by sex for a cohort model's risk of death or utilities, taken with the cohort's share of men and mixed by the share of each sex still alive, in the engine and the workbook (option B; "2b is fine because we are both detailed strong and also ethics or right"). (2) Resources in a simulation that is not constrained refused in plain words, as the workbook does. (3) R's four rejection draws (gamma, beta, Poisson, binomial) ported to the macro, and streams for patients who share resources; kept as the sheets say: the two-way PSA's probabilities as PExEasy's numbers, a simulation's threshold to 1e-6 and the refusal of circular calculations. | Done: (1) and (2) in round 4 (D393, D392); (3) in round 4c (D396): R's draws by rejection in the macro, from R's state before each changed draw, seeded draws from their seed's stream, shared patients' own streams; Poisson-gamma event times stay replay-only |
| L39 | The UK's EQ-5D-5L value set of 2026 in `pex_eq5d()` | If its licence and form allow (NICE adopted it in August 2026, and the utility norms use it); the 5L to 3L mapping and other countries' sets after the release, as users ask. No national unit costs shipped (L46). | Done (round 5, D394): `"uk_5l"`, Rowen et al. (2026), all 3125 states as EuroQol's table; EuroQol: "free to use by anyone" |
| T8, T9, L37 | The data checks | Before the testing pass, as they change data the tests then check. | Done (round 6, D395): the reference cases and thresholds checked (T8, L37), the price data rebuilt, unchanged (T9) |
| L39 | The EQ-5D-3L to 5L mapping | NICE's interim methods statement of 27 August 2026 asks for EQ-5D-3L answers mapped to the UK 5L value set (the NICE DSU's mapping, Hernández Alava et al. 2023, its April 2026 release with the value set of Rowen et al. 2026). Your choice, 31 December 2026 ("Build"): before the testing pass, if its licence allows. | Done (round 9, D401): `pex_eq5d_map()` and the app's EQ-5D tool, the UK's columns of the DSU's tables built in, other countries' from the DSU's table given; the DSU's own R function gives the same results exactly |
| L49 | The NICE DSU's EQ-5D mapping tables shipped | Option (a): the UK's columns, the values unchanged, with the citation, as eq5dsuite and eq5d ship them (the DSU states no licence). | Done (round 9, D401): inst/pexeasy/eq5d_map_uk.rds, listed in inst/COPYRIGHTS |
| 256 | Interactive value dossiers | Your choice, 31 December 2026: now, after round 9, before the testing pass; option (a), one web page file without scripts, as the report, the reason for that given up front ("1a with reason upfront for so"): sections that open and close, the model's parts written in from the model, and the results for other inputs switched by buttons of HTML alone; the Present page's link for re-running the model. | Done (round 10, D402): `pex_dossier()`, the model's `dossier` rows (page 8 of the app) and Save and export's card; one page without scripts, the reason at its top, the inputs' buttons made of HTML and CSS alone |
| T30, T22 | The survey's recount and the drafts of the reports | Once the last feature is in; you send the reports at the release. | Done: T22's drafts (round 6, dev/reports/); T30, the recount, on 31 December 2026 (section 2) |
| D19 | Parameters linked to cells of a workbook | The user's own workbook's cells (or names) give parameters their values, standard errors and DSA ranges, read again on demand, the values its formulas last computed included; in R and the app. | Done (round 11, D403): `pex_update_from_xlsx()` and the model's `cell_links` rows; the app's panel Cells of a workbook |
| M14 | Breakpoints | A step-by-step simulation stops when a formula becomes true; with the formula debugger, pause, step and inspect. | Done (round 12, D404): `pex_simulation_step(at =, when =)` and the card Run step by step |
| M29 | Two edited copies of a model merged | Against their common original, row by row, conflicts listed; files only, no server. | Done (round 13, D405): `pex_merge()` and Save and export's card Merge two edited copies |
| K14, L52, H37 | Three small ones | The live workbook's PSA with 95% intervals and the probability of a positive net benefit; memory in pex_profile(); R functions run before or after each PSA sample or simulation run. | Done (round 14, D406): the live PSA's 95% intervals by PERCENTILE(); memory in `pex_profile()`; `pex_run_psa(draws =)` |
| C31 | Batches that start when full, and splitting | Patients gathered until a batch is full, served together and separated again; in the live workbook's macro where feasible. | Done (round 15, D407): resources of kind batches and the reactions' action join, in the live workbook's macro too |
| C41 | Continuous flows inside a simulation | Values that change by formulas of their rate between events, with events when they cross a level. | Done (round 16, D408): resources of kind stock, fed by an inflow and drained by an outflow, exactly, in the live workbook's macro too; a rate that is any formula of the level left out |
| C38 | Patients who move during a run | Patients who travel between places during a simulation, the time of each trip from the roads of access to care. | Done (round 17, D409): a patient's place as an item and the minutes between places by lookup() of a table made by pex_travel_table(), in the app's Access to care and the live workbook's macro too; continuous movement across a map left out |
| L13 | Submodels drawn inside one another | The app draws a tree's linked subtrees and a tree in front of a Markov model as one picture, opened level by level. | Done (round 18, D410): pex_diagram_svg() opens linked subtrees level by level and draws a tree in front with the Markov states; the app's Transitions page puts a saved tree in front; a fix to linked subtrees found on the way |
| A18 | Number ranges in network tables | A network's probability rows for ranges of a number parent, and rows shared as in a decision diagram. | Done (round 19, D411): rows for several states and number ranges, the most specific winning, in the live workbook too |
| F08 | Reinforcement learning on simulations | Q-learning with a patient-level simulation as its environment, the policy checked against simulated outcomes. | Done (round 20, D412): decide() in simulations' formulas, pex_rl() learning each strategy's choices and checking them with common random numbers, in the app too |

### Trees and cohort models

| # | Feature | What users get | Status |
|---|---|---|---|
| 1 | A decision tree followed by a Markov model | The tree covers the first weeks, such as an acute event; its end branches start people in the Markov model's states. | Done |
| 2 | Diagnostic tests and screening | Sensitivity, specificity and prevalence build the true and false positive and negative branches; tests in a row; screening every few years with a not-yet-detected state. | Done |
| 3 | A Markov model run person by person | Each person keeps a history, such as the number of past events, instead of many tunnel states. | Done |
| 4 | Cycles that change length | Weekly cycles in the first year and yearly cycles after, for example. | Done |
| 5 | A cohort with a mix of ages and sexes | Give the mix; the tool runs and weights the groups. | Done |
| 6 | A state-transition model from a partitioned survival model's patient data | The cross-check that NICE's technical support document 19 recommends. | Done |
| 76 | A rollback view of a tree | Each node of the tree's diagram shows its expected cost, outcome and probability. | Done |
| 105 | Copy, paste and append subtrees | Branches of a tree copied and attached elsewhere in the tree editor; 6 tools (A08). | Done |
| 106 | More decision-tree analysis | Bayes' revision, logic nodes, linked subtrees and several decisions in one tree; 2 or 3 tools each (A04, A07, A10, A12). | Done |
| 131 | Independent probabilities combined | A formula function that combines independent probabilities, 1 - (1 - p1)(1 - p2); survey B10. | Done |
| 132 | Tree editing and risk profiles | A node inserted between a node and its branches, and each option's risk profile (the chance of each payoff); survey A09, A28. | Done |
| 137 | Cycle lengths that change within a model | Such as monthly cycles in the first year and yearly cycles after; survey B13. | Done |
| 146 | Markov decision processes (optimal policies) | Survey A16, F08. The best strategy in each state at each cycle of a Markov cohort model at a threshold, by backward induction, with its value against each strategy followed throughout and a policy map: `pex_mdp()` and the card *Best policy* (D365). | Done |
| 183 | The best choices as a table and a reduced tree | The best option at each decision node (survey A24). | Done |
| 184 | Decision rules and risk attitudes | Maximin, maximax and minimax regret, and certainty equivalents from a risk tolerance (survey A26, A27). | Done |
| 185 | Summation nodes and probabilities that need not add up to 1 | Nodes whose branches all happen (survey A06, A11). | Done |
| 186 | Label nodes, collapsed subtrees and zoom in tree diagrams | With values in the labels (survey A05, L20, L21). | Done |
| 187 | A lifetime horizon from the cohort | The horizon at which nearly everyone has died, and a stopping rule (survey B14). | Done |
| 207 | Exact time in each state for models of rates | Survey B04. With yearly rates, each cycle's time in each state integrated exactly (the exponential of an augmented matrix) instead of a half-cycle correction: continuous-time results on the cycles. | Done |
| 219 | Logic nodes in trees | Survey A04. A node kind whose branches carry conditions, the first true one taken, instead of probabilities of 1 and C. | Done |
| 220 | A stopping rule written as a formula | Survey B14. The horizon ends at the first cycle where a condition of your own on the trace holds, beside the share alive. | Done |
| 248 | Nested submodels | Survey L13. Submodels shown at several levels, beyond linked subtrees. | Done |
| 262 | POMDPs and reinforcement learning | Policies when the true state is hidden and only test results are seen (`pex_pomdp()`, a partially observable Markov decision process), and policies learned by simulation (`pex_rl()`, reinforcement learning), in the card *Best policy* (D373). | Done |
| 144 | Bayesian networks and influence diagrams | Survey A13 to A15, A17 to A20, F12. Networks of chance nodes (tables, noisy-OR, noisy-MAX) whose probabilities update with hard or soft evidence, exactly, also for each case of a file; influence diagrams with decisions, values, options that cannot be chosen and decisions that reveal a node, solved for the best policy, with a PSA; networks learned from data (BIC or BDeu); the page *Networks and influence diagrams* (`pex_network()` and others, D376). | Done |

### Patient-level simulations

| # | Feature | What users get | Status |
|---|---|---|---|
| 44 | Patient histories | A timeline of each sampled patient's events (a swimmer plot), to check and explain the model. | Done |
| 45 | More in the builder | Shared resources and queues, characteristics that change over time, treatment sequences. | Done |
| 46 | The spread of outcomes per patient | Percentiles of each patient's costs and QALYs, not only means. | Done |
| 92 | An open population in simulations | From the tools comparison: patients who arrive over time, as in Simul8 and simmer; PExEasy's simulations start everyone at time 0. | Done |
| 107 | Resource and queue statistics | Use, waiting times and queue lengths of shared resources in simulations; 5 tools (K12). Built (D339): each strategy's units in use on average and at most, the share in use, the mean and longest queue, the patients who queued and their waits, from the base case, in the app, the report and the workbook. | Done |
| 117 | Resource capacity that changes over time | A shared resource whose units change on a schedule; survey C28. Proposed on 26 Dec. Built (D347, 11.232): *Units over time* (`schedule`), applied by the engine at set times outside the patients' events; rises serve the queue one by one, falls take only freed units. | Done |
| 136 | Simulation queues: warm-up, costs and priorities | A warm-up period for resource statistics, costs of resource use, and priorities in queues; survey C32, K13, C29. | Done |
| 188 | Resource use over time | Units in use and queues each period of a simulation, for capacity planning (survey C34). | Done |
| 189 | Leaving a queue after a wait | Patients who stop waiting for a resource (survey C30). | Done |
| 221 | Time units and a start date for simulations | Survey C06. Simulation times in days, weeks or months, and results by calendar date. | Done |
| 222 | Batches of patients | Survey C31. Patients seized and released as a group, such as a group session, through the engine's batch functions. | Done |
| 223 | Two simulations joined into one | Survey C36. The events and items of two simulations combined with prefixes, for several diseases at once. | Done |
| 246 | Pre-emption in queues | Survey C29. A higher-priority patient interrupting a lower one, who keeps the rest of their time: a change to the engine's compiled queue. | Done |
| 247 | Cohort and individual parts in one model | Survey C42. A cohort model handing people to a simulation, or events added to a Markov model. | Done |
| 249 | A simulation built from an event log | Survey L17. Events and the times between them taken from records of patient, activity and time; visit records already give Markov transitions. | Done |
| 145 | System dynamics, access to care and continuous values (without transmission) | Survey C37 to C41. Your choice, 27 December 2026: built without any transmission part. System dynamics models: stocks, flows, delays, smoothing, lookups, stratification by named dimensions, costs, effects and PSA (`pex_sd_model()`); access to care: travel times on road networks, facilities within capacities, the best sites, regions and maps (`pex_access()`); values that change continuously between a simulation's events, with threshold events (`level_at()`, `time_to_level()`); the pages *System dynamics* and *Access to care*; examples of a waiting list, a chronic disease and kidney disease (D378). Transmission models: never. | Done |
| 252 | Linked people in a simulation (without transmission) | Survey C23. Households, or patients and their carers: the setting `group_item`, functions that read the others in reactions and the action `"signal"`, with spillovers such as carers' quality of life; the example `carers_sim` (D378). Transmission between people: never. | Done |
| 254 | Saving and resuming a running simulation | Survey C33. A run saved part way to a file of plain data and resumed later, with the same results as a run without a stop (`pex_simulation_save()`, `pex_simulation_load()`, D375). | Done |
| 258 | Inputs changed while a simulation runs | Survey L24. An option: a parameter or item changed at a set time for every patient still in the simulation (*Changes at set times*), or while a run is paused, kept as such a change; models without changes run as before (D375). | Done |
| 260 | Pausing a running simulation | Survey M15. A run started, stepped event by event, to a time or to a patient, its queue, patients' values and resources seen as it goes, and finished (`pex_simulation_start()` and others; the card *Run step by step*, D375). | Done |

### Inputs, data and formulas

| # | Feature | What users get | Status |
|---|---|---|---|
| 12 | Expert elicitation | Experts give a best guess and a range, or place chips in bins (the SHELF method); the tool fits a distribution and pools the experts. | Done |
| 14 | A converter for common numbers | Rates and probabilities over any time span, odds ratios and relative risks applied to a baseline risk, median survival to a rate. | Done |
| 63 | Population utility norms of more countries | Quality of life that falls with age outside the UK; norms of 8 more countries (D281). | Done |
| 64 | EQ-5D value sets | Utilities from EQ-5D answers for many countries, and mapping between the 5L and 3L versions. | Done |
| 65 | Cost-effectiveness thresholds by country |  | Done |
| 66 | Disability weights of the Global Burden of Disease | Needed for item 21; terms of use to check. | Done |
| 67 | Unit costs by country | Licences and yearly updates to check. | Done |
| 75 | Ireland's reference case (HIQA) | From its 2025 guidelines; its site was down on every try. | Done |
| 77 | More reference cases | India, Thailand, Brazil, South Korea, China, Norway, Belgium, Poland, Colombia and others; 20 HTA bodies in all (D328). | Done |
| 80 | An input updated with new data | A prior and new counts give the updated distribution (beta-binomial, gamma-Poisson). | Done |
| 85 | Death from other causes with the disease removed | Cause-deleted life tables. | Done |
| 94 | Lookup tables with interpolation | `lookup()` reads between rows by straight lines, not only steps; 7 tools (D12). | Done |
| 99 | User-defined functions in formulas | A function written once in the model and used in many formulas, inside the formula sandbox; 4 tools (D06). | Done |
| 116 | Gamma and trigonometric functions in formulas | `gamma()`, `lgamma()`, `beta()` and the trigonometric functions; survey D05. Proposed on 26 Dec; building. | Done |
| 135 | Decimal commas | A setting that reads 0,5 as a half; survey D17. | Done |
| 192 | Transition probabilities from patient records | Counts of moves between states at visits made into probabilities with Dirichlet uncertainty (survey L17). | Done |
| 195 | Tables with several columns | Lookup tables by two values, such as age and sex (survey D14). | Done |
| 208 | Matrix functions in simulation formulas | Survey D04. solve(), det(), chol(), crossprod() and a matrix power beside %*%, t() and diag(). | Done |
| 224 | Parameters that are vectors | Survey D03. A parameter holding a vector, read by index in formulas; lookup tables with two keys already cover most uses. | Done |
| 225 | Tables with several value columns | Survey D14. A table read by column name, such as costs by age for several resources. | Done |
| 255 | Automatic names for inputs | Survey D11. Met by design: every input and output in PExEasy has a name, and the builder names the inputs it makes from the labels of states and strategies. | Done |

### Costs and outcomes

| # | Feature | What users get | Status |
|---|---|---|---|
| 15 | Drug costs from dosing | Dose by weight or body surface area with the spread of patients' sizes, vial sizes, wastage or vial sharing, dose intensity, schedules such as every three weeks, stopping rules. Needed in most cancer models. | Done |
| 16 | Resource use times unit cost tables | How often each item is used in each state, times its price, gives the state's cost with a breakdown. | Done |
| 17 | Productivity and informal-care costs | Lost work time and unpaid care, with payer and societal results side by side. The Netherlands requires the societal view. | Done |
| 18 | Discounts and managed entry agreements | Confidential discounts, free doses after some cycles, refunds for non-responders, caps. | Done |
| 19 | A price drop when a patent ends | Generic prices from a chosen year in the cost-effectiveness analysis. | Done |
| 20 | Outcomes counted in plain units | Strokes, hospital stays, cases detected; cost per event avoided; a cost-consequence table. | Done |
| 21 | DALYs (disability-adjusted life years) | Cost per DALY averted, as WHO and many low- and middle-income countries use. | Done |
| 22 | Cost-benefit and return on investment | Benefits in money, the benefit-cost ratio and the payback year, for public health programmes. | Done |
| 23 | Extended cost-effectiveness analysis | Out-of-pocket and catastrophic spending averted, by income group. | Done |
| 24 | Health displaced by the budget impact | QALYs lost elsewhere at a chosen threshold; a flag for NICE's 20 million pound budget impact test. | Done |
| 25 | Multi-criteria decision analysis | Scores and weights on criteria beyond cost-effectiveness. | Done |
| 26 | Number needed to treat and absolute risk reduction | At chosen years, from the model's results. | Done |
| 71 | Headroom for early HTA | The highest price that could ever be cost-effective. | Done |
| 78 | Confidential values | Inputs marked confidential, such as a discounted price, are hidden in the links, reports and files that are shared. | Done |
| 79 | Discount rates in several steps | Schedules such as the UK Green Book's falling rates. One change after some years exists. | Done |
| 81 | An eligible population funnel | Population, prevalence, diagnosed and treated give the yearly numbers of people. | Done |
| 82 | Market uptake curves | S-shaped or other uptake over the years gives the yearly market shares. | Done |
| 83 | The distributional analysis for other countries | Each group's baseline health for countries other than England. | Done |
| 84 | Severity rules of other agencies | The Netherlands' reference value from the burden of disease, Norway's absolute shortfall. | Done |
| 126 | A strategy left out of the analyses | A strategy kept in the model but left out of every analysis; survey J17. | Done |
| 182 | A minimum effect and a maximum cost in the choice of strategy | Constraints beside the threshold (survey J18). | Done |
| 191 | A carbon footprint | Emissions from the costs or resources, as an outcome (survey J26). | Done |
| 234 | Benefit-risk with uncertain weights | Survey J25. Stochastic multicriteria acceptability analysis (SMAA) beside the MCDA. | Done |

### Survival curves and fits

| # | Feature | What users get | Status |
|---|---|---|---|
| 27 | Fits with patient characteristics | Age, sex and others as covariates, for adjusted curves and simulations' patients. | Done |
| 28 | A test of proportional hazards | A test and plot that justify a hazard ratio or separate fits. | Done |
| 29 | Piecewise exponential fits | A constant hazard between chosen times. | Done |
| 30 | Long-term data or expert opinion in the extrapolation | Survival at 10 years kept near a registry value or an expert's range; the trial's curve blended into registry data. | Done |
| 31 | Relative-survival fits in the app, with cure | Curves fitted on top of the general population's mortality. | Done |
| 32 | Adjustment for treatment switching | For trials where control patients switch to the new drug (NICE's technical support document 16). | Done |
| 33 | Curve uncertainty by resampling patients | The bootstrap, beside the normal approximation. | Done |
| 34 | A survival model selection report | Fit statistics, plots, survival at 5, 10 and 20 years and mean survival per curve, in one Word section, as NICE's technical support document 14 asks. | Done |
| 98 | Survival predictions for covariate profiles | A fitted model's curves for chosen patient profiles, plotted and used as model curves; 5 tools (E37). | Done |
| 118 | Survival curves with their PSA band | Fitted or modelled survival curves drawn with the band of their PSA samples; survey E36. | Done |
| 119 | Fit diagnostics | A table of each fit's parameters with 95% intervals, residual plots and the hazard ratio over time from fitted models; survey E45, E34, E43. | Done |
| 120 | Accuracy of reconstructed patient data | The reconstructed Kaplan-Meier curve against the digitised one: a plot, the largest gap and other error measures; survey E51. | Done |
| 122 | Delayed entry and case weights in survival fits | Left-truncated data and weighted fits (such as after matching), with robust standard errors; survey E20, E23. | Done |
| 134 | Spline knots chosen | The knots of a spline fit placed where the user says; survey E12. | Done |
| 138 | Multi-state fits beyond three states | Transition models fitted from multi-state data of any structure; survey E28. | Done |
| 141 | Generalised F fits | The generalised F distribution among the survival fits; survey E11. | Done |
| 147 | Bayesian survival fits | Survey E03. A random-walk Metropolis sampler on PExEasy's own likelihoods, with priors you set, that runs in the browser too, without Stan or JAGS (D364). | Done |
| 155 | Effects on a fitted curve's shape | The group or covariates also change a fitted curve's shape: dependent models without proportional hazards (survey E19). | Done |
| 156 | Cure fraction links and covariates | Probit and log-log links, and covariates on the cure fraction (survey E16). | Done |
| 157 | Values held fixed and starting values in fits | A shape or a known effect held at a value; starting values for hard fits (survey E24). | Done |
| 158 | Interval-censored events | Events seen only between two visits fitted as such (survey E21). | Done |
| 159 | Fractional polynomial survival curves | Curves from the coefficients of a fractional polynomial network meta-analysis, in formulas (survey E57). | Done |
| 160 | The general population's expected survival | A matched general population's survival drawn over fitted curves (survey E26). | Done |
| 161 | Extrapolations and their draws exported | A fitted curve's survival and its draws written to a file for another model (survey E47). | Done |
| 162 | Survival and multi-state data reshaped | Progression and death times as one row per possible move, and back (survey E52). | Done |
| 163 | A cure curve's hazard, quantiles and mean | From given parameters (survey E55). | Done |
| 164 | Hazards from survival tables | A Kaplan-Meier table turned into a hazard table (survey E62). | Done |
| 165 | An odds ratio applied to a curve | A curve from a reference curve and an odds ratio (survey E68). | Done |
| 166 | Censored data simulated from a curve | Synthetic trial data from a fitted or given curve (survey E78). | Done |
| 167 | Partitioned survival over all curve combinations | Every pair of progression-free and overall survival curves run at once (survey E73). | Done |
| 169 | Multi-state fits checked against the data | Aalen-Johansen state occupancy against the fitted model's, and each way out's cumulative incidence (survey E35, E44). | Done |
| 170 | Contrasts of standardised curves | Differences and ratios of standardised curves, with intervals (survey E38). | Done |
| 209 | Poly-Weibull survival fits | Survey E14. A sum of two or more Weibull hazards, such as one per cause, fitted and used as a curve in formulas. | Done |
| 210 | Survival distributions of your own | Survey E15. A hazard written as a formula with its parameters, fitted to data by maximum likelihood and used as a curve. | Done |
| 211 | Right-truncated survival data | Survey E22. Fits to data seen only when the event happened before a date, beside the delayed entry already there. | Done |
| 226 | Competing risks as a mixture model | Survey E27. The probability of each cause and the time to it given that cause, fitted together. | Done |

### Sensitivity, PSA and value of information

| # | Feature | What users get | Status |
|---|---|---|---|
| 13 | A distribution calculator with a picture | From a mean and SD, an interval, a median and IQR, or events out of n; the distribution's shape is drawn before it is used. | Done |
| 35 | The probability of being cost-effective at each price | From the probabilistic analysis, with the value-based price at each threshold. | Done |
| 36 | Which inputs drive the uncertainty | A regression on the probabilistic analysis's samples. | Done |
| 37 | The value of information per scenario and per subgroup | EVPI and EVPPI for each scenario and subgroup. | Done |
| 38 | The value of a trial with a survival endpoint | The EVSI of a trial that follows people for a chosen time. | Done |
| 39 | The value of implementation | What getting everyone onto the best option is worth. | Done |
| 40 | Structural uncertainty | Weighted scenarios, such as other model structures, averaged inside the probabilistic analysis. | Done |
| 41 | Uncertainty for the distributional analysis | The distributional analysis repeated over the probabilistic samples. | Done |
| 42 | Better samplers | IMIS and MCMC for calibration, Sobol points for the probabilistic analysis. | Done |
| 91 | Truncated gamma and lognormal distributions | From the tools comparison: six surveyed tools truncate more than the normal distribution. | Done |
| 93 | Plots of the distribution of simulated outcomes | Histograms or densities of the PSA's costs, QALYs and net benefit per strategy; 9 of the 26 surveyed tools document them (H43). | Done |
| 95 | Density, cumulative and quantile functions in every formula | `dnorm()`, `qgamma()` and the like in cohort formulas too, not only in simulations; 7 tools (H04). | Done |
| 96 | Multi-way sensitivity analysis over a grid | Three or more parameters varied together over a grid of values; 5 tools (G03). | Done |
| 97 | A spider diagram | The outcome as each parameter moves from its low to its high value, one line per parameter; 4 tools (G05). | Done |
| 100 | The number of PSA samples set by a target precision | Sampling stops when the net benefit's standard error, or the CEAC, is within a chosen tolerance; 4 tools (H34). | Done |
| 101 | Net benefit plotted across willingness to pay | Each strategy's expected net benefit against the threshold; 2 tools (H42). | Done |
| 102 | Scatter plots of sampled inputs against outputs | Which inputs drive the PSA's results, seen sample by sample; 3 tools (H45). | Done |
| 109 | Discount rates in the one-way analysis and PSA | As 2 of the surveyed tools do (G16). | Done |
| 121 | A distribution fitted to data for a parameter | Sample data (such as patients' costs) fitted by candidate distributions, compared, and the chosen fit put into a parameter; survey E74. | Done |
| 123 | Constraints between sampled parameters | PSA samples kept in order where they must be, such as a worse state's utility below a better one's; survey H14. | Done |
| 124 | PSA of chosen inputs; inputs behind extreme results | A PSA that samples only chosen parameters, and a comparison of the inputs of the most extreme samples with all; survey H23, H52. | Done |
| 125 | DSA from the drivers; inputs that move together | The one-way analysis set up from the main drivers, and parameters linked to move together in it; survey G13, G14. | Done |
| 127 | Value of information extras | Checks of the regression fits behind the EVPPI and EVSI, the expected value of individualised care, and nested Monte Carlo EVPPI as an exact check; survey I15, I28, I10. | Done |
| 133 | A one-page summary figure | The main results (plane, acceptability curve, tornado, value of information) on one page; survey H47. | Done |
| 142 | More EVSI methods | The EVSI by importance sampling, moment matching and a Gaussian approximation, beside regression; survey I18, I19, I20. | Done |
| 168 | Distributions and dependence fitted to several data series | Each column's distribution and their rank correlations, ready for the PSA (survey E75, E76). | Done |
| 171 | More EVPPI methods | A linear metamodel by choice and single-parameter binning (survey I08, I09). | Done |
| 172 | Value of information for estimation | The expected fall in an output's variance from learning inputs (survey I29). | Done |
| 173 | Calculations as inputs of sensitivity analyses | A calculation's EVPPI and its place among the PSA's drivers (survey H51). | Done |
| 174 | One- and two-way curves from the PSA | The expected net benefit as a function of one or two inputs, from the PSA's metamodel (survey G18). | Done |
| 175 | A stress test at extreme percentiles | Several inputs at their unfavourable percentiles at once (survey G11). | Done |
| 176 | The nearest valid correlation matrix | An inconsistent correlation matrix replaced by the nearest valid one (survey H16). | Done |
| 177 | Antithetic sampling | Mirrored PSA samples for smaller Monte Carlo error (survey H30). | Done |
| 178 | PSA samples filtered and outputs fitted | Results of a subset of samples, distributions fitted to an output's samples, chosen numbers of samples for slow analyses (survey K10, K11, L49). | Done |
| 179 | Endpoints resampled together | A bootstrap that refits several endpoints on the same resampled patients, keeping their correlation (survey H19). | Done |
| 215 | Low and high versions of tables in the one-way analysis | Survey G15. A table's low and high versions, such as a life table 20% lower and higher, as inputs of the one-way analysis and its tornado. | Done |
| 217 | Value of information by restructuring a tree | Survey I02. The value of knowing a chance node's outcome before choosing, found by moving the node before the decision, as decision-analysis software does. | Done |
| 227 | Copulas other than the Gaussian | Survey E76, H17. Clayton, Gumbel, Frank and t copulas for the PSA's dependence, fitted to data by Kendall's tau. | Done |
| 230 | Shifted distributions | Survey H08. A shift setting for a parameter's distribution; a calculation already gives the shifted values. | Done |
| 231 | Distributions made of others | Survey H09. Sums, compounds and splices of distributions as a parameter's distribution; calculations already give sums. | Done |
| 232 | A choice of random number generator | Survey H27. The generator of the cohort PSA chosen among R's; simulations keep theirs, which their streams need. | Done |
| 233 | Study designs of your own for the EVSI | Survey I22. In R, a design given as a function that simulates the study's data, its EVSI by regression on a summary of the data. | Done |
| 148 | EVPPI by MARS, BART or INLA | Survey I05 to I07. Three more methods of `pex_evppi()`, in base R so that the website runs them too: adaptive regression splines, Bayesian additive regression trees, and a Gaussian random field fitted by the SPDE approach for large groups (INLA's method without the INLA package) (D377). | Done |

### Calibration, optimisation and statistics

| # | Feature | What users get | Status |
|---|---|---|---|
| 43 | Calibrating a patient-level simulation | Patient-level simulations calibrated to their shares (D326). | Done |
| 68 | Cost-effectiveness alongside a trial | Patient-level costs and QALYs bootstrapped, adjusted for baseline, with an acceptability curve. | Done |
| 69 | QALYs from repeated EQ-5D measurements | The area under the curve, adjusted for baseline. | Done |
| 70 | The best set of programmes under a budget | League tables and expansion paths in the WHO-CHOICE style. | Done |
| 139 | A decision variable optimised | The value of a parameter (such as a screening interval or a price) that maximises net benefit within limits; survey F05. | Done |
| 180 | Convergence plots of a Bayesian calibration | Trace and autocorrelation plots (survey H21). | Done |
| 181 | Optimisation over the PSA and trade-offs | A decision variable optimised for the expected net benefit over the PSA, and the cost-QALY trade-off curve (survey F06, F07). | Done |
| 193 | Forecasts for the budget impact | Population or uptake projected from past years (survey F11). | Done |
| 194 | Transitions from a multinomial logistic regression | Fitted to patient records, as hesim's (survey E29). | Done |
| 212 | A fixed probability turned into a Weibull form | Survey F03. A formula function giving each cycle's Weibull probability that matches a fixed probability over a period, for a chosen shape, such as before calibrating the shape. | Done |
| 213 | Limits on outputs in the optimiser | Survey F05. pex_optimize() keeping only values whose QALYs, costs or other outputs meet limits, beside the budget. | Done |
| 214 | Regression models fitted to data | Survey F10. Linear, logistic and Poisson regressions (base R's glm()) of patient data, their coefficients and covariance put into the model as parameters, such as risk equations. | Done |
| 216 | Convergence statistics of MCMC calibrations | Survey H21. Gelman-Rubin R-hat and effective sample sizes beside the trace and autocorrelation plots. | Done |
| 228 | Statistics and tests of data in the app | Survey F09. Summaries, correlations and standard tests of an uploaded table. | Done |
| 229 | Smoothing and ARIMA forecasts | Survey F11. Exponential smoothing and autoregressive models (base R) beside pex_forecast()'s trends. | Done |

### Reports and results

| # | Feature | What users get | Status |
| 72 | A live Excel model | Every model type that formulas can express (trees, Markov, partitioned survival, a tree in front of a Markov model, sequences, budget impact, distributional CEA, severity weights, system dynamics, small Bayesian networks and influence diagrams, Markov decision processes) as Excel formulas that recalculate in Excel 2010 or later and LibreOffice; the DSA, PSA, two-way, threshold, scenario and subgroup analyses re-run by Excel's data tables, with the acceptability curve, the EVPI and the EVPPI by two of PExEasy's own methods; simulations, with resources and linked patients, by a macro that replays PExEasy's random numbers patient by patient, and their DSA, two-way, threshold, scenario and subgroup analyses by macros; access to care, reinforcement learning and POMDPs by macros; the macros' code also on a sheet as text. Where PExEasy's method cannot be copied, an alternative whose numbers differ, said so in the workbook: a simulation's PSA run again with the base case's random numbers, and the EVSI by the Gaussian approximation (the owner, 30 December 2026). Built on 29 and 30 December 2026 in stages 1 to 10c (D384, D385), checked cell by cell in LibreOffice; opened in Excel at T11. Its open points were done on 31 December 2026 (D392, D393, D396). | Done |
|---|---|---|---|
| 47 | Any plot downloaded as PNG, SVG or PDF | At publication size. | Done |
| 48 | Plots restyled | Titles, strategy names, colours and axis ranges. | Done |
| 49 | PowerPoint slides of the key results |  | Done |
| 50 | Submission tables | Results laid out as in NICE's company submission template, then other agencies'. | Done |
| 51 | A plain-language summary | For patients and the public. | Done |
| 52 | A model imported | From an Excel template, CSV files or heemod. | Done |
| 53 | More checklists filled in | Philips and AdViSHE, beside CHEERS 2022. | Done |
| 112 | A formula plotted over time | Any formula of the model (a transition, a curve, a cost) drawn over the time horizon for each strategy; survey K16. Proposed on 26 Dec; building. | Done |
| 140 | Results kept with the model | Results saved in the model file and shown again when it is opened, without rerunning; survey K15. | Done |
| 149 | Zoomable, interactive charts | Survey K18. Done without a charting library: drag over any app plot to zoom, double-click to reset (item 204), with the readout line under each plot. | Done |
| 190 | Statistics of one's choice | Medians, shares above a value and other statistics of simulation outputs (survey K08). | Done |
| 201 | A chart builder | Any variable in a chart of one's choice (survey K16). | Done |
| 202 | Report templates | Text of one's own with placeholders filled with the results (survey K23). | Done |
| 203 | Results precomputed for others | Results for combinations of inputs in a file others can browse (survey K32). | Done |
| 204 | Zoom by dragging on plots | Without a charting library (survey K18, item 149). | Done |
| 235 | Results as JSON for other software | Survey K28. Every table of results in one JSON file for dashboards and scripts. | Done |

### The app and sharing

| # | Feature | What users get | Status |
|---|---|---|---|
| 54 | The model drawn with the mouse | States and arrows added on the diagram; a click on an arrow sets its probability. | Done |
| 55 | Formula help while typing | Names suggested, mistakes underlined, the value shown. | Done |
| 56 | A map of where each input is used | The formulas and results that each parameter feeds. | Done |
| 57 | Notes and review comments on any row | A reviewer's points and their answers, kept in the model file. | Done |
| 58 | Named versions | Versions kept under names, with two versions' results side by side. | Done |
| 59 | Units on inputs | Months or weeks typed in, converted by the tool. | Done |
| 60 | A phone and tablet layout; a dark mode |  | Done |
| 61 | Works offline after the first visit | Helps where the internet is slow. | Done |
| 62 | A teaching mode | Guided exercises with checks, for courses. | Done |
| 73 | The "i" buttons with referenced definitions | Short definitions with references behind each term. A glossary exists. | Done |
| 110 | A home page that shows the tool | The website opens on a product page rather than the package's README: the app's results, how it works, the four kinds of model opening examples, what was checked; with pages of every feature, of the examples (each opens in the app) and for R users. Your request, 26 Dec. | Done |
| 266 | The website's story | A side chat's work, live on 30 December 2026 on the owner's word: the home page tells what PExEasy does, with the live Excel model at the front; a Why page sets the ways a model can be built today and what published papers say of them beside what PExEasy does about each, with its sources; PExEasy is shown as a tool of Indian PharmacoEcoNomics (IPEN), its logo before the title, a line in the footer and a picture for link previews. Notes in dev/side-homepage*.md; the owner's next website session starts from dev/side-homepage-handoff.md, and the launch video waits for a permission the owner has asked for. | Done |
| 111 | Follow one simulated patient | A simulated patient's events, their times and outcomes, step by step, to check and explain a simulation; survey M15, M14. Proposed on 26 Dec; building. | Done |
| 113 | Find and replace across formulas | One name or number changed in every formula at once, with a preview; survey L19. Proposed on 26 Dec; building. | Done |
| 114 | Ready-made model pieces | Common pieces (death from other causes, a tunnel of states, a waning effect, an adverse event) added in one click; survey L14. Proposed on 26 Dec; building. | Done |
| 115 | Version history in the browser | Earlier versions of a model kept in the browser, to compare and go back to; survey M25. Proposed on 26 Dec; building. | Done |
| 128 | Transparency of a model's workings | Each cycle's transition matrix and calculations on screen, expected-value checks saved with the model, and one R script that reruns every analysis and the report; survey M09, M19, M20. | Done |
| 129 | A presenter view | Chosen inputs as sliders with the results updating live, for meetings with stakeholders; survey L23, L25, L26. | Done |
| 130 | Own pieces and templates; inputs from another model | Pieces and templates of one's own kept in the browser, and chosen inputs imported from another model file; survey L14, D15. | Done |
| 196 | The cohort's movement animated | Each state's share over the cycles on the diagram, with play (survey L27). | Done |
| 197 | Run on demand | The base case run by a button for large models (survey L47). | Done |
| 198 | A watch window | Chosen values and results kept in view while editing (survey M08). | Done |
| 199 | Colours for inputs and outputs in the tables | Uncertain inputs, formulas and results told apart (survey M11). | Done |
| 200 | Stepping through a run | Previous and next through a cohort's cycles and a patient's events (survey M15). | Done |
| 218 | A front end designed by the modeller | Survey L25. The Present page's inputs, labels and text chosen by the modeller and saved with the model, and a link that opens straight there, for users who should not see the build pages. | Done |
| 236 | Pieces that cannot be changed | Survey L14. Sealed pieces and templates that others reuse as they are. | Done |
| 237 | More ready-made pieces | Survey L15. A screening programme, treatment stopping rules, tunnel states and others in the Pieces dialogue. | Done |
| 238 | Buttons on the Present page | Survey L23. Buttons that run the PSA or switch scenarios in a meeting. | Done |
| 239 | Questions for stakeholders | Survey L26. Questions on the Present page whose answers are saved to a file. | Done |
| 240 | Simulated patients animated | Survey L27. A simulation's patients moving between states on the diagram over time. | Done |
| 243 | Rules shown on the event diagram | Survey M10. Each event's reactions drawn on the simulation's diagram. | Done |
| 244 | A formula debugger | Survey M14. A formula's parts evaluated at a chosen cycle or patient; the formula over time already exists. | Done |
| 245 | Who changed each version | Survey M25. A name kept with each saved version and shown with its changes. | Done |
| 250 | Units checked through formulas | Survey M04. Units on every input and each formula checked for consistent units. | Done |
| 251 | Password-locked model files | Survey M32. Save locks the model file with a password in the browser; `pex_write_json()` and `pex_read_json()` take `password`, with openssl in Suggests (D372). | Done |

### Speed and the code

| # | Feature | What users get | Status |
|---|---|---|---|
| 87 | Several browser workers for long simulations | A simulation's PSA in up to 4 browser workers (D331). | Done |
| 90 | The engine's patient counter `i` named `pat_i` |  | Done |
| 103 | Documented run times | An article with timings of the examples in R and on the website; 10 tools document theirs (L53). | Done |
| 241 | Simulations on a cluster from R | Survey L43. run_sim_parallel() using the future plan you set, such as a cluster; R only (item 143 keeps servers out of the website). | Done |
| 242 | Where a model spends its run time | Survey L52. The time each formula and analysis takes, for slow models. | Done |
| 263 | A repository others can use | AGENTS.md, a contributing guide, a code of conduct and a pull request template; notes under dev/ with one file per decision; the function index kept by a script; pull requests into main checked by the website's build (D379, D380). | Done |
| 264 | UK spelling | UK English with -ise in the app, its help and messages, the reports, the website, the comments and the records; code names, proper names and published titles kept; a check of the lines each change adds (D382). | Done |
| 265 | The credit note as on IPEN.Page | "PExEasy was made by Claude, under the ideas of the Lab of Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology, All India Institute of Medical Sciences, Jodhpur" on the About card, the About article and the README (D383). | Done |
| 86 | A faster R engine for large probabilistic analyses | Profiled on 30 December 2026, no change: every cohort example's base case runs in under 0.1 s and its 5,000-sample PSA in under 3.5 s, and a 600-cycle model's 2,000-sample PSA takes 2.6 s with no line of the engine above 10% of the time. Working on a tunnel's occupied cycles only gave identical numbers but no steady gain, as R copies the columns it narrows to; compiled code would break the one source of the two builds. | Done |
| 88 | The largest code files split | On 28 December 2026 (D381), the five files over 4,000 lines became 23 files of at most about 2,100 lines, moved whole and checked by fingerprints. On 30 December (D388), the app's server and page functions were split inside: five parts of the server and three of the page, each running in the function's own environment by with(). The four files of 2,600 to 3,700 lines were split in two. The parse trees, the page's HTML and the package's namespace are identical before and after. | Done |

### Learning and support

| # | Feature | What users get | Status |
|---|---|---|---|
| 205 | An operations example | A clinic's patient flow (survey N27). | Done |
| 206 | A developer guide | How the code is laid out, built, tested and extended (survey N17). | Done |

### Gaps closed

| # | Gap | How it was closed | Status |
|---|---|---|---|
| L14 | Calibration refuses patient-level simulations | Closed: patient-level simulations are calibrated to their shares (item 43, D326). | Done |
| L25 | WARDEN's `extract_from_reactions()` fails on `qtimecov()`'s `function(.time)` | Corrected in PExEasy's copy: a function definition is kept as it is and not read inside (11.209). | Done |
| L28 | Utility norms are the UK's only | Closed: norms of 8 more countries (item 63, D281). | Done |
| L29 | The distributional analysis and the severity weights use England's numbers | Closed: other countries' baselines and other agencies' severity rules (items 83 and 84). | Done |
| L30 | Ten reference cases; Ireland's is missing | Closed: 20 HTA bodies, Ireland's included (items 75 and 77, D328). | Done |
| L36 | Prices, headroom and the value of implementation are not in the report, methods or R script | The report, methods and workbook take them, as the app has run them; the R script writes their calls as a template (11.204, D235). | Done |
| L38 | Simulations count every cost category | A simulation's cost outcomes have a perspective: the payer's leaves society's out of the totals, the patients and the years (11.205, D278). | Done |
| L40 | Cycles of different lengths in one run | Closed: cycles that change length within a run (item 137, D353). | Done |
| L43 | Relative survival curves are combined by hand | `pex_combine_relative()` rewrites a relative curve's formulas with the model's life table: survival times the population's, probabilities combined with its cycle's risk of death (11.207). | Done |
| L34 | A simulation's outcomes in their own units in its PSA, DSA and scenarios | Closed: the engine keeps each run's totals, so a simulation's PSA, one-way and scenario analyses give its outcomes of kind "other" with a direction, as the other model types do (round 3, D391). | Done |
| L44 | Treatment switching by RPSFTM only | `pex_ipcw()` adds inverse probability of censoring weights (switching at the ends of periods by logistic regression, apart at the moment of becoming eligible; stabilised by the share not yet switched; a weighted Cox model in base R), `pex_switching_bootstrap()` the bootstrap of RPSFTM, the two-stage method or IPCW, and the first two give the hazard ratio of their adjusted data; the fit page offers all three (D386). | Done |
| L45 | Plots restyled by colour only | `pex_plot_frame()` and the setting *Downloaded plots* give plots a title and axis ranges of one's own (11.206); plots without axes keep theirs. | Done |
| L42 | Covariate fits give curves at the average patient | Closed: the builder's simulations read every curve the Fit page fits at each person's age and characteristics (rounds 8 and 8d, D399, D400); for cohort models, `pex_fit_survival(standardize = TRUE)` gives standardised curves over the data's people (11.208). | Done |
| L47 | The builder makes no characteristics that change, nor queues | Closed: characteristics gained during a simulation, each person keeping their luck (round 2a, D390), and a place people wait for (round 7b, D398), on each event's own random numbers (round 7a, D397). More than one place, places that change over time, priorities and people who give up waiting are made on the simulation's pages after Create. | Done |
