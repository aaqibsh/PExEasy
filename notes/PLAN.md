# PEx Easy: where things stand, open questions and plan

Written 21 December 2026, at the pause you asked for after batch 10.63.
Section 1 says what is done, section 2 what comes next, section 3 holds
the questions with their options, pros and cons and your answers, section
4 the smaller points and your answers, and section 5 the full plan. Your
answers are also recorded in `DECISIONS.md` (D143, and a line "Answered
(D143)" at the end of each decision concerned); nothing is implemented
until building resumes. The detailed log stays in `progress.md`.
Section 6, added on 22 December 2026, sorts everything still due by how
urgent it is before version 1, with questions E1 to E5. Section 8, added on
25 December 2026, sorts what is still due by stratum and gives Claude's
view of what to add.

## 1. What is done

PEx Easy is an R package and a point-and-click app (on the desktop, and in
the web browser with nothing to install) for health economic models. It
includes WARDEN 2.0.6, by Javier Sanchez Alvarez, for patient-level
simulations, credited in the package, its citation and its website.

**Four kinds of model**

- Markov cohort models (people move between health states each cycle).
- Partitioned survival models (shares of people read off survival curves).
- Decision trees (chance events, no time).
- Patient-level simulations, through WARDEN (desktop only for now).

**Building a model**

- Tables for states, strategies, parameters, formulas and values, with
  undo and redo, renames that keep formulas working, and copies of
  strategies.
- Formulas are checked before anything runs and run in a closed box, so a
  shared model file or link can never run harmful code.
- Survival curves in formulas (7 distributions, cure models, splines),
  time spent in a state, waning treatment effects, lookup tables, starting
  shares and values per strategy, and (new in 10.63) states with two or
  more ways out (`competing_prob()`, `rescale_competing()`).
- Two views of one app: expert (everything) and guided (plain notes, the
  expert options out of sight). A step-by-step builder asks eight plain
  questions and makes a working Markov model from the answers.
- Page 6a for survival data: fit curves to patient data, make a curve
  from published parameters, read a Kaplan-Meier curve off a figure
  (click points or trace it by its color), rebuild patient data from a
  published curve (Guyot's method), hazard plots, observed survival to
  compare with.

**Analyses**

- Base case: costs, QALYs, life years, ICERs, the efficiency frontier,
  net benefit; results by time horizon, by health state, survival curves.
- Sensitivity: one-way (tornado), threshold, two-way maps, scenarios
  (and the PSA of a scenario), subgroups.
- Probabilistic analysis (PSA) with correlated parameters, sets of samples
  read from files, and a PSA made in other software; acceptability curves,
  expected loss, convergence.
- Value of information: EVPI, EVPPI (one parameter, groups, Gaussian
  process for large groups), EVSI, ENBS, their standard errors, and the
  population value.
- Budget impact (with its PSA and per scenario) and calibration of
  parameters to targets.

**Outputs**

- Model files (JSON), links that carry a whole model, R scripts, CSV
  downloads, one-file HTML reports, a methods text with equations, a list
  of changes between two versions of a model, a checklist of next steps,
  and warnings about common modeling mistakes.

**The web version**

- Runs entirely in the visitor's browser (Shinylive and webR): no install,
  no server, and models never leave the visitor's computer.
- Checked automatically in a headless browser against R: all checks pass
  (last run today, 108 s).
- Not yet public: the website is built by the site workflow when work is
  merged into `main`, and all of this work is on the development branch.

**Validation and quality**

- 7,345 numbers agree with WARDEN, heemod, hesim, flexsurv, flexsurvcure,
  survHE, dampack, BCEA, mgcv, voi and rdecision, and with published models
  (HIV: ICER 6,276; hip replacement: 2,199; Gidwani and Russell's
  tutorial), shown number by number in a validation article.
- 1,276 groups of tests with 10,042 checks. 54 groups fail, each
  explained in `progress.md` 5.1: slips in the tests themselves, tests that
  later agreed changes contradict, and one limit of a WARDEN function; none
  points to a problem in PEx Easy's code (question A1).
- `R CMD check` finds no problems in the package code (last run after
  10.57; the next run is at the testing step before the launch, D144).
- 142 decisions logged in `DECISIONS.md`, 20 built-in examples (13 of them
  from WARDEN's articles), 81 PEx Easy functions.

## 2. Immediately planned

With your answers in, the next steps are these (section 5 has the full
plan):

1. **The 67 test changes** of `progress.md` 5.1 (A1), which also bring
   the cost-effectiveness plane's line under the plot (change 53) and
   `[[` in simulation formulas (change 66), and unblock 9.12b, results
   over time for simulations. **Done.**
2. **Simulation models built on the web** (section 3, D): built, checked
   and saved in the browser, and run in the local version. **Done**
   (D146), with the note before a link is copied, the web check in the
   website's workflow and the test changes 68 to 76.
3. **Any other changes you want before going online:** section 6 gives
   my view, by urgency, and asks questions E1 to E5.
4. **The big tests, once** (D144): the full test suite, `R CMD check`
   (in place of 10.64), the web check and the full cross-check, then a
   code review; problems they find are fixed before your approval.
5. **The launch:** my view of the information the website needs; then
   you approve the web version, merge into `main` and turn on GitHub
   Pages. Contributors' names can stay out for now (D145).

Then, as updates: WARDEN's corrections (A2), the reports (A3),
simulations run in the browser, and the improvements of section 4.

## 3. Questions for you

Each question has options, pros and cons in plain words, and my
recommendation. Your answer goes under **Answer**.

### A. Work that is blocked

#### A1. May I make the test changes waiting in `progress.md` 5.1?

Your rules say a test may not be changed after the code is written without
your permission. Over many batches I have noted 67 such changes. Most are
slips in the test itself while the code is right (for example, a test
compares a value that carries a name with one that does not, so equal
numbers count as different). Some are tests that a later change you agreed
to contradicts (for example, a fixed list of the guided notes that a new
note breaks). Some are new tests for fixes found in code reviews. While they
wait, every full test run shows the same 54 failures, so a new failure is
easy to miss.

- **Make all 67 as written (recommended).** Pros: a clean test run, so any
  new problem stands out at once; unblocks 9.12b and other held work.
  Cons: you do not see each change before it is made (you can read them in
  the commit afterwards).
- **Make only the plain slips.** Pros: the smallest risk. Cons: the
  changes that need a design choice stay, some failures remain, 9.12b stays
  blocked.
- **Go through them one by one with me.** Pros: full control. Cons: slow.
- **Leave them.** Pros: nothing changes. Cons: the noise stays.

**Answer (21 December 2026):** "Apply each changes but do not do the test
runs now, we are now building." Recorded as: all 67 changes are made as
written in `progress.md` 5.1 when building resumes (nothing changes during
this pause, as you said in C1), and the test suite is not run while we
build; it runs at the testing step. Refined later (D144): the big tests
(the full test suite, `R CMD check`, the web check and the full
cross-check) wait for the testing step before you approve the web
version.

#### A2. What should we do about the problems found in WARDEN?

PEx Easy includes WARDEN's code unchanged. Testing it, I found problems in
WARDEN itself:

- The serious one (D103): the way WARDEN gives each patient random numbers
  makes the numbers of consecutive patients related, and some of them
  slightly off. In hesim's hip replacement example this gives 6.7% to 11%
  more revisions than hesim and than a plain R simulation (about five
  standard errors with 100,000 patients). Any simulation can be affected,
  usually a little.
- Smaller ones (D114 to D116): some of WARDEN's distribution helpers (a
  normal time to event shifted by default, Gompertz shapes of 0 or below),
  its curves that change over time (`qtimecov()`'s steps), and its summary
  functions (acceptability of 0 where every net benefit is negative; PSA
  ICERs as a mean of ratios). PEx Easy already refuses or warns where it
  can without changing WARDEN, and its own analyses do not use WARDEN's
  summaries.

- **Fix them in our copy and tell WARDEN's author (recommended).** Pros:
  correct simulations now; unblocks 10.12; WARDEN's articles still agree
  exactly with our engine, as they run the same code. Cons: results of the
  affected models no longer match WARDEN on CRAN exactly; we keep a
  modified copy (every change listed), and base R's `parallel` package
  joins the imports (part of R, nothing to install).
- **Tell the author first, and wait.** Pros: one WARDEN for everyone;
  courteous; the fix may come upstream. Cons: an unknown wait, while the
  problem stays.
- **Keep WARDEN as it is.** Pros: no work, exact agreement with CRAN.
  Cons: the known bias stays in simulations.

I cannot contact anyone: for "tell", I draft a short report and you decide
whether to send it. This choice also matters for B1.

**Answer:** "Fix copy, tell author". Asked again after B2, where you wished
to call WARDEN rather than copy it (A2a): "If we can copy and changes
packages with credit feel free to do so including correcting mistakes."
Recorded as: PEx Easy keeps its copy of WARDEN, with credit, and corrects
the mistakes found in it (D103, D114 to D116), each change listed in
`inst/COPYRIGHTS`; I draft a report of the problems and of the changes for
you to send to WARDEN's author. Base R's `parallel` package joins the
imports for the patients' random streams.

#### A2a. Call WARDEN, or copy it? (asked after B2)

You wrote under B2: "I think we need to use WARDEN (and such packages) by
calling its code for legal ease instead of copying". Copying is legal:
WARDEN's license (GPL 3 or later, as PEx Easy's) allows copying and
changing its code with credit, which PEx Easy gives in its DESCRIPTION,
citation, help pages and `inst/COPYRIGHTS`. Calling WARDEN would mean
using it unchanged, so its mistakes could not be corrected in PEx Easy.

**Answer:** "If we can copy and changes packages with credit feel free to
do so including correcting mistakes." Recorded as: keep the copy and
correct it (A2). The same holds for code from other packages whose
licenses allow it (GPL 2 or later, GPL 3, MIT, BSD and the like; not "GPL
2 only" or non-commercial licenses), always with credit and with the
changes listed.

#### A3. Should we report the problems found in other packages?

The cross-checks found small problems in other packages' vignettes and
help pages: dampack (two states' values swapped; parameters drawn but never
read), rdecision (a transition computed from the wrong state), voi (ranges
in its help that differ from its data; the population value ignoring time
when the discount is 0), flexsurv (a survival computed on the wrong scale in
its user guide), a book's script (a file name), and WARDEN's timed outputs.
Nothing has been sent.

- **I draft short, polite reports; you decide and send them
  (recommended).** Pros: helps those packages and their users; shows the
  care behind PEx Easy's validation. Cons: some of your time.
- **Do not report.** Pros: no time. Cons: the problems stay for others.

**Answer:** "I draft, you send". Recorded as: one short, polite report per
package (dampack, rdecision, voi, flexsurv, the book's script, WARDEN,
and heemod's vignettes, added with D99's answer in section 4), written
when building resumes and kept in a folder left out of the package; you
decide whether and where to send each.

### B. Direction

#### B1. How should simulations reach the web version?

Markov models, partitioned survival models and trees already run fully in
the browser. Simulations run only on the desktop. You said the web is the
final aim and that we would explore it later.

- **WARDEN in the browser, loaded at the first simulation.** A test showed
  it works: about 83 MB downloaded once per visit, results the same as on
  the desktop to 10 decimals. Pros: the same validated engine as the
  desktop, no server, models stay private. Cons: a large download on slow
  connections; if WARDEN is fixed in our copy (A2), the web needs a
  WebAssembly build of our copy, made by a GitHub workflow, rather than the
  ready-made CRAN build.
- **A hosted R server.** Pros: quick start, everything works (several cores
  too). Cons: a monthly cost and upkeep; models are sent to a server, which
  some users cannot accept.
- **Desktop only for now (recommended until A1 and A2 are done).** Pros:
  no work now; the A2 choice settles which WARDEN the web would load.
  Cons: the web version has no simulations meanwhile.

**Answer:** "Keep easiest now, and defer for later." Recorded as:
simulations stay on the desktop, and the web route is chosen later, after
A2's corrections: a corrected copy of WARDEN needs its own WebAssembly
build rather than the one made from CRAN's WARDEN.

#### B2. When and where should PEx Easy be published?

- **Website first, CRAN later (recommended).** The app and its documents
  on GitHub Pages once the work is merged into `main`. Pros: people can use
  it with nothing to install, and early feedback; CRAN can wait for WARDEN's
  author's view (CRAN may ask why a CRAN package's code is copied rather
  than imported) and a real maintainer. Cons: visitors see a version that
  still changes (it would say so). The repository is already public, so
  GitHub Pages costs nothing: it only has to be turned on.
- **Website and CRAN together.** Pros: `install.packages()` and the
  credibility of CRAN. Cons: needs WARDEN's author's view and a maintainer
  name and address first; CRAN's review takes time.
- **Not yet.** Pros: freedom to change anything. Cons: no users, no
  feedback.

**Answer:** "I think we need to use WARDEN (and such packages) by calling
its code for legal ease instead of copying, and let's plan website now and
CRAN later." Recorded as: the website is planned now (section 5) and CRAN
comes later; copying or calling WARDEN is settled in A2a (copy, with
credit), and installing it in B2a and B2c.

#### B2a. Should installing PEx Easy also install WARDEN? (asked after B2)

Only simulations need WARDEN; Markov models, partitioned survival models
and decision trees do not.

**Answer:** "Only for simulations". Recorded as a goal: people who run no
simulation should not need WARDEN's code and the 70 or so packages it
brings. With the copy kept inside PEx Easy (A2a), this needs the choice
of B2c.

#### B2b. Other packages' methods: our own code, or call the packages?

Apart from WARDEN, PEx Easy copies no package's code: for flexsurv's
curves, mgcv's splines (in the EVPPI), heemod's correlated sampling and
Guyot's rebuilding of patient data it has its own code, which follows the
published methods, gives credit, and is checked against those packages.
That own code is what lets the app run in a browser.

**Answer:** "Keep our own code". Recorded as: one version of each method
serves the desktop and the web, so checking one checks both.

#### B2c. How should the engine be packaged? (asked after B2a)

With the copy inside PEx Easy, everyone who installs it gets the engine,
its C++ code (which needs compilers when installed from GitHub) and the
63 packages it uses (flexsurv alone brings 52), though Markov models,
partitioned survival models and trees need none of them. For scale, PEx
Easy's own code is about four times WARDEN's: 37,000 lines of R and
1,800 of browser code, against WARDEN's 9,300 lines of R and 3,500 of
C++ (tests: 24,000 lines against 6,500; functions: 81 against 113).

**Answers:** "What's the disadvantage for C, we are making a composite
package"; then "CRAN is not the endgoal, the endgoal is a web thing which
doesn't need CRAN"; then "tell me how do we do it such that users install
the main simpler package for web (web use is main thing), and if they
choose simulations (for web) they install the companion, and for local
they download whole thing"; then "One source, two builds". Recorded as:
one copy of every file in this repository, built two ways. The web app
stays built from PEx Easy's own files, without the engine; a GitHub
workflow also builds the corrected engine for the browser, which the web
app downloads only when someone runs a simulation there (with B1 and D,
later: building, checking and saving need no engine).
Installed locally, PEx Easy stays one package with everything. Making
the engine lighter (its few uses of flexsurv replaced by PEx Easy's own
functions: about 35 packages instead of 63) comes with that work, as it
also shrinks the browser's download (about 83 MB today).

#### B3. Which features for experienced modelers next?

- **A Dirichlet distribution for the PSA** of rows of probabilities and of
  shares (D17): the standard way to vary a set of shares that must add up
  to 1, now done with gamma counts.
- **A Kaplan-Meier curve with a parametric tail** (D100): the observed
  curve during follow-up, a fitted curve after it, as many NICE
  submissions do.
- **Two moves in one cycle** (D141): more accurate models where people
  can progress and die in the same cycle.
- **The PSA of every scenario or subgroup at once** (D92, D102), with their
  acceptability curves side by side.

**Answer:** "Postpone all not necessary now for later." Recorded as: none
of the four is planned now; each stays logged in its decision.

#### B4. Which features for beginners next?

- **Country presets** (D64, D124): currency, discount rates and threshold
  set by choosing a country.
- **Built-in life tables** (D124, D129): death from other causes by age and
  sex, for example from the United Nations' World Population Prospects
  (CC BY 3.0 IGO), instead of the builder's rough rule.
- **The "i" buttons**: short definitions with references behind each
  term (you placed these after version 1).
- **The step-by-step builder for other model types** (D124): partitioned
  survival models, trees and simulations from plain questions.

**Answer:** "Postpone all not necessary now for later." Recorded as: none
of the four is planned now; each stays logged in its decision.

### C. Principles that settle many small points

#### C1. Strict or forgiving with unclear input?

When PEx Easy meets unclear input, such as a minus sign copied from a PDF,
"n/a" or "1,5" in a number cell of an old file, or a model file that is not
UTF-8 text, it refuses and names the cell or file to fix (D133 to D135).

- **Stay strict (recommended).** Pros: a number is never changed or
  dropped without your word, which matters when a result informs a
  decision. Cons: a little more friction.
- **Accept with a warning.** Pros: smoother. Cons: a missed warning can
  leave a wrong value in a model.

**Answer:** "A, and don't make changes now just keep planning." Recorded
as: stay strict; nothing changes now.

#### C2. The smaller open points of section 4

About 70 decisions were adopted with a default and flagged for you. Most
are details (costs shown in whole units, the base case keeping a
parameter's own value rather than its samples' mean, no discounting in a
tree).

- **Keep the defaults for now and revisit a point when it matters
  (recommended).** Pros: no time now; each default was chosen with a
  reason, recorded in `DECISIONS.md`. Cons: you may disagree with some
  without knowing.
- **Go through them now.** Pros: full control. Cons: a long session.

**Answer:** go through them now ("B"), with simple pros and cons for
each. The points are asked in groups; each answer is recorded in section
4.

### D. The order of work (asked last)

Asked what should come first, you asked whether the web version covers
simulations, and how long that would take. It does not: it refuses to
open a simulation model and points to the local version. Bringing them
to the browser is about 8 to 9 batches: 3 to 4 for WARDEN's corrections
(the web should run the corrected engine), then 4 to 5 for the web
itself; the browser uses one core and runs a few times slower than R, so
the largest simulations stay local. You then asked: "can we not have the
building and specifying part on the web and then the code to run it is
downloaded? ... Is it feasible in the current setup?" It is: only a run
needs WARDEN's engine (every call goes through one function, used only
by the run), so building, checking, saving and the R script already work
with PEx Easy's own code, and the web only blocks such models when they
open. Asked "What is the desktop app?": it is the local version, the
PExEasy package installed in R on the user's computer and started with
`run_pexeasy()`, which opens in a browser but runs on the user's own R,
with the engine and every core.

**Answer:** "Online build before launch". Recorded as: the first public
website builds, checks and saves simulation models and, at "Run", offers
the model file and an R script with short instructions (about 1 batch);
then WARDEN's corrections; then runs in the browser, after a short timed
trial run that gives the expected time, with the local version offered
instead.

## 4. Smaller open points, with their defaults

### Your answers (21 December 2026)

Nothing below is implemented yet; "later" means when building resumes,
in the order of section 5.

- D09, discounting within a cycle: start of cycle stays the default,
  end of cycle an option; mid-cycle timing and, for cycles shorter than a
  year, discounting by whole years are added later ("Option D means
  adding both but later, right? So, D").
- D10, units: each cost row says whether it is per cycle or per year,
  and yearly costs are scaled by the cycle length; older files read as
  per cycle, as now (later).
- D127, the base case with sets of samples: the typed value, as now, with
  no warning; in a scenario's PSA, loaded samples are not shifted, as now.
- D60, standard errors from intervals: the calculator also fits the
  distribution to both limits of the interval, and writes the interval
  into the parameter's description (later).
- D67, warnings: unused inputs always warn (no "kept on purpose" tick),
  and the warnings gain a line saying that they need to be read in the
  light of the model and may or may not be harmless (later).
- D48, D84, reports: a short summary report (results only) for decision
  makers is added later; a Word version and the methods inside the report
  mapped to CHEERS 2022 are postponed.
- D73, links: before a link is copied, the app says that anyone with it
  can open the model (later).
- D56, D77, D128, what files keep: everything, including page 6a's
  patient data and fits, the digitizer's figure and points and the
  population of the value of information; the app notes when a file holds
  patient data. Links carry the model and the small items (points,
  population) but not the data, and say so (later).
- D38, undo: when no cell is being edited, Ctrl+Z and Ctrl+Y undo and redo
  model changes; inside a cell they keep undoing typing (later).
- D83, D85, opening the app: the welcome can be closed without choosing;
  the app offers to open the last model, with a way to clear it at the end
  of a session so that nothing stays behind on a shared computer; display
  choices are saved in files (later).
- D120, decimals of costs: two decimals when a column's largest cost is
  below 100, whole units otherwise, as QALYs already do; the paths table
  of a tree follows (later).
- D63, medians: partitioned survival models report their curve's exact
  median; Markov models keep straight lines between cycles; the methods
  text says which (later).
- D70, D110 to D112, impossible values in PSA samples: they keep stopping
  the analysis, naming the parameter (C1).
- D37, text that is not a number in a number cell: refused in every cell,
  the old value coming back, rather than kept as missing in required
  cells; your answer is the permission to change the grid's tests that
  hold the old rule (later).
- D68, D74, D76, D78, D121 (2) and (3), survival features (curves for
  varied groups, other software's parameters, a hazard ratio in the curve
  form, a warning when a curve misses its points, smoothed hazards, newer
  methods to rebuild patient data): postponed.
- D75, BIC: the fit table shows both, counting people (flexsurv's
  default) and counting events (later).
- D121 (1), curves from published parameters without a covariance
  matrix: independent draws from the standard errors are allowed, with a
  warning that they ignore how the parameters move together (later).
- D117, the web check: the website's workflow runs it automatically
  before the website is published, that is at each merge into `main`,
  and not on everyday work ("only before important steps to avoid slowing
  down work"); it can also be run by hand (later).
- D130, `[[` in simulation formulas: allowed, through test change 66 (A1).
- D123 (4), the cost-effectiveness plane's line under the plot: comes
  with test change 53 (A1) and two lines of code.
- Postponed, each staying logged in its decision: more sensitivity maps
  (D49, D52), richer result tables (D59, D104), a button for the
  reference-case discounting scenarios (D47); easier correlations (D53,
  D65), more distributions and heemod's file reader (D99, D104, D138),
  model structure options (D12, D54, D87); the value of information's,
  budget impact's and calibration's extras (D72, D94, D95, D101, D136,
  D137, D140); the plots' readout extras (D123 (1) to (4)).
- D126, draws in simulation formulas: each draw's parameters are checked
  for the first patient of a run only (one value each, no TRUE or FALSE),
  which catches the usual slip at almost no cost (later).
- D142, the step-by-step builder: uses `rescale_competing()`, so that its
  yearly shares hold with any cycle length (your answer allows the
  builder's tests to change), and the checks warn about rows whose
  `competing_prob()` calls name different ways out (later); ways certain
  on their own keep sharing equally.
- D96, diagrams: text no smaller than 80%, wide diagrams scroll, as now.
- D86 (2) to (5), D89, D90, D91, D119, D129 (3), conventions for
  simulations and trees: kept as they are.
- Conventions of models and analyses (D02, D04, D06, D08, D21, D34, D72,
  D87, D93, D94, D95, D97, D98) and of files, display and fitting (D71,
  D79, D80, D88, D91, D99, D110 to D112, D128, D137, D139): kept as they
  are.
- D81, the maintainer: the placeholder stays while we build; the name is
  decided before the web release and before any CRAN submission ("Keep
  building, and decide before web release and CRAN submission"). Then
  (D145): the website may go public without contributors' names for now,
  and I give my view of the information it needs at the launch.
- Everything else in the list below is kept or postponed, as the line
  "Answered (D143)" at the end of each decision in `DECISIONS.md` says.

### The defaults as they stood before your answers

Each line names the decision in `DECISIONS.md`, what is open, and the
default in force. "Settled" marks points that a later batch answered.

- D08: within-cycle correction: trapezoid by default; Simpson's rule not
  added.
- D17: PSA distributions: no Dirichlet (question B3).
- D31: the Sick-Sicker example follows PEx Easy's conventions.
- D37: number cells show a short value and keep the exact one.
- D38: no keyboard shortcut for undo, so Ctrl+Z keeps undoing typing in a
  cell.
- D43: the website's address and tags: settled by D81.
- D45: WARDEN's article `example_markov` counts the start twice and drops
  cycle 30: corrected in PEx Easy's copy (11.13); report to its author
  (question A3).
- D49: no two-way threshold and no threshold of the willingness to pay.
- D52: no two-way PSA and no three-way analyses.
- D53: no pasting of a covariance block; no rank correlations.
- D54: no time limit per strategy for tunnel states.
- D56: the population of the value of information is an analysis input,
  not saved with the model; no yearly uptake.
- D59: no "% absolute increment" column; no undiscounted life years by
  state in the report.
- D60: standard errors from intervals use the normal approximation, not a
  fit to both limits.
- D63: medians by straight lines between cycles.
- D64: the new-model dialog uses NICE's defaults (3.5%, 20,000, GBP)
  (question B4).
- D65: covariance matrices pasted in full, with the model's names.
- D67: a warning when more than 0.1% of a normal parameter's samples fall
  below 0; unused inputs always warn.
- D68: no warning when a curve is far from its observed points.
- D70: no flexsurv `timescale = "identity"` or `splines2ns`; rising PSA
  samples stop the run.
- D71: extra columns of a model edited in R are dropped.
- D72: budget impact: costs not discounted (calendar price changes,
  market shares and people already in a state done: D214, D206, D222).
- D73: links have no password or expiry.
- D74: only flexsurv fits are read; curves at given covariate values, not
  averaged.
- D75: BIC counts people, not events; no left truncation, weights or
  interval censoring.
- D76: Guyot's published code kept exactly, later variants not added.
- D77: page 6a's data and fits are not saved with the model; decimal
  commas refused.
- D78: the data's hazard is piecewise constant, not kernel smoothed.
- D79: the checklist has no price year, perspective or sources; "to do"
  items do not hold back the report.
- D80: renamed rows show as removed and added; changes are not in the
  report.
- D81: before CRAN, ask WARDEN's author and name a maintainer (question
  B2).
- D83: display choices are not saved; no "open the last file".
- D84: the methods text is not in the report and not mapped to CHEERS
  2022.
- D85: the expert-only options; the guided welcome must be answered; the
  "i" buttons after version 1 (question B4).
- D86: simulations: WARDEN on demand in the browser (question B1); no free
  R code; PEx Easy's names for built-ins; Sobol points need a new
  dependency (not added); WARDEN's random streams kept as they are.
- D87: subgroups keep the base case; a horizon per subgroup (built in
  D220); no PSA of the population.
- D88: the samples table holds discounted results; no separate downloads
  of the one-way, scenario and subgroup tables.
- D89: no code statements or functions in the expert view.
- D90: WARDEN's other queue options (last in first out, priorities and
  others) not added.
- D91: the Scottish CVD article's PSA left out (the article does not run
  it).
- D92: a scenario cannot change a distribution; one scenario's PSA at a
  time (question B3).
- D93: the Gaussian process uses at most 5,000 samples.
- D94, D95: the budget's PSA keeps the table's years (scenarios of the
  budget table done: D214).
- D96: the diagrams' text shrinks no further than 80%, so wide diagrams
  scroll (70% needs a test change).
- D97, D98: starting shares and values: a state without a row starts
  empty; the first cycle's row holds the values at the start.
- D99: no binomial distribution; no reader of heemod's tabular files.
- D100: no Kaplan-Meier curve with a parametric tail (question B3); a
  Kaplan-Meier table is fixed in the PSA.
- D101: calibration finds one best fit (no Bayesian calibration); targets
  are shares in one state.
- D102: no PSA by subgroup (question B3); no spline function in formulas;
  multinomial fits are not read.
- D103: WARDEN's seeds (question A2).
- D104: dampack's swap (question A3); no plot of the best strategy over a
  range; no truncated normal.
- D106 to D109: the value of information's precision notes, other study
  designs, voi's differences: documented, settled where later batches
  added standard errors and study costs.
- D110 to D112: cure and spline details (names, links, knots, groups).
- D114 to D116: WARDEN's helpers (question A2).
- D117: the web check uses Node and Playwright, run by hand before a merge
  rather than in the site workflow.
- D119: one tree shared by the strategies; QALYs per node; no discounting
  in trees; no decisions after chance events.
- D120: costs shown in whole units; the paths table keeps 4 decimals (a
  test change).
- D121: no independent distributions without a covariance; no hazard
  ratio in the curve form; only flexsurv's parametrizations.
- D123: no marker on the plot, no pinned readings, no keyboard reading, no
  quadrant shares on the cost-effectiveness plane.
- D124: the builder makes Markov models only, without country presets,
  life tables or ranges for the PSA (question B4).
- D126: R's draws keep R's behavior with several parameter values (no
  check costing 1 microsecond a draw).
- D127: the base case keeps the parameter's value, not its samples' mean;
  a scenario does not shift a set's samples.
- D128: the digitizer's margins and tolerances; readings not saved; turned
  figures not straightened.
- D129: waning read at the middle of a cycle in the documentation;
  WARDEN's own `waning_hr()` unchanged; no waning in simulation formulas.
- D130: `[[` refused in simulation formulas (`unlist()` instead).
- D132: rdecision's SM01 (question A3); no discounting at the middle of a
  cycle; no Dirichlet (question B3).
- D133 to D135: strict reading of numbers and text (question C1).
- D136: no Gaussian approximation design for the EVSI.
- D137: a PSA made elsewhere: effects called QALYs, columns taken in
  order, no report of its value of information.
- D138: no truncated normal; dampack's unread draws (question A3).
- D139: 1% allowed against voi's regression.
- D140: the population discounted yearly, not continuously; the ENBS
  needs PEx Easy's own EVSI; no smoothing over sizes (all three built:
  D213, D221).
- D141: one move per cycle (question B3, built in D186); standardized
  curves (built in D219).
- D142: ways certain on their own share equally; the builder keeps
  `rescale_prob()` (its tests would change); no warning for rows whose
  ways differ.

## 5. Full plan

### 5.1 What has been done

Section 1 describes the result. In batches, as logged in `progress.md`:

- **Version 1** (sections 1 to 6 of the log): the Markov cohort engine,
  formulas in a closed box, the point-and-click app, the base case with a
  full incremental analysis, one-way analysis, PSA with acceptability
  curves and EVPI, model files, R scripts and CSV downloads.
- **Batches 7.1 to 7.40** (your second request): the website and the
  web version, the validation showcase, undo and safe renames,
  scenarios, the HTML report, thresholds, EVPPI, the frontier, two-way
  maps, correlated parameters, time in a state, curves in formulas,
  partitioned survival models, the population value of information,
  results by horizon and by state, expected loss, checks for common
  mistakes, budget impact, links, fitting survival curves, rebuilding
  patient data, page 6a, hazard plots, the checklist and the changes
  between versions.
- **Batches 8.1 to 8.6** (third request): the standalone package with
  WARDEN included and credited, files that bring back a session, the
  methods text, the expert and guided views, and the test of WARDEN in
  a browser.
- **Batches 9.1 to 9.19** (fourth request): patient-level simulations
  through WARDEN, with 13 of its articles as examples, subgroups, shared
  resources, several cores and patient profiles.
- **Batches 10.1 to 10.63:** the PSA of a scenario, the value of
  information's extensions (groups, EVSI, ENBS, standard errors), the
  budget impact's PSA and scenarios, decision trees, cure and spline
  fits, curves from published parameters, plot readouts, the
  step-by-step builder, the digitizer, waning effects, sets of samples
  and PSAs made elsewhere, clearer messages and stricter input, the web
  check, and cross-checks against heemod, hesim, dampack, voi, flexsurv,
  survHE, BCEA, mgcv and rdecision (7,345 numbers in all).

### 5.2 Before the website goes public

1. **The 67 test changes** (A1), as written in `progress.md` 5.1,
   including change 11 (the HIV example's discount timing shown in both
   views), 47 (the paths table's decimals), 53 (the cost-effectiveness
   plane's line under the plot, with two lines of code) and 66 (`[[` in
   simulation formulas). No test runs while building. **Done**
   (`progress.md` 11.1).
2. **Simulation models on the web** (D): they open, are built, checked
   and saved in the browser; "Run" offers the model file and an R script
   with short instructions; the web check is extended to cover them (it
   runs at the testing step). About 1 batch. **Done** (`progress.md`
   11.2, D146); with your permission, the changes 68 to 76 to existing
   tests are made too (`progress.md` 11.4).
3. **Small items that go public with the website** (my suggestion, as
   they matter from the first public day): the note before a link is
   copied (D73), and the web check in the website's workflow (D117).
   **Done** (`progress.md` 11.3).
4. **Any other changes you want before going online** (D144), each
   tested on its own files only.
5. **The testing step, once** (D144): the full test suite, `R CMD check`
   (in place of 10.64, planned after 10.63), the web check and the full
   cross-check, then a code review of the changes since 10.63. Problems
   they find are fixed and checked again before your approval.
6. **The launch, by you:** first my view of the information the website
   needs (D145: contributors' names can stay out for now; the credits to
   WARDEN's author stay); then approve the web version; merge the
   development branch into `main` (or ask me to); turn on GitHub Pages
   (the repository's Settings, Pages, deploy from the branch
   `gh-pages`). The site is then at https://aaqibsh.github.io/PExEasy/
   and the app at https://aaqibsh.github.io/PExEasy/app/, saying that
   simulations are built there and run in R on your computer for now.

### 5.3 After the launch, as updates

7. **9.12b:** results over time and survival of simulations in the app,
   already specified, unblocked by the test changes.
8. **WARDEN's corrections** (A2): a random stream per patient, restored
   for each strategy (base R's `parallel`); the problems of D114 to D116;
   WARDEN's tests given their new numbers; each change listed in
   `inst/COPYRIGHTS`; then 10.12, hesim's hip replacement simulation in
   the cross-check. About 3 to 4 batches.
9. **The reports** (A2, A3), drafted in a folder left out of the
   package, for you to send: WARDEN's author, dampack, rdecision, voi,
   flexsurv, the book's script, heemod.
10. **Simulations run in the browser** (B1, B2c): the engine made lighter
    (about 35 packages instead of 63), a GitHub workflow that builds it
    for the browser, a timed trial run that gives the expected time, the
    local version offered for large runs, the web check extended. About
    4 to 5 batches.
11. **The improvements of section 4**, in batches of related items:
    - inputs: a unit for each cost (D10); intervals fitted at both limits
      and noted in descriptions (D60); text refused in every number cell
      (D37);
    - results: cents for small costs (D120); exact medians of
      partitioned survival models (D63); both BICs (D75); independent
      draws without a covariance matrix, with a warning (D121); mid-cycle
      and yearly-step discounting (D09);
    - files and the app: files that keep everything, with a note when
      they hold patient data, links that leave it out (D56, D77, D128);
      the welcome that can be closed, the last model offered with a way
      to clear it, display choices saved (D83, D85); Ctrl+Z and Ctrl+Y
      outside cells (D38); the warnings' line about context (D67); a
      short summary report (D48);
    - simulations and the builder: draws checked for the first patient
      (D126); the builder's exact shares and the warning about rows whose
      ways differ (D142);
    - a problem found in 10.63's review: the helpers refuse a probability
      one rounding step above 1 (0.2 + 0.7 + 0.1 adds up to slightly more
      than 1 in a computer); a small tolerance would accept it.
12. **Before any CRAN submission** (later, B2): the maintainer's details,
    WARDEN's author's view of the corrected copy, and `R CMD check
    --as-cran`.

### 5.4 Postponed, each logged in its decision

- For experts (B3): a Dirichlet distribution, a Kaplan-Meier curve with
  a parametric tail, two moves in a cycle, the PSA of every scenario or
  subgroup at once.
- For beginners (B4): country presets, built-in life tables, the "i"
  buttons with referenced definitions, the builder for other model
  types.
- Smaller features: more sensitivity maps, richer tables, the
  reference-case button, easier correlations, more distributions, model
  structure options, the value of information's, budget impact's and
  calibration's extras, readout extras, survival extras, a Word report,
  the methods in the report mapped to CHEERS 2022, Simpson's rule, Sobol
  points, a two-way PSA, templates by decision problem.
- WARDEN's own to-dos from before PEx Easy: the Mori package for its
  parallel engine, and `i` renamed `pat_i`.
- Not chosen: a hosted R server.

### 5.5 How the work runs

Each batch follows the workflow of `.claude/CLAUDE.md` (design,
specification, plan, plan review, tests, implementation, testing, code
review), is logged in `progress.md`, records its decisions in
`DECISIONS.md`, and is committed to the development branch. At its
testing step a batch runs only the tests of the files it changes, and the
67 test changes are applied without test runs (A1). The big tests (the
full test suite, `R CMD check`, the web check and the full cross-check)
run once, after every change wanted before going online and before your
approval (item 5, D144). After the launch an update goes online when it
is merged into `main`, so its big tests run once, before that merge.

## 6. What is due, by urgency before version 1 (22 December 2026)

You asked for my view of everything still due, sorted by how urgent it
is before version 1, and for questions where the plan has a real
choice. "The launch" below is the first public release of 5.2: the
website with the app, and the package installed from GitHub. Question
E1 asks whether that release is version 1 to you. Sizes are rough; a
batch is one pass of the workflow, from design to commit.

### 6.1 Must happen before the launch

1. **The testing step, once** (5.2 step 5, D144): the full test suite,
   `R CMD check`, the web check, the full cross-check and a code review
   of the changes since 10.63. I would add a focused review of what a
   public website opens to strangers: the closed box that runs
   formulas, the reading of model files and links, and the HTML report.
   Why: anyone can send a link or a file, and opening one must never
   run code or reveal anything.
2. **A trial run on GitHub before the merge.** GitHub's own checks have
   not seen this work yet. A pull request into `main` runs `R CMD check`
   on Windows, macOS and three versions of R on Linux, and builds the
   website and checks the web version without publishing either. Why:
   a failure found there is fixed quietly; found at the merge, it stops
   the launch, and the README's check badge shows "failing" to every
   visitor. **Decided (E8):** once you have turned on Actions (GitHub
   keeps them off on forks), I open a draft pull request into
   PExEasy's `main` and fix what fails; you merge when you approve.
3. **WARDEN's random numbers** (D103), corrected before the launch
   (E2). Why: it is the one known problem that changes results. WARDEN
   gives consecutive patients related random numbers, some slightly
   off; in hesim's hip replacement example this gives 7% to 11% more
   revisions than hesim and than a plain R simulation. A decision tool
   should not go public with a known bias that its users cannot see.
4. **The launch information** (D145), drafted by me and decided by you:
   what PEx Easy is and how finished it is; where to report a problem
   (E4: GitHub's Issues, turned off in this repository today, and a
   project email address for private reports); the license (GPL 3) and
   the credits; how data is handled (everything runs in the visitor's
   browser and models are sent nowhere; GitHub, which hosts the site,
   keeps its usual visit logs); and what results may be used for (no
   warranty, as the license says; results should be checked by someone
   who knows the methods before they inform a decision). The
   placeholder maintainer needs public wording too: DESCRIPTION and the
   citation name "PEx Easy maintainer", with a note that it is a
   placeholder, and the website's authors page and citation show them.
   **Drafted (11.10, D152):** a page *About PEx Easy* on the website
   ("About" in its menu), a card of the same name on the app's Help page
   with the license notice, short sections in the README that link to
   the page, forms for GitHub's Issues, and version 1.0.0 with the title
   "Point-and-Click Decision Models for Health Technology Assessment".
   The project's address goes only in DESCRIPTION, and the page shows it
   from there. Your decisions are D152's [discuss] items.
5. **Your steps:** turn on Actions before the trial (E8); create the
   project email address, naming no one (E4); approve the web version;
   merge into `main` (or ask me to); turn on Pages and Issues.

### 6.2 Should happen before the launch (small, or seen on day one)

6. **Probabilities one rounding step outside 0 or 1** (found in 10.63's
   review): the helpers refused `1 - 0.32 - 0.68`, which a computer
   works out as -1.1e-16, and `0.34 + 0.56 + 0.1`, just above one, with
   "but 1 was given", a confusing error for correct input. (The review's
   example, 0.2 + 0.7 + 0.1, was wrong: it comes out just below one,
   which passes.) **Done** (11.5, D148): a value within 1e-9 of a limit
   counts as the limit.
7. **Patient data in links** (D73): kept as now, with the note (E3).
8. **Firefox and Safari** (question E5): the web check runs in
   Chromium, the engine of Chrome and Edge. Playwright runs the same
   check in the engines of Firefox and Safari, in the website's
   workflow (this container has only Chromium). Why: if the app breaks
   in Safari, that is the first thing many Mac users see. Part of a
   batch, if both pass. **Decided (E5, E6):** before the launch, and at
   each publication. **Done** (11.6): the website's workflow runs the
   check in the three engines on pull requests and before each
   publication; the first run in Firefox's and Safari's engines is at
   the trial pull request (6.1, item 2).
9. **A note on WARDEN's Markov article** (D45): the website shows
   WARDEN's "Example for a Markov Model", which counts the start twice
   and drops cycle 30. The validation article explains this, but a
   reader of the example alone would copy the mistake. Two lines at its
   top until its author corrects it (A3's report), listed in
   `inst/COPYRIGHTS`. Tiny. **Decided (E5):** after the launch.
   **Done instead (11.13),** at your request before your trial: the
   article itself runs correctly, with a dated note of the change.

### 6.3 The first updates after the launch, in this order

10. **WARDEN's corrections** (A2), with whatever E2 leaves for after the
    launch: the random streams (D103), D114 to D116, WARDEN's tests
    given their new numbers, then 10.12; and the run dialog's R script,
    which installs CRAN's WARDEN, looked at again, as CRAN's copy keeps
    the old random numbers. 3 to 4 batches, 2 fewer if D103 comes
    before the launch.
11. **The reports** for you to send (A2, A3), with item 10.
12. **9.12b:** a simulation's results over time and its survival in the
    app (R has them since 9.12a). 1 batch.
13. **A unit for each cost** (D10), per cycle or per year. Why early: a
    yearly cost typed into a model with monthly cycles counts 12 times,
    a large and silent mistake, likeliest for beginners. 1 to 2
    batches.
14. **Smaller correctness items:** draws checked for the first patient
    (D126); the builder's exact shares and the warning about rows whose
    ways differ (D142); text refused in every number cell (D37). 1
    batch.
15. **Comfort and display:** cents for small costs (D120); the
    warnings' line about context (D67); Ctrl+Z outside cells (D38); a
    welcome that can be closed, the last model and saved display choices
    (D83, D85); files that keep everything, with the note on patient
    data (D56, D77, D128); intervals fitted at both limits (D60). 2 to 3
    batches.
16. **More results:** exact medians of partitioned survival models
    (D63), both BICs (D75), independent draws without a covariance, with
    a warning (D121), mid-cycle and yearly discounting (D09), the short
    summary report (D48). About 2 batches.
17. **Test gaps:** `run_sim_parallel()`'s PSA edge cases; the DSA and
    PSA buttons and plots in `testServer()` (now covered only by the
    browser walkthroughs and the web check); the browser code has no
    tests of its own beyond the web check. 1 batch.

### 6.4 After version 1

18. **Simulations run in the browser** (B1, B2c). 4 to 5 batches.
19. **Before any CRAN submission** (B2): a named maintainer, WARDEN's
    author's view of the corrected copy, `R CMD check --as-cran`.
20. **The postponed features** of 5.4 (B3, B4), the "i" buttons (after
    version 1, as you said) and WARDEN's own to-dos (the Mori package,
    `pat_i`).

### 6.5 Questions for you

#### E1. Is the launch version 1?

- **Yes, the launch is version 1.0 (recommended).** The release that
  goes public is 1.0.0, and 6.1 and 6.2 come before it. Pros: it
  matches your wording; Markov models, partitioned survival models and
  trees are complete and checked against 11 packages; one clear
  release. Cons: a "1.0" promises that saved files keep opening in
  later versions (they do: older files are read as before).
- **A beta (0.9) first, version 1.0 after the first updates of 6.3.**
  Pros: room for changes, with lower expectations; feedback before 1.0.
  Cons: some people wait for 1.0; two announcements; the label also
  covers the parts that are finished.

**Answer:** "Launch is version 1.0". Recorded: the release that goes
public is 1.0.0; 6.1 and the items of 6.2 chosen under E5 come before
it.

#### E2. WARDEN's random numbers (D103): before or after the launch?

- **Correct them before the launch (recommended).** About 2 batches: a
  random stream for each patient, the same in each strategy (base R's
  `parallel` package, part of R); WARDEN's tests and articles rerun with
  the new numbers; the run dialog's route through CRAN's WARDEN says
  that it keeps the old numbers. D114 to D116 stay for after the launch
  (PEx Easy already refuses or warns about most of them). Pros: nothing
  released carries a known bias; the testing step checks the corrected
  engine once. Cons: the launch moves about 2 batches later; PEx Easy's
  simulations then differ slightly from CRAN's WARDEN.
- **After the launch, disclosed meanwhile.** The simulation pages, the
  run dialog and the guide say what is affected and that a correction
  is coming. Pros: an earlier launch. Cons: results made meanwhile
  carry the bias (usually small); people may judge the tool by them.
- **All of WARDEN's corrections before the launch** (D103 and D114 to
  D116, 3 to 4 batches). Pros: every known problem fixed at once. Cons:
  the longest wait, mostly for problems PEx Easy already guards
  against.

**Answer:** "Before the launch". Recorded: D103 is corrected before the
launch (about 2 batches), with a random stream for each patient, the
same in each strategy (D143); D114 to D116 follow after the launch
(6.3, item 10).

#### E3. Patient data in links (D73)

- **Ask each time, off by default (recommended).** The box with the
  link gets a tick box, "Include the patient data table", unticked;
  without it, the link carries the model without its table, and opening
  it says that the table must be added from a file. Pros: private by
  default, and a complete model can still be shared on purpose. Cons:
  one more control; without the table the simulation cannot run until
  it is added.
- **Never in links.** Links always leave patient data out, as you chose
  for page 6a's data (D56, D77, D128); a complete model goes by file.
  Pros: the simplest safe rule, the same for all patient data. Cons:
  such a simulation can never be shared by link in a form that runs.
- **Always, as now, with the note.** Pros: no work; a link always opens
  a complete model. Cons: real patient data can end up in emails, chats
  and browser histories.

**Answer:** "Always, as now". Recorded: links keep carrying a
simulation's table of patient data, with the note above *Copy link*
(D73); nothing changes.

#### E4. Where should people report problems?

- **GitHub Issues (recommended).** You turn them on (the repository's
  Settings, General, Features, Issues); the website and the app point
  there. Pros: free; no personal details shown; problems and answers
  are public, so others find them; the usual place for R packages.
  Cons: a free GitHub account is needed; whatever is written there is
  public (the site would say never to post patient data).
- **A project email address**, which you create for PEx Easy. Pros:
  anyone can write, privately. Cons: a mailbox to watch, and spam; it
  becomes the maintainer's address in DESCRIPTION.
- **Both.** Pros: no one is left out. Cons: two places to watch.

**Answer:** "Both". Recorded: GitHub's Issues for public reports and
a project email address for private ones, which you create and which
names no one; it becomes the maintainer's address in DESCRIPTION (D145).
Issues' form asks people never to post patient data or confidential
models, and points to the address for those.

#### E5. Which items of 6.2 before the launch?

Items 6, 8 and 9 are small (with item 7, about one batch together);
item 13, a unit for each cost, could also move before the launch.

- **The rounding fix** (item 6, recommended). Pros: correct input is
  never refused. Cons: none worth naming; every helper's check changes
  in one place.
- **Firefox and Safari** (item 8, recommended). Pros: the two other
  main browsers checked before the public sees them. Cons: the
  website's workflow takes a few minutes longer; a failure there must be
  fixed before the launch.
- **The note on WARDEN's Markov article** (item 9, recommended). Pros:
  readers do not copy a known mistake. Cons: a change to WARDEN's
  article, listed with the others.
- **A unit for each cost** (item 13). Pros: the mistake it prevents is
  common and large. Cons: the launch moves 1 to 2 batches later; it
  changes the tables, the files and the methods text.

**Answer:** the rounding fix and Firefox and Safari, with a question:
"The second one is just a trial thing or does it take time always?"
(answered under E6). Recorded: items 6 and 8 come before the launch;
item 9, the note on WARDEN's Markov article, and item 13, a unit for
each cost, become first updates after the launch (6.3).

#### E6. Firefox and Safari: at each publication, or once? (asked after E5)

You asked whether the check in Firefox's and Safari's engines is a trial
or takes time always. As planned, it joins the web check, which runs
only when the website is published, never in everyday work, adding
about 5 to 10 minutes each time on GitHub's computers.

- **At each publication (recommended).** Pros: a change that breaks one
  of them never goes live; nothing to remember. Cons: each publication
  takes 5 to 10 minutes longer; a hiccup in one browser holds that
  publication until it is rerun.
- **Once before the launch, then by hand.** Pros: publications as fast
  as now. Cons: a later change could break Firefox or Safari unnoticed.

**Answer:** "A is not for users but for us right then okay". Yes: the
time is spent on GitHub's computers when the website is published (and
on a pull request into `main`, E8); visitors never wait for it, and the
website loads as before. Recorded: the check runs in the three engines
at each publication.

#### E7. The test numbers that the correction of D103 changes

The correction changes the exact results that some existing tests
expect (about 18 blocks of WARDEN's tests, some 60 numbers, and perhaps
a few of PEx Easy's): the same models with new random draws.

- **Yes, after checks (recommended).** New tests first show that the
  new draws are independent and unbiased, that hesim's hip replacement
  example agrees with hesim, and that each old and new result differs
  by no more than chance allows; then only those expected numbers
  change, each listed in `progress.md`. Pros: the work does not stop.
  Cons: you see the list after the change.
- **Ask with the list first.** Pros: you approve each change first.
  Cons: the work waits for your answer.

**Answer:** "Yes, after checks". Recorded as written.

#### E8. The trial on GitHub: who opens the pull request?

- **I open it (recommended).** When the testing step is ready, I open a
  draft pull request into PExEasy's `main`, follow its results and fix
  what fails; it also runs the web check, which pull requests skip
  now. Nothing is merged or published. Pros: no work for you on GitHub
  beyond turning Actions on. Cons: the draft is visible on the public
  repository.
- **You open it.** Pros: you decide what appears on GitHub and when.
  Cons: your time; on a fork, GitHub's form proposes WARDEN's
  repository as the target, so it must be switched to PExEasy.

**Answer:** "I open it". Recorded as written; you turn on Actions first
(the Actions tab: "I understand my workflows, go ahead and enable
them"), which runs nothing by itself.

## 7. Due before the public release, by importance and urgency (22 December 2026, after 11.11)

You asked for the list of what is still due, stratified by importance
and urgency before the public release, and for questions with the pros
and cons of each choice. "Important" means that it touches results,
safety or trust; "urgent" means that it must come before the release.
Sizes are rough: a batch is one pass of the workflow.

### 7.1 Important and urgent: before the release, in this order

1. **You: turn on Actions** (the repository's Actions tab, then "I
   understand my workflows, go ahead and enable them") and tell me
   "Actions is on". GitHub keeps them off on forks; without them
   nothing is checked or published.
2. **Me: the trial pull request** (E8), a draft into `main`. GitHub
   checks the package on Windows, macOS and Linux and runs the web
   check in the engines of Chrome, Firefox and Safari, the last two
   for the first time. I fix what fails. Up to 1 batch.
3. **You: the project email address** (E4), naming no one. It becomes
   the maintainer's address in DESCRIPTION, and the About page shows
   it for private reports: a security problem, or a model that cannot
   be posted in public. Without it there is no private way to reach
   the project.
4. **Your answers to F1 to F4** (7.5): where the website lives, how its
   author is named, how desktop users install PEx Easy, and how you try
   the website before the announcement. They change texts that go
   public, so they come before the final checks.
5. **Me: what F1 to F4 change, then the final checks** (D144): the full
   test suite, `R CMD check`, the full cross-check, the web check and a
   review of everything changed since 11.9. 1 batch.
6. **You: merge, then turn on Pages and Issues.** Once the merge's
   workflow has made the `gh-pages` branch: Settings, Pages, "Deploy
   from a branch", `gh-pages`, root; and Settings, General, Features,
   Issues. The website goes live.
7. **You: try the website (F4), then announce it.**

### 7.2 Important, not urgent: the first updates after the release

8. **A unit for each cost** (D10), per cycle or per year. A yearly cost
   typed into a model with monthly cycles counts 12 times, with no
   warning: the likeliest serious mistake of a beginner. The grids and
   the guide say "per cycle" today. 1 to 2 batches; it can move before
   the release if you wish.
9. **WARDEN's other corrections** (D114 to D116, approved), with the
   reports for its author (A2, A3). PEx Easy already refuses or warns
   about most of them, and it does not call the summaries. 2 to 3
   batches.
10. **A simulation's results over time in the app** (9.12b; R has them
    since 9.12a). 1 batch.
11. **Smaller correctness items** (D126, D142, D37) and **test gaps**
    (`run_sim_parallel()`'s PSA edge cases, the DSA and PSA buttons in
    `testServer()`, the browser code). 2 batches.

### 7.3 Small, best done at the release

12. **The published copy should not grow.** At each publication the
    workflow adds the whole website to the `gh-pages` branch and keeps
    the old copies, so each new version of the web engine adds about
    50 MB to the repository. Keeping only the latest copy takes one
    line. Me, before the trial pull request.
13. **A release "v1.0.0" on GitHub** after the merge: a fixed version to
    cite, and, optionally, a DOI from Zenodo, which needs your Zenodo
    account. Tiny.
14. **Phones.** A first visit downloads 52 to 62 MB (54 files; 62.3 MB,
    or 51.8 MB where the host compresses them) and needs memory. Try
    it on your phone under F4; the About page can then say whether a
    computer works better. Tiny.
15. **The note on WARDEN's Markov article** (D45; after the launch, as
    decided under E5). Tiny.
16. **Optional:** visitor numbers (none today, as the privacy text
    says); the label "forked from WARDEN" at the top of the repository,
    which GitHub's support removes on request (GitHub's search also
    ranks a fork lower).
16a. **The curves of WARDEN's uncertainty article in the full
    cross-check** (11.30, D172): compare PExEasy's corrected
    `ceac_des()` with `pex_ceac()` at every threshold, drop the filter
    of positive net benefits in `tools/pex_crossvalidate.R`, and say so
    in the validation article when the CSV is written again. Me. Tiny.

### 7.4 After version 1

17. Simulations run in the browser (B1, B2c), 4 to 5 batches; CRAN (B2:
    a named maintainer, WARDEN's author's view); comfort, display and
    more results (6.3, items 15 and 16); D150's limits, which matter
    only on a shared R server; the "i" buttons; the postponed features
    (5.4); WARDEN's own to-dos (the Mori package, `pat_i`).

### 7.5 Questions for you

#### F1. Where the website lives

- **GitHub Pages (recommended).** Free and already set up: each merge
  into `main` publishes the website. Pros: nothing new to sign up for;
  the privacy text already names GitHub. Cons: GitHub asks a site to
  stay under 100 GB of downloads a month, about 1,700 first visits
  (return visits mostly reuse what the browser kept); above it, GitHub
  may email or stop serving the site; no visitor numbers.
- **GitHub Pages with a domain of your own** (such as a .org name, 10 to
  20 dollars a year). Pros: a short address that stays if the website
  ever moves, and the github.io address redirects to it. Cons: a yearly
  payment and a registrar account; a lapsed name can be bought by
  anyone, who could then put anything at the address that papers cite.
  A domain can also be added later.
- **Cloudflare Pages.** Free, with no download limit and optional
  visitor numbers without cookies. Cons: a second account; GitHub must
  hold a key to publish there; the privacy text must name Cloudflare;
  files over 25 MB are refused (the largest is 17.2 MB today).
- **A server that runs R** (shinyapps.io or similar). Pros: a small
  first download, quick on phones. Cons: models leave the visitor's
  computer, so the privacy text changes; the free tier allows about 25
  hours of use a month, then it is paid; the server needs D150's limits
  and upkeep; the web build changes.

#### F2. How PEx Easy's author is named

DESCRIPTION, `citation("PExEasy")` and the website's list of authors
show "PEx Easy maintainer", a placeholder, while the note names you.

- **You, as author and maintainer (recommended),** with the project
  address. The citation reads "Shamim MA (2026). PExEasy: ...", with
  the note "Made by Claude, Anthropic's AI model, from the ideas of
  Muhammad Aaqib Shamim". Claude is credited in the note rather than as
  an author, as journals' rules on AI ask: an author must be able to
  answer for the work. Pros: matches the note; people can cite you; no
  placeholder in public; CRAN later needs a named person anyway. Cons:
  your name in each citation; questions may come to the address.
- **A project name ("The PEx Easy project")** with the project address.
  Pros: no personal name in citations. Cons: the note names you anyway;
  a citation without a person reads as less accountable; CRAN needs a
  person.
- **The placeholder for now.** Pros: nothing changes. Cons: citations
  made now keep "PEx Easy maintainer", which looks unfinished next to
  the note.

#### F3. How desktop users install PEx Easy

WARDEN's engine is compiled code (C++), so installing from GitHub needs
compilers: Rtools on Windows, Apple's command line tools on a Mac.

- **R-universe (recommended).** A free service of rOpenSci that builds
  ready-made copies for Windows, Mac and Linux after each change. One
  install line, no compilers. Your part, once: a repository named
  `aaqibsh.r-universe.dev` holding one small file that I write, and
  R-universe's GitHub app (it asks only to read and write commit
  statuses). Pros: no compilers; a simulation made on the website then
  runs on the desktop with the corrected engine (D103) after one line.
  Cons: one more service tied to your account; a new version appears
  up to about an hour after a change.
- **From GitHub only, as now.** Pros: nothing to set up. Cons: work
  computers often forbid installing compilers; compiling takes minutes
  and its errors confuse beginners; a web user who runs a simulation is
  likelier to fall back to CRAN's WARDEN, with the old random numbers.

#### F4. How you try the website before the announcement

- **A quiet start (recommended).** After the merge, the website is live
  at its address but not announced. You try it on your own computer and
  phone, I fix what you find, and you announce it when satisfied. Pros:
  exactly what visitors will see, at the real address, on your devices;
  nothing to install. Cons: anyone who finds the address sees it before
  your approval (unlikely without an announcement, and the About page
  says how finished it is); search engines may list it within days.
- **A preview before the merge.** The trial pull request keeps the built
  website as a download, which you open with one command in R. Pros:
  nothing new is public until you approve. Cons: needs R and a few
  steps; not the real address or your phone; you would look again after
  the merge.
- **Screenshots and a short recording from me,** of each page in the
  three browser engines. Pros: no effort for you. Cons: you cannot
  click through it yourself; the recording shows this computer's speed,
  not yours.

### 7.6 Your answers (22 December 2026)

"Add support@ipen.page as a contact point, remove anthropics ai model,
Why do we need it in the footer everywhere it would look odd, let's
do 12 13 16, and what is 15 explain, and after that we will start
working can you postpone the validation checks to after I try the
website (public but not announced per se) let's continue teach me /
Okay, let's defer 8-11".

- **Done (11.12):** the address support@ipen.page in DESCRIPTION, the
  About page, the card, the README, the issue forms and
  `.github/SECURITY.md`; the note "PEx Easy was made by Claude, from
  the ideas of Muhammad Aaqib Shamim", no longer in the footer; item 12,
  one commit on `gh-pages`.
- **Item 13**, the release, comes last, after your trial and the final
  checks, so that the version people cite holds the fixes your trial
  brings; a DOI from Zenodo is optional and is set up before it.
- **Item 16:** the label "forked from WARDEN" is removed by you, in the
  repository's settings, before the trial pull request, which leaving
  the fork network would delete. Visitor numbers need a counting
  service: GoatCounter is proposed (free, no cookies, IP addresses not
  kept), for your approval.
- **Item 15** is explained in the chat: WARDEN's Markov example counts
  the start twice and leaves out the last cycle (D45).
- **F4:** a quiet start, as your words say: the website goes public,
  unannounced, and you try it. **F1:** GitHub Pages, as set up, unless
  you choose otherwise. **F2 and F3** stay open.
- **The order:** you leave the fork network, then turn on Actions; the
  trial pull request; the merge, Pages and Issues; your trial; the
  final checks (D144); the release; the announcement. Items 8 to 11
  come after the release.

### 7.7 Your answers, continued (22 December 2026)

"If easy we will correct it pre my view too (for me too), why do we
need visitor number but regardless can do item 16, but before teach me
how to do these GitHub things from mobile because I can't see fork
remove option but allow all actions is on, can use maintainers and I
will add names later (remind before v1 after my personal test), if
r-universe is good go ahead".

- **Item 15, done (11.13):** PEx Easy's copy of WARDEN's Markov article
  counts each cycle once (4.00 rather than 4.90 undiscounted QALYs
  without the intervention), with a dated note at its top. The app's
  example `warden_markov` still reproduces WARDEN's article (G2).
- **Item 16:** your screenshot showed the settings of another
  repository, which is not a fork, so it has no "Leave fork network".
  The steps from a phone are in the chat. Visitor numbers are approved
  in principle; the counting service waits for your choice (G3).
- **F2:** the name stays "PEx Easy maintainer" for the trial; you add
  the names later. **Reminder:** before the release, once your trial is
  over, I ask you for the names (item 13; D152).
- **F3, done (11.14):** the README and the web version's dialog for
  running a simulation install PEx Easy from R-universe, and keep
  GitHub's line (D153). You set it up after the merge, since R-universe
  builds the default branch, which holds WARDEN until then. The trial
  checks the line.
- **Corrections to 7.5.** F1: "the github.io address redirects to it"
  could not be confirmed in GitHub's documentation. F3: R-universe's
  documentation names ready-made copies for the current release of R;
  with an older R, or on Linux, R builds PEx Easy from the source, as
  from GitHub.
- **Found (11.13):** two tests of the app's About card cannot both
  pass since 11.12 (G1).
- **The order:** you leave the fork network, then check that Actions
  are on for PExEasy itself; the trial pull request; the merge, Pages,
  Issues and R-universe; your trial; the names (F2) and the final
  checks (D144); the release; the announcement.

#### G1. The email address on the app's About card

A test from 11.10 asks every link of the card to open in a new tab, so
that the app never leaves its page; a test from 11.12 asks the email
link to open in the same tab. Changing a test needs your permission.

- **A new tab, like the card's other links (recommended).** Pros: the
  app always stays as it is. Cons: with a mail program (Outlook, Apple
  Mail), some browsers leave an empty tab behind. Changes both tests:
  11.10's no longer expects the old link to the About page, which the
  address replaced, and 11.12's expects the new-tab attributes.
- **The address as plain text,** with the link to the About page's
  section on reporting back. Pros: nothing opens by surprise. Cons: the
  address is copied by hand. Changes 11.12's test only.
- **As now,** in the same tab. Pros: no empty tab. Cons: where webmail
  handles email links, the click replaces the app by the webmail page;
  the browser asks first only if the model has unsaved changes.
  Changes 11.10's test only.

#### G2. The app's example `warden_markov`

- **Count each cycle once now, before your trial (recommended).** Pros:
  the app and the corrected article agree; no example shows a number
  known to be wrong. Cons: the example no longer reproduces WARDEN's
  own article (its description says so); an existing test's reference,
  `pex_markov_vignette()`, and the cross-check rows of the example
  change, which needs your permission; I rerun those rows.
- **Keep it as WARDEN's article, and correct it after the release.**
  Pros: nothing changes now. Cons: your trial shows 4.90 rather than
  4.00 QALYs, explained only in its description.

#### G3. Counting visitors

- **GoatCounter (recommended).** Free for a site like this, no cookies,
  no IP addresses stored; it counts pages, the country, the browser and
  the page a visitor came from. A model in a link stays after the #
  sign, which is never sent. Your part: an account at goatcounter.com
  (support@ipen.page can be its login), whose code you send me; the
  privacy text then names GoatCounter.
- **Cloudflare Web Analytics.** Free, no cookies. Cons: a Cloudflare
  account, and its script comes from Cloudflare's address.
- **None.** Pros: nothing to set up; the privacy text stays "nothing is
  counted". Cons: no way to know whether anyone uses PEx Easy, or which
  pages, or to see the download limit (F1) coming.

### 7.8 Your answers, continued (22 December 2026)

"left fork network and allowed workflows. / is the universe part
required for me to view and test the platform online on a openly
accessible URL before announcing it. / All Q as recommended / Do opine
first quick if there's any other change you think you can do in 1 or 2
sessions, then we can do one of those things which we postponed for
later. We can do them now."

- **Done by you:** PExEasy left the fork network, and its workflows are
  allowed. The trial pull request follows (E8).
- **R-universe** is not needed for the trial of the website, which runs
  in the browser from GitHub Pages; it serves installing PEx Easy in R,
  and you set it up after the merge, whenever you want to try that line.
- **G1 and G2, done (11.15):** the email address on the About card opens
  in a new tab, like the card's other links; the example `warden_markov`
  counts each cycle once. **G3:** GoatCounter, once you have created its
  account and sent me its code.
- **A postponed item now (my view, for your choice):** item 8, a unit
  for each cost (1 to 2 batches), as it prevents the likeliest silent
  error; else item 10, a simulation's results over time in the app (1
  batch). Items 9 and 11 take 2 to 3 batches and change little that
  users see.

### 7.9 Your answer, continued (22 December 2026)

"Do all the things for release except big checks", read as a yes to
the questions open at the time.

- **Done (11.16, item 13):** the six tests that differed in their last
  digits on Windows and on Macs compare within a tolerance; the web
  check no longer counts an error of a page that Shinylive reloads;
  parallelly in Imports, so that the app counts the cores without
  starting R sessions; option B: these notes moved into `notes/`, which
  the website does not publish (D154). The Mac crash is fixed (no crash
  in the macOS check of 78bb7b0), so its temporary step is gone.
- **Before the merge (me):** every check of the trial pull request
  passes.
- **Then:** you merge, turn on Pages and Issues, and set up R-universe;
  your trial; the names (F2), which I ask you for after your trial; the
  final checks (D144); the release; the announcement. G3 waits for
  GoatCounter's code, and the postponed item for your pick (7.8).

### 7.10 Your answers (23 December 2026)

You merged the trial pull request and turned on Issues ("I did 1-2"),
then chose option A for your own website: "Keep it A and enable. Once
ready, tell me I will shift to my website developer and ask him to link
the website to this (he will work on my laptop) / It's cloud flare".

- **Done (11.17, D155):** the package names the address
  `https://pexeasy.ipen.page/` (the app at `.../app/`), and each
  publication keeps it as GitHub's custom domain.
- **Your developer, on your laptop:** a CNAME record `pexeasy` to
  `aaqibsh.github.io` in Cloudflare, "DNS only"; then the merge of the
  pull request; then, in Settings, Pages, the custom domain and
  "Enforce HTTPS"; a link from your website.
- **Then, as before:** R-universe; your trial; the names (F2), which I
  ask you for after your trial; the final checks (D144); the release;
  the announcement.

## 8. What is due, by stratum, and what to add (25 December 2026)

Written after 11.101, when items 3 and 4 of the last list were done
(except the definitions, which the user left out for now). `notes/calls.md`
holds a call on every open point; its "Later" items are gathered here.
The user's answers (8.6) changed the order: building comes first.

### 8.1 Before the public release (these block it)

1. **Me: the testing pass.** Its first batch applies the calls
   (`notes/calls.md`). Then the full suite in both locales, `R CMD
   check`, the full cross-check with its large runs, the web check in
   three browsers (with the cards added since 11.9) and a review of
   everything changed since 11.9; then I fix what fails. 2 to 4 batches.
2. **Me: the checks by hand.** The reference cases and NICE's severity
   values against the current documents; the price snapshot rebuilt; the
   workbook and the Word files opened in LibreOffice.
3. **You: one workbook opened in Excel and one report in Word** (I have
   neither).
4. **You: the trial on the preview**, after the pass.
5. **You: the names (F2) and the marketing description** (D174).
6. **The merge into main**, after your go: the public site still shows
   23 December's version.
7. **A native reader for each language** (D231), or the list says "beta"
   until then.

### 8.2 At the release (small)

8. The release v1.0.0 on GitHub, with a DOI from Zenodo (your account).
9. R-universe (D153): you create its small registry repository; I give
   the steps.
10. The reports to WARDEN's author and to the other packages' authors (A2,
    A3): I draft, you send. Not drafted yet.
11. Phones: you try the site on a phone; the About page then says whether
    a computer works better (a first visit downloads 52 to 62 MB).
12. Optional: visitor counts (G3, which waits for GoatCounter's code), and
    GitHub's "forked from WARDEN" label, which GitHub's support removes on
    request.

### 8.3 The first updates after the release

13. Everything the app computes in the report, methods and R script: the
    PSA of every scenario and subgroup (D185, D187), the CHEERS checklist
    as an appendix (D189), the verification checks (D224), the
    distributional analysis (D229).
14. The builder: a life table in its formulas, with times from rates that
    change at given ages (D149, D192); its partitioned survival model held
    at the general population's risk of death (D195, D225).
15. A Kaplan-Meier curve with a tail fitted to the later data only (D184).
16. Speed and messages: `qtimecov()`'s own messages, then PExEasy's
    duplicate checks dropped (D171); the engine's build cached in the
    workflows (D181).
17. The test gaps: `run_sim_parallel()`'s PSA edge cases, the DSA and PSA
    buttons in `testServer()`, tests of the browser code.
18. Small items: the Dirichlet in an example (D183), a simulation template
    (D210), names of pasted matrices (D208), a `pex_verify()` check of
    utilities above the norms (D226), other EVSI designs and the EVSI
    card's choices saved (D106), the EVPPI over a range of thresholds
    (D50), analyses in a simulation's R script (test question 6), four
    more reference cases (D190). Done by 11.109 to 11.116 (D241 to D248)
    but HIQA's reference case (Ireland), whose site was down: add it from
    its 2025 guidelines when they can be read.

### 8.4 After version 1 (bigger, on request)

19. Left out for now by the user: the "i" buttons with referenced
    definitions.
20. Languages, phase 2: labels, notes, messages and reports (D231).
21. WARDEN's own to-dos: the Mori package for the parallel engine, `i`
    renamed `pat_i`.
22. CRAN (not the goal); the event limit as a setting (D150; kept fixed:
    it guards the website against runaway files, and no real model needs
    more); Sobol points; IMIS; a binomial likelihood for calibration (done,
    11.118, D250); log-normal study costs (left out, D251); the Tegaderm
    tree's PSA (done, 11.119, D251); the cancer example's coefficients in
    its PSA (done, 11.120, D252); HAS's falling discount rate (done, 11.117,
    D249).

### 8.5 What to add: Claude's opinion

1. **Nothing new before the testing pass and your trial.** A wrong number
   found by a reviewer costs a free HTA tool more than any missing
   feature, and about 250 test blocks have never run together.
2. **A source for each parameter.** One column ("Source"), carried into
   the report, the methods, the Word files, the workbook and the CHEERS
   checklist. Reviewers ask first where each number comes from. Small.
3. **A live Excel model.** Cohort models and trees written as Excel
   formulas, with the PSA's samples and results as values. Many HTA
   bodies and reviewers expect a model they can open in Excel, and the
   sandboxed formulas make the translation possible. Large: the main
   project after version 1.
4. **Outside users before the announcement.** Five modelers try it, then a
   10-minute tutorial and three short videos. Their feedback should steer
   the next features more than this list.
5. **The report holds everything the app computes** (8.3 item 13).
6. **A Kaplan-Meier curve with a tail fitted to the later data** (8.3 item
   15), as appraisals often do.
7. **Accessibility basics:** keyboard use of the grids, labels for screen
   readers, contrast. Public bodies may require them.
8. **Not now:** languages phase 2, a check of a partitioned survival model
   against a state transition model (TSD 19), model averaging of curves, more distributions or samplers, more cross-checks
   of niche packages, CRAN, a hosted server.

### 8.6 Your answers (25 December 2026)

"Not at all, no testing passes now, we have to keep developing now, test
passes come later, it is an iterative thing not getting all ready now even
before a formal release / Infectious model and disease transmission is out
of question, never in our plan remove it. / Work on all the other
tool-improving things you've mentioned / And amongst future things, we will
defer doing pilot testing with others just before release, live Excel comes
after first release, work on sources for parameters"

- **Testing passes:** later, in iterations, not now. The calls of
  `notes/calls.md` that change code or tests are applied while building
  (11.102), without running the tests.
- **Infectious-disease and transmission models:** never; removed from the
  plan.
- **Pilot testing with other modelers:** just before the release.
- **A live Excel model:** after the first release.
- **The order of work now:**
  1. the calls that change code or tests (11.102);
  2. a source for each parameter;
  3. everything the app computes in the report, methods and R script (8.3
     item 13);
  4. a Kaplan-Meier curve with a tail fitted to the later data (item 15);
  5. the builder's life tables and death floor (item 14);
  6. faster changing-curve simulations and the engine's build cache
     (item 16);
  7. accessibility basics (8.5 item 7);
  8. the small items (item 18);
  9. then 8.4's smaller items. Languages phase 2 comes last, as I advised
     against it for now.
- **Moved to the testing pass:** the test gaps (item 17), which are testing
  work rather than improvements to the tool.

### 8.7 Features that would make the tool more complete (25 December 2026)

Asked by the user after 11.122 ("what more features ... exhaustively, be it in
our deferred list or not"); not tests, checks or release work. Value H/M/L;
size S (about one batch), M (2 to 4), L (5 or more). Not yet chosen.

**A. New kinds of models.** 1. A decision tree followed by a Markov model
(H, M). 2. Diagnostic tests and screening: accuracy builds the branches,
tests in a row, screening intervals with a preclinical state (H, M-L). 3. A
Markov model run person by person, with histories (M, M). 4. Cycles that
change length (M, M). 5. A cohort with a mix of ages and sexes, run as
weighted groups (M, S). 6. A state-transition model from a partitioned
survival model's patient data, TSD 19 (M, M; was "not now"). 7. More
templates and replicated published models (M, S each).

**B. Where the numbers come from.** 8. Meta-analysis of an input, fixed or
random effects (H, S-M). 9. Bucher indirect comparison (M, S). 10. Network
meta-analysis in the tool (M, L). 11. MAIC and STC, TSD 18 (H, M). 12.
Expert elicitation, SHELF-style fits and pooling (H, M). 13. A distribution
calculator with the distribution drawn (H, S). 14. A converter of rates,
probabilities, odds and relative risks, medians (M, S).

**C. Costs.** 15. Drug costs from dosing: weight or body surface, vials,
wastage, dose intensity, schedules, stopping rules (H, M). 16. Resource use
times unit cost tables per state (M, S). 17. Productivity and informal care
costs; payer and societal views side by side (H, M). 18. Discounts and
managed entry agreements (M, S-M). 19. A price drop at patent expiry (L, S).

**D. Outcomes beyond QALYs.** 20. Natural-unit outcomes in cohort models and
trees (events, cost per event avoided, cost-consequence table) (H, M). 21.
DALYs (H, M). 22. Cost-benefit and return on investment (M, S-M). 23.
Extended CEA, financial risk protection (M, M). 24. Health displaced by the
budget impact; NICE's 20 million pound flag (M, S). 25. MCDA (L, M). 26.
Number needed to treat and absolute risk reduction (M, S).

**E. Survival curves.** 27. Fits with covariates such as age and sex (H,
M-L). 28. A test of proportional hazards (M, S). 29. Piecewise exponential
fits (M, S). 30. Long-term data or expert opinion in the extrapolation;
blended curves (H, M). 31. Relative survival fits in the app, with cure,
TSD 21 (M, M). 32. Treatment switching adjustment, TSD 16 (H, L). 33.
Bootstrap curve uncertainty (L, S-M). 34. A model selection report, TSD 14
and 21 (M, S).

**F. Uncertainty and value of information.** 35. A price-acceptability
curve and value-based prices from the PSA (M, S). 36. A regression
metamodel of the PSA (M, S). 37. The value of information per scenario and
subgroup (M, S-M; was "if asked"). 38. EVSI of a survival trial (M, M). 39.
The value of implementation (L, S). 40. Weighted scenarios averaged in the
PSA (structural uncertainty) (M, M). 41. The PSA of the DCEA (L, M; was
later). 42. IMIS, MCMC, Sobol points (L, S-M; put off). 43. Calibration of
patient-level simulations (M, M-L).

**G. Simulations.** 44. Patient histories as timelines (M, S). 45. The
builder: resources, characteristics that change over time, treatment
sequences (M, M each). 46. The spread of outcomes per patient (L, S).

**H. Outputs.** 47. Any plot downloaded as PNG, SVG or PDF (H, S). 48. Plots
styled (titles, names, colors, ranges) (M, S-M). 49. PowerPoint slides (M,
M). 50. NICE submission tables (M, S-M). 51. A plain-language summary (M,
S). 52. Models imported from an Excel template, CSV files or heemod (M-H,
M). 53. Philips and AdViSHE checklists (L, S).

**I. The app.** 54. The model drawn with the mouse (H, L). 55. Formula help
while typing (H, M). 56. A map of where each input is used (M, S-M). 57.
Notes and review comments on rows (M, S-M). 58. Named versions and two
versions' results side by side (M, S-M). 59. Units on inputs (M, S-M). 60.
Phone layout; dark mode (L, M and S). 61. Offline after the first visit (M,
M). 62. A teaching mode with checked exercises (H, M).

**J. Built-in data.** 63. Utility norms of more countries (H, S-M). 64.
EQ-5D value sets and 5L to 3L mapping (M, M). 65. Thresholds by country (M,
S). 66. GBD disability weights, for 21 (M, S). 67. Unit costs by country
(L, M).

**K. New uses.** 68. Within-trial CEA (M, M). 69. QALYs from repeated EQ-5D
(M, S). 70. The best set of programmes under a budget, WHO-CHOICE style (M,
M). 71. Headroom for early HTA (M, S).

**L. Put off earlier.** 72. A live Excel model, after the first release (H,
L). 73. The "i" buttons with referenced definitions (M, M). 74. Languages,
phase 2 (M, L). 75. HIQA's reference case, when its site works (L, S).

**Not recommended:** transmission models (never); a hosted server, accounts
or live co-editing; WARDEN's own upkeep (Mori, `pat_i`), which is not a
feature.

**Claude's order:** 20; 47; 13 and 14; 8 and 9; 15; 1; 2; 21, 65 and 66; 30,
28 and 29; 17 and 63. Then 11, 12, 55, 62, 52.

The live list is now `notes/MASTER.md` (same numbers, items 76 to 90 added,
with the checks and release tasks and the gaps of the code), shown as a
private page built by `notes/master/build.R`.

### 8.8 Your choice of what to build (25 December 2026)

"I decided you may work on 1-6,76,12-42,78-84,44-48,54-56,58-60,62-71,73,85-90;
and you may keep Deferred (for now)- 7-11,43,49-53,72,57,61,74,75,77. Opine"

Recorded in `notes/MASTER.md` as Chosen (70), Deferred (17) and Done (13, 20,
47). Claude's opinion, asked for: bring back 8 and 9 (small, the parameters'
sources); defer 87, 89 and 90; re-scope 86 to speeding up the R engine; do 88
after the testing pass; and an order in groups (quick wins, costs, outcomes
and equity, model structures, uncertainty, survival, simulations, the app, new
uses). Waiting for the user's answer on these.

Answer (25 December 2026): "Changes 2-5 as you recommended, but not 1. Now start
building non stop and minimal tests only". So 87, 89 and 90 deferred, 86
re-scoped (speed up the R engine), 88 after the testing pass, 8 and 9 stay
deferred. Building in Claude's order of groups, group 1 first.

