# PEx Easy: decision log

This file records every significant build decision where a reasonable
team could have gone another way. Each entry gives the choice made, the
main alternatives, why, and what would make us revisit it. Items marked
**\[discuss\]** are the ones most worth talking through. Claude’s calls
on the open ones, made on 25 December 2026 under the user’s delegation,
are in `notes/calls.md` (D232).

Status key: **Adopted** (built this way), **Deferred** (consciously left
for later), **Open** (needs your input before going further).

------------------------------------------------------------------------

## A. Scope and terminology

### D01. Model type for v1 is the Markov cohort model — Adopted

- **Clarification on terms.** A Markov cohort model is *discrete-state*
  and *discrete-time*: the cohort moves between a fixed set of health
  states once per cycle. Discrete event simulation (DES) is
  *individual-level* and *continuous-time* (events happen at any
  moment), so DES is “discrete event”, not “discrete time”. Your intent
  (cohort/Markov now, DES later) is exactly what was built.
- The model spec carries `type = "markov"` so partitioned survival
  models (likely the next most requested type in oncology) and decision
  trees can be added later and reuse settings, parameters,
  costs/utilities, PSA/DSA and results code.
- **Revisit when:** you want partitioned survival (PSM) or decision
  trees.

### D02. “Interventions” means comparing strategies — Adopted **\[discuss\]**

- Interpreted as cost-effectiveness of interventions versus comparators
  (cost-utility analysis: costs, QALYs, life years, ICERs, NMB). Not
  cost-of-illness or budget impact.
- **Revisit when:** you meant something narrower (for example, a
  specific intervention class) or want budget impact analysis.
- **Answered (D143):** kept.

------------------------------------------------------------------------

## B. Architecture

### D03. A Shiny app inside the WARDEN package — Superseded by D81

- The browser tool is an R Shiny app shipped in this package and
  launched with
  [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md);
  [`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  returns the app object for hosting (shinyapps.io, Posit Connect,
  ShinyProxy, Docker).
- **Alternatives considered:**
  1.  *Pure JavaScript app* (static site, engine in JS). Zero install
      and very fast, but would not use the R package and would duplicate
      the engine in a second language that HTA reviewers rarely audit.
  2.  *JS front end + R API (plumber)*. Clean separation, but adds
      `plumber`, a second codebase, and deployment complexity for no
      gain at this stage.
  3.  *Separate package* (for example `pexeasy/` that imports WARDEN).
      Cleaner separation of concerns, but two packages in one repo
      complicates checks and releases.
  4.  *Shinylive/webR* (R compiled to WebAssembly, runs fully in the
      browser). Attractive for zero-install use later; WARDEN’s C++ code
      would need a WebAssembly build first.
- **Why:** reuses R (which HTA bodies such as NICE accept for
  submissions), keeps one language for engine and UI, and Shiny apps can
  be hosted so that tier-1 users only need a URL.
- **Revisit when:** you decide on hosting, or want a zero-install
  offline version (then evaluate Shinylive).

### D04. A dedicated cohort engine, not WARDEN’s DES engine — Adopted **\[discuss\]**

- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) can run
  a Markov model (see the `example_markov` vignette) by treating each
  cycle as an event, but life years come out wrong and need manual
  post-processing, each cycle is evaluated through the DES machinery,
  and PSA would loop over simulations in R.
- PEx Easy has its own vectorized cohort engine (`R/pex_engine_f.R`). It
  evaluates every PSA sample (or DSA variant) at once as a vector, loops
  only over cycles, and keeps memory at O(runs × states²) per cycle.
- It reuses WARDEN where that is the right tool:
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
  for PSA sampling.
- **Revisit when:** hybrid models are needed (for example, a Markov
  model that hands patients to a DES), at which point a bridge to
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) makes
  sense.
- **Answered (D143):** kept.

### D05. Function prefix `pex_` and file names `pex_*_f.R` — Adopted

- Keeps the cohort API clearly separate from the DES API in one
  namespace
  ([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  …). Follows the existing `*_f.R` file convention.
- **Revisit when:** the package is renamed or PEx Easy is split out.

### D06. Dependencies: `shiny`, `bslib`, `jsonlite` added to Suggests only — Adopted **\[discuss\]**

- CLAUDE.md asks for no new dependencies without asking. A browser app
  in R is impossible without a web framework, so this was the minimum:
  - `shiny (>= 1.11.0)` in **Suggests** (not Imports). The modeling
    engine works without it; only
    [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
    needs it, and it says so clearly if missing. Version 1.11.0 (2025)
    is the first with `updateOn = "blur"`, which makes text and number
    boxes report a value when you leave them rather than on every
    keystroke, so a half-typed number such as `0.` never reaches the
    model. The app checks the version when it starts.
  - `bslib (>= 0.6.0)` and `jsonlite` in **Suggests**. Both are already
    hard dependencies of `shiny`, so they add nothing to install.
    `jsonlite` is used for saving and loading models.
  - `graphics` and `grDevices` in **Imports**. They ship with base R.
- No `DT`, `rhandsontable`, `ggplot2`, `plotly`, `shinyjs`, or `golem`.
  Editable tables use a small built-in JavaScript grid (D24); plots use
  base R graphics (D25).
- **Revisit when:** you are happy to add packages for richer UI (for
  example, interactive plots), or must support shiny older than 1.11.0
  (the alternative is a debounce, which can still send half-typed
  values).
- **Answered (D143):** kept.

### D07. Model specification is a plain list of data frames, saved as JSON — Adopted

- The model is a `pex_model` object: `settings`, `states`, `strategies`,
  `parameters`, `calculations`, `transitions`, `state_values`,
  `entry_values`, `cost_categories`, `tables`. All tables are “long”
  data frames (one row per item), which map 1:1 to JSON arrays and are
  easy to diff, validate, and generate from the UI.
- `spec_version` is stored in every file so the format can evolve
  safely.
- **Why JSON and not RDS:** human-readable, diffable in Git,
  language-neutral, and safe to load. Loading untrusted `.rds` files has
  had a code-execution vulnerability (CVE-2024-27322).

------------------------------------------------------------------------

## C. Modeling conventions (these change numbers: please review)

### D08. Within-cycle correction defaults to the trapezoidal (life-table) method — Adopted **\[discuss\]**

- Options: `"trapezoid"` (default), `"start"` (beginning of cycle),
  `"end"`.
- Trapezoid uses the average of the cohort at the start and end of each
  cycle. With constant values it equals the classic half-cycle
  correction, and it is the default in heemod and widely recommended
  (Elbasha and Chhatwal 2016).
- **Not implemented:** Simpson’s 1/3 rule. **Revisit when:** a
  submission needs it.
- **Answered (D143):** kept: trapezoid by default; Simpson’s rule
  postponed.
- **Built (11.63, D193):** `correction = "simpson"`.

### D09. Discounting by exact time, at cycle start by default — Adopted **\[discuss\]**

- Discount factor for cycle *t* is
  `1 / (1 + r)^((t - 1) * cycle_length)` (`discount_timing = "start"`,
  default) or `1 / (1 + r)^(t * cycle_length)` (`"end"`). With `"start"`
  and annual cycles, year 1 is undiscounted (the common NICE
  convention). Costs and effects have separate rates (default 3.5% each,
  the NICE reference case).
- `"end"` exists because the textbook HIV model (Briggs, Claxton and
  Sculpher
  2006. counts and discounts at the end of each year; without it that
        published result cannot be reproduced.
- **Not implemented:** mid-cycle timing; annual-step discounting when
  cycles are shorter than a year (all months of year 1 undiscounted).
- **Revisit when:** a target HTA body uses another convention.
- **Answered (D143):** start of cycle stays the default; mid-cycle
  timing and, for cycles shorter than a year, discounting by whole years
  are added later.
- **Built (11.45):** `discount_timing = "middle"` uses
  `(1 + r)^-((t - 1/2) h)`; `discount_steps = "year"` discounts a cycle
  as the start, middle or end of the year it starts in, exponent
  `floor((t - 1) h) + 0, 1/2 or 1`. A cycle that spans two years counts
  for the year it starts in. With cycles of a year or longer it changes
  nothing (equal for one year; longer cycles have no year to round to).
  Scenarios can change it; the R script writes it only when it is
  `"year"`.

### D10. Units: utilities are annual, costs are per cycle — Adopted **\[discuss\]**

- Utilities are entered as annual QALY weights and multiplied by the
  cycle length automatically. Costs are entered *per cycle* and used as
  is. Life years are computed automatically from states not flagged as
  dead.
- The UI labels both units explicitly. This is the most common
  spreadsheet convention but is a classic source of errors, so it is
  worth confirming.
- **Alternative:** enter annual costs and scale them by cycle length.
- **Answered (D143):** each cost row gets a unit, per cycle or per year,
  and yearly costs are scaled by the cycle length; older files read as
  per cycle (later). Built as a unit for each cost category (D178).

### D11. One-off values on entry to a state — Adopted

- Besides per-cycle values, each state can carry one-off costs (per
  category) and a one-off QALY change applied to everyone who *enters*
  the state during a cycle (for example, cost of death, cost of a stroke
  event, an event disutility). Inflow excludes people who stay in the
  state. These are not half-cycle corrected and use the same discount
  factor as their cycle.
- Up-front costs at model start can be written as a per-cycle cost with
  `ifelse(cycle == 1, cost_surgery, 0)`.

### D12. Each strategy has its own explicit transition matrix and values — Adopted **\[discuss\]**

- No hidden inheritance: what you see for a strategy is what is used. In
  R, a row with `strategy = NA` is a shorthand that is expanded into an
  explicit copy for every strategy. In the app, a new strategy starts as
  a copy of the first strategy’s transitions and values, and *Add a
  copy* copies any other strategy (D61).
- **Alternative:** one shared matrix with per-strategy overrides (less
  typing, but harder to audit). **Revisit when:** models with many
  strategies become tedious to maintain.
- **Answered (D143):** kept; one shared table with changes per strategy
  is postponed.

### D13. Parameters are global; strategy differences live in expressions — Adopted

- A parameter such as `hr_new_drug` has one value (and one PSA
  distribution) shared by all strategies, which guarantees PSA draws are
  correlated across strategies. The new drug’s transition expression
  uses it; the comparator’s does not.
- **Alternative:** strategy-specific parameter values (like heemod’s
  `dispatch_strategy()`). Deferred.

### D14. Starting distribution is shared by all strategies — Adopted

- Each state has an initial proportion (must sum to 1). Results are per
  person. **Revisit when:** strategies need different starting states.

### D15. Complement keyword for transitions is `C` (also `#`) — Adopted

- A cell containing `C` (heemod convention) or `#` (TreeAge convention)
  gets `1 - sum(other cells in the row)`. At most one per row. `C` is
  therefore reserved and cannot be a parameter name.

### D16. Time variables available in formulas — Adopted

- `cycle` (1, 2, …, N), `time` (years elapsed at the *start* of the
  cycle, `(cycle - 1) * cycle_length`), and `cycle_length` (years).
  Example: `age = start_age + time`.

------------------------------------------------------------------------

## D. Uncertainty analysis

### D17. PSA distributions and parameterization — Adopted **\[discuss\]**

- `fixed`, `normal` (mean, SE), `beta` (mean, SE), `gamma` (mean, SE),
  `lognormal` (value = median, SE on the **log** scale, the usual way to
  enter a hazard ratio and its CI), `uniform` (min, max), `triangular`
  (min, mode = value, max).
- Sampling is by inverse CDF on seeded uniforms (one column per
  uncertain parameter, in parameter order). The same seed and model
  always give the same results, and this enables Latin hypercube or
  Sobol sampling later.
- The HIV example shows how to get a Dirichlet distribution without a
  dedicated type: each observed transition count is a gamma parameter
  with mean = count and SE = sqrt(count) (shape = count, scale = 1), and
  the probabilities are the counts divided by their row total, which is
  exactly Dirichlet-distributed.
- **Deferred:** a built-in Dirichlet type. Correlated parameters (for
  example multivariate normal regression coefficients) were added later
  (D53), and so was a helper that turns a 95% CI into a standard error
  (D60).
- **Answered (D143):** the Dirichlet type is postponed (B3).

### D18. DSA uses explicit low/high values only — Adopted

- Only parameters with both `dsa_low` and `dsa_high` are varied; nothing
  is varied implicitly. The UI has an explicit button to fill blanks
  from the PSA distributions’ 2.5% and 97.5% quantiles.
- The tornado defaults to INMB (well defined everywhere) with ICER
  available. ICER tornados are misleading when incremental QALYs cross
  zero.

### D19. Full incremental analysis with dominance and extended dominance — Adopted

- Strategies are sorted by cost; strongly dominated and then extendedly
  dominated strategies are removed iteratively; ICERs are computed along
  the frontier. A pairwise “vs comparator” table is also shown, with the
  CE-plane quadrant spelled out so a south-west ICER is never misread.

### D20. CEAC and EVPI per person — Adopted

- CEAC is multi-strategy (probability each strategy has the highest
  NMB), with the CEAF flag (strategy with the highest *expected* NMB).
  EVPI is per person. **Deferred:** population EVPI (needs population
  size and horizon), EVPPI.

------------------------------------------------------------------------

## E. Safety, correctness and performance

### D21. Formulas use R syntax inside a whitelisted sandbox — Adopted **\[discuss\]**

- Formulas look like spreadsheet formulas (`p_sick * hr`,
  `1 - exp(-rate * cycle_length)`). Every formula is parsed and its
  syntax tree checked against a whitelist (arithmetic, comparisons,
  `exp`, `log`, `min`, `max`, `ifelse`, and HE helpers such as
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)).
  It is then evaluated in an environment whose parent is the empty
  environment. This blocks
  [`system()`](https://rdrr.io/r/base/system.html), file access, `::`,
  assignment, and so on, which is essential before hosting the app
  publicly.
- **Correctness detail:** because PSA samples are evaluated as vectors,
  `min`/`max` are mapped to `pmin`/`pmax`, and
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html) is replaced by a
  version that recycles all arguments. Base
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html) would silently return
  a length-1 result when its test is a scalar, corrupting the PSA.
  Scalar-only constructs (`if`, `&&`, `||`, `sum`,
  [`c()`](https://rdrr.io/r/base/c.html)) are rejected.
- **Alternative:** point-and-click only (no formulas). Safer still, but
  too restrictive for real models. Unrestricted R is unsafe once hosted.
- **Answered (D143):** kept.

### D22. Invalid probabilities are hard errors, never clipped — Adopted

- Every transition matrix is checked for every cycle and every PSA
  sample: values in \[0, 1\] and rows summing to 1 (tolerance 1e-9 per
  value and 1e-6 per row). On failure the run stops and the message
  names the strategy, state, cycle and (for PSA) sample. Values must be
  finite. Utility above 1 or negative costs give warnings, not errors.

### D23. Vectorize over runs, loop over cycles — Adopted

- Deterministic, DSA and PSA all use one code path: a matrix of
  parameter values (rows = runs) evaluated as vectors. Expressions that
  do not depend on time are evaluated once; time-dependent ones once per
  cycle.

------------------------------------------------------------------------

## F. User interface

### D24. A custom lightweight grid editor in JavaScript — Adopted

- A ~300-line vanilla JS Shiny input binding
  (`inst/pexeasy/www/pex-grid.js`) provides spreadsheet-like editing
  (text, number, dropdown, checkbox cells, add/delete rows, paste from
  Excel). Avoids `DT` and `rhandsontable` dependencies and the
  focus-loss problems of re-rendering Shiny inputs.
- Details that matter for correctness:
  - The grid sends every edit with the row ids, so the server can tell a
    rename from a delete plus an add (D27).
  - Pasting a block from a spreadsheet fills cells from the one pasted
    into and adds rows to lists. Commas are never removed from numbers,
    because in many countries `0,6` means 0.6 and stripping the comma
    would give 6 (or 10 times a value with a thousands separator). Such
    cells turn red.
  - Enter and the arrow keys move between rows.
  - Deleting a state, strategy or cost category asks first and says what
    else is removed (D38).
  - All text is set with `.value`/`.textContent`, never as HTML.

### D25. Base R graphics for plots — Adopted

- Trace, tornado, CE plane, CEAC, EVPI are base-graphics functions,
  exported so R users get the same plots as the app. **Revisit when:**
  interactive (hover/zoom) plots are wanted. Revisited by D123: the app
  reads its plots at the pointer with Shiny’s own reports of its
  position.

### D26. Deterministic results recompute automatically; PSA and DSA run on demand — Adopted

- The base case takes milliseconds, so it updates as the model is edited
  (when the model has no errors). PSA/DSA have explicit run buttons.

### D27. Renames keep the model working — Adopted

- Grid rows carry hidden ids, so renaming a state or strategy keeps its
  transitions and values.
- Renaming a parameter, calculation or table rewrites every formula that
  uses it (calculations, transitions, costs and utilities, one-off
  values). R’s parser finds the names, so only whole names change: not
  parts of longer names, argument names (`ifelse(test = ...)`) or quoted
  text, and the layout of each formula is kept. Formulas that do not
  parse are left alone.
- A rename is passed on to formulas only when it is unambiguous: every
  row with the old name has the same new name (a table has a row per
  value), the old name is gone, and the new name is valid and used by
  nothing else. Otherwise (a duplicate, a swap of two names, a reserved
  name such as `cycle`, a name starting with a digit) the formulas keep
  the old name and the checks panel flags it, as before.

### D28. Guidance for tier 2 (non-HEOR researchers) starts as help text — Adopted / Deferred

- v1 has plain-language help on every tab, a glossary, a formula
  reference, templates, and an auto-generated plain-English
  interpretation of the results. A step-by-step guided wizard is
  deferred (see roadmap in `progress.md`).

------------------------------------------------------------------------

## G. Process

### D29. Commits and pushes go to the working branch only — Adopted

- At first `.claude/CLAUDE.md` forbade any use of Git, so nothing was
  committed. On 2026-12-11 you allowed commits and pushes “as and where
  required”; CLAUDE.md now says so. Work is committed and pushed to
  `claude/magical-faraday-im7csx` only. Pull requests, merges and GitHub
  comments still wait for you to ask.

### D30. Validation against published results and other packages, offline — Adopted

- Two textbook models from *Decision Modelling for Health Economic
  Evaluation* (Briggs, Claxton and Sculpher 2006) ship as templates and
  as regression tests: the HIV model (Chancellor et al. 1997; ICER 6,276
  per life year gained) and the total hip replacement model (ICER 2,199
  per QALY). The reference numbers are those reproduced exactly in
  heemod’s `i_reproduction` vignette.
- `tools/pex_crossvalidate.R` (which replaces
  `pex_crossvalidate_heemod.R`) compares PEx Easy with published
  results, WARDEN’s DES engine, heemod, hesim, dampack and BCEA. These
  packages were installed in the development container only, not added
  to DESCRIPTION; the script skips any that is missing and is excluded
  from the package build (`^tools$` in `.Rbuildignore`). It writes
  `vignettes/articles/pexeasy-validation.csv`, which the article *PEx
  Easy: checks against published models and other R packages* shows, and
  stops if any number disagrees. Findings in D45.
- The key reference numbers are also in the tests, so they run without
  the other packages: the Sick-Sicker tutorial and WARDEN’s engine
  (`test-pex_engine_f.R`, WARDEN live), and CEAC and EVPI values that
  dampack and BCEA give for a fixed set of samples
  (`test-pex_analysis_f.R`).

------------------------------------------------------------------------

## H. Decisions made while testing and reviewing

### D31. The Sick-Sicker example follows PEx Easy’s conventions; the tutorial’s own conventions reproduce it exactly — Adopted **\[discuss\]**

- The four-strategy Sick-Sicker example rebuilds the DARTH group’s
  introductory cohort tutorial (Alarid-Escudero et al. 2023). With PEx
  Easy’s defaults (trapezoid correction, each cycle discounted from its
  start) it gives: SoC 154,535 and 21.346 QALYs; A 289,955 and 22.149; B
  263,884 and 22.842; AB 385,651 and 23.812. The frontier is SoC → B
  (ICER 73,132) → AB (ICER 125,534), and A is dominated.
- The tutorial counts the cohort at the 76 cycle boundaries (years 0 to
  75), discounts each at its own time and weights them as its code does:
  1/3 at both ends and alternately 2/3 (odd years) and 4/3 (even years)
  in between. Textbook Simpson’s 1/3 rule puts 4/3 on the odd points and
  needs an even number of cycles; with 75 cycles the tutorial’s weights
  add up to 74.67 years, not 75. Entering exactly that in PEx Easy (76
  cycles counted and discounted at their start, and a calculation `w`
  with the weight of each boundary that multiplies every state value)
  reproduces Tables 4 and 5 to the published digits (costs within 0.49,
  QALYs within 0.0005, ICERs 72,988 and 125,764). The package tests
  check this.
- So the example’s totals are about 2% (costs) and 3% (QALYs) higher
  than the tutorial’s purely because of these conventions, and the
  conclusions are the same. HIV and THR use their book’s conventions
  (end of cycle for HIV, start of cycle for THR).
- **Alternative:** a built-in Simpson option. It would not reproduce
  this tutorial (its weights are not textbook Simpson for an odd number
  of cycles), so the calculation is the exact route. **\[discuss\]**
  Should the example adopt the tutorial’s conventions? Its numbers would
  then match the paper, but the model would carry a weight formula and
  warnings about utilities above 1.
- **Answered (D143):** kept, with the other conventions (not asked on
  its own).

### D32. THR regression coefficients are fixed in the PSA — Superseded by D53

- In the published THR model the Weibull revision regression (constant,
  age, male and log shape) is sampled from a multivariate normal
  distribution with its covariance matrix. PEx Easy cannot sample
  correlated parameters yet, so these four coefficients are fixed at
  their estimates; the log relative risk of NP1 is still sampled
  (normal). The PSA therefore understates uncertainty in revision risk.
  The deterministic result is unaffected (ICER 2,199).
- **Revisit when:** correlated parameters are added (multivariate normal
  via a Cholesky factor). This is the most important PSA extension.
- **Resolved (D53):** the five coefficients (with the log relative risk
  of NP1) are now sampled from their published multivariate normal
  distribution.

### D33. Illustrative uncertainty in the examples — Adopted

- Where the source gives no uncertainty for a value (for example the HIV
  costs), the examples use illustrative standard errors so that PSA can
  be shown. Each example’s description says which values are
  illustrative, and the Sick-Sicker description says that betas replace
  the tutorial’s truncated normals. The examples teach the tool; they
  are not evidence.

### D34. Starter template for “New model” — Adopted **\[discuss\]**

- “New model” opens a small Healthy, Sick, Dead model with a preventive
  treatment. It uses Gompertz background mortality by age, a hazard
  ratio of death when Sick,
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  so it shows the main formula features in a model that can be read at a
  glance. All its values are illustrative.
- **Alternatives:** an empty model (daunting for tier 1, and it opens
  with errors) or a choice of templates by decision problem (screening,
  vaccination, chronic disease). **Revisit when:** building the tier 2
  guided mode.
- **Answered (D143):** kept; templates by decision problem are
  postponed.

### D35. Settings are entered in familiar units, and untouched boxes never change the model — Adopted

- Discount rates are entered in % per year, the time horizon in years,
  and the cycle length in years, months, weeks or days. Messages about
  discount rates also use % per year in R, where rates are given as
  fractions (0.035), so the same message reads correctly in both places.
- Changing the cycle length keeps the time horizon in years (the number
  of cycles is recalculated and rounded); changing the horizon keeps the
  cycle length.
- Boxes show settings rounded to 10 significant digits. A box that still
  shows the model’s value never writes it back, so leaving a box without
  typing cannot change the model by a rounding error, mark it as edited,
  or trigger the “Replace the current model?” question.

### D36. Model files are read safely and numbers survive a round trip — Adopted

- Models are read with
  [`jsonlite::parse_json()`](https://rdrr.io/pkg/jsonlite/man/read_json.html),
  never `fromJSON()`, which treats a string as a file path or URL when
  it looks like one. A model file cannot contain code: formulas are text
  that goes through the sandbox (D21).
- Numbers are written as the shortest text that reads back as exactly
  the same number (15 significant digits when that is exact, otherwise
  17), so saving and opening a model never changes a result. The grid
  uses the same text (D37).

### D37. Number cells show a short value, keep the exact one, and flag non-numbers — Adopted **\[discuss\]**

- Long numbers are shown with 7 significant digits (keeping all digits
  before the decimal point) until the cell is clicked, when the exact
  value appears; hovering shows “Exact value: …”. The exact text is what
  is used and saved.
- Text that is not a number turns the cell red with a hint while typing.
  What happens next depends on whether a blank is allowed in that
  column:
  - Required numbers (Value, Share at start, table keys and values): the
    model stores the text as missing, the cell stays red, and the checks
    report an error, so the model does not run until it is fixed. A
    blank share at start counts as 0.
  - Optional numbers (SE, min, max, DSA low, DSA high): a blank means
    “not given” (for example, not varied in the DSA), so storing the
    text as missing would silently switch the value off. The edit is
    refused with a message that names the cell, and the grid shows the
    model’s value again.
- **Alternatives:** refuse every such edit (one rule for all cells; it
  would change the behavior that the parameter grid tests specify, so it
  needs your go-ahead), or accept decimal commas (ambiguous with
  thousands separators, see D24).
- **Answered (D143):** text that is not a number is refused in every
  number cell, the old value coming back; the grid’s tests that hold the
  old rule may change (later).
- **Built (11.39):** every column of type number refuses such text; a
  blank is still taken (not given, a share of 0, or a missing value that
  the checks report).

### D38. Confirmations, and undo for everything else — Adopted **\[discuss\]**

- The app asks before deleting a state, strategy or cost category (and
  says what else is removed), and before replacing a model that was
  edited since it was opened.
- *Undo* and *Redo* (top right) step through the last 100 versions of
  the model. Every change is one step: a cell edit, a paste, a deleted
  row, a setting. Models are small lists, so the history costs little
  memory. Opening another model or an example starts a new history, and
  the history is lost when the page is reloaded; saving the model (JSON)
  remains the backstop.
- Undo counts as a change: DSA and PSA results are marked out of date
  even when undo returns to the model they were run on, and replacing
  the model still asks first. Simple and on the safe side.
- **\[discuss\]** No keyboard shortcut: Ctrl+Z must keep undoing typing
  inside a cell.
- **Answered (D143):** when no cell is being edited, Ctrl+Z and Ctrl+Y
  undo and redo model changes (later).
- **Built (11.40):** `pex-app.js` presses *Undo* or *Redo* for Ctrl+Z,
  or Ctrl+Y and Ctrl+Shift+Z (Cmd on a Mac), unless the key is pressed
  in an input, a text area, a select or an open dialog; the buttons’
  titles name the keys.

### D39. Plots have fixed heights; pages do not stretch to the window — Adopted

- bslib’s default “fillable” layout let plots shrink to zero height in
  narrow cards, which made base graphics fail (“figure margins too
  large”). The app uses `page_navbar(fillable = FALSE)` and fixed-height
  plots (`plotOutput(fill = FALSE)`). Result tables sit in full-width
  cards and scroll sideways if needed. Plot legends wrap into as many
  columns as fit.

### D40. roxygen2 7.3.2 for documentation — Adopted

- `DESCRIPTION` has `RoxygenNote: 7.3.2`. A newer roxygen2 rewrites
  every existing Rd file, so roxygen2 7.3.2 was installed to keep the
  diff to the new topics only.

### D41. Strict strategy names in the analysis functions — Adopted

- [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  and [`summary()`](https://rdrr.io/r/base/summary.html) of a PSA stop
  with a plain message when the intervention or comparator is not one of
  the strategies. The internal default comparator (the first strategy
  when none is set) never stops, so the app keeps working while a model
  is half edited, for example after every strategy was deleted.

### D42. Reserved cost category names are refused in the grid — Adopted

- Cost categories share a column with `utility` in the value tables. The
  checks already reported a category called `utility` or `qaly` as an
  error, but in the grid such a rename would have merged that category’s
  costs with the utilities, and renaming it back would then have turned
  the utilities into costs. The grid now refuses these names and keeps
  the model unchanged.

------------------------------------------------------------------------

## I. PEx Easy on the website

### D43. The website runs PEx Easy in the visitor’s browser (Shinylive) — Adopted **\[discuss\]**

- **Choice.** A static build of the app (Shinylive with webR, R compiled
  to WebAssembly) is published with the pkgdown site at `<site>/app/`,
  linked as *Open PEx Easy* in the menu and from the article. R, the app
  and its packages run inside the web page: no server, nothing to
  install, free hosting on GitHub Pages, any number of visitors, and
  models never leave the visitor’s computer.
- **Costs.** The first visit downloads about 65 MB and the app starts
  after about 20 seconds on a fast connection (up to a minute or more on
  a slow one). R runs more slowly in the browser, but it stays
  interactive: for the HIV example the DSA took 1.8 s and a 1,000-sample
  PSA 2.3 s, plots included. Nothing is kept when the page closes, so
  users save model files. A recent browser is needed.
- **Alternatives.** (1) A hosted R server (shinyapps.io, Posit Connect
  Cloud, or Docker with ShinyProxy or Hugging Face Spaces): starts in
  seconds, but costs money or has usage limits, needs maintenance, and
  every model is sent to the server, which matters for confidential
  inputs.
  2.  Rewriting the engine in JavaScript: duplicates the validated R
      engine and risks the two drifting apart.
- **Publishing.** `.github/workflows/pkgdown.yaml` builds the app after
  the site (the site build empties `docs/`) and no longer deploys from
  pull requests. To go live: merge into `main` (or run the workflow by
  hand) and turn on GitHub Pages for the `gh-pages` branch in the
  repository settings. The app is then at
  `https://aaqibsh.github.io/PExEasy/app/`.
- **\[discuss\]** `url` in `_pkgdown.yml` and `URL` in DESCRIPTION point
  to the upstream site (`jsanchezalv.github.io/WARDEN`). Links within
  the site are relative and work from this fork, but canonical links and
  the sitemap point upstream. The upstream Google Analytics tag in
  `_pkgdown.yml` would also report this site’s visitors to the upstream
  author’s account (the app itself sends nothing). pkgdown also
  publishes `DECISIONS.md` and `progress.md` as pages that nothing links
  to. Settled by D81: the site lives at
  `https://aaqibsh.github.io/PExEasy/` and the tag is removed.
- **Revisit when:** start-up time matters more than privacy and cost
  (then a hosted server), or webR becomes smaller and faster.

### D44. How the web build works — Adopted

- `tools/build_pexeasy_web.R` builds the app from the package sources:
  `R/pex_*.R`, plus
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
  copied from `R/calculator_f.R`, which are the only WARDEN functions
  PEx Easy uses. The package itself (WARDEN then, PExEasy since D81) is
  not installed in the browser: it has compiled C++ code and many
  dependencies the app does not need. A test sources the files into an
  environment without the package and checks that the base case and PSA
  match the package (`test-pex_app_f.R`). The script also stops if the
  sources ever name the package (PExEasy or WARDEN).
- The webR builds of shiny, bslib, jsonlite and all their dependencies
  are bundled with the site, so it does not depend on the webR package
  repository at run time and always runs the versions it was built with
  (the latest webR builds when the site is built: shiny 1.13 at the time
  of writing, which has the 1.11 features the app needs).
- The app reads two options that only the web build sets:
  `pexeasy.version` (`pexeasy.warden_version` before D81; for the header
  of exported R scripts and the report) and `pexeasy.web`, which loads
  `pex-web.js`.
- **Downloads.** Chromium sends the request of a link with a `download`
  attribute, which Shiny’s download buttons have, straight to the web
  host instead of to Shinylive’s service worker, so every download
  failed. `pex-web.js` fetches the file through the service worker and
  saves it from memory instead; if R cannot create the file it shows an
  error and the app stays open. A plain link would also work, but a
  failed download would then replace the app with an error page and lose
  unsaved work. Opening saved models (uploads) works unchanged.
- **Same results.** Checked in Chromium: the three examples give the
  same results as in R, a PSA with the same seed gives the same means
  and intervals, and files saved in the browser reopen in the browser
  and in R. The only difference seen is in the last binary digit of a
  few derived values (one default DSA bound of the HIV example differs
  by 4e-15), because WebAssembly uses a different maths library.

------------------------------------------------------------------------

## J. Validation showcase

### D45. What the cross-validation found — Adopted **\[discuss\]**

- **Result.** 249 numbers compared, all within the stated agreement:
  published results to their last digit; WARDEN’s cohort, heemod, hesim,
  dampack’s incremental analysis and BCEA to floating-point precision
  (relative differences of 1e-11 or less); WARDEN’s microsimulation of
  20,000 people within 1.96 standard errors; dampack’s CEAC and EVPI
  exactly, except in near-tied samples (below).
- **WARDEN.** The model of WARDEN’s article *Example for a Markov
  Model*, run as a cohort through
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) (one
  patient carries the trace, one event per cycle), gives PEx Easy’s
  undiscounted results exactly, and its discounted results equal PEx
  Easy’s times (1 - 1/1.03) / log(1.03), because WARDEN discounts
  continuously within each cycle. This needs `accum_backwards = TRUE`:
  the article’s reactions set each cycle’s rewards at the event that
  ends it, before moving the trace on.
- **\[discuss\] WARDEN’s article.** The article runs with the default
  forward accumulation, so its totals count the starting cohort twice
  and leave out cycle 30 (without the intervention: 4.90 instead of 4.00
  undiscounted QALYs). Either `accum_backwards = TRUE` or moving the
  trace on before setting the rewards fixes it. Not changed here,
  because the article belongs to WARDEN rather than PEx Easy; the
  validation article mentions it.
- **hesim** discounts continuously: an annual rate of 6% is
  `dr = log(1.06)`. `dr = 0.06` gives costs about 1% lower.
- **heemod** gives every cycle of a discount period the same factor
  unless `discount(..., linear = TRUE)`; PEx Easy discounts by exact
  time, which only differs for cycles shorter than a year.
- **dampack** picks each sample’s best strategy with
  [`max.col()`](https://rdrr.io/r/base/maxCol.html), which treats net
  benefits within 1e-5 of the largest absolute value as tied and breaks
  such ties at random. In its 10,000-sample example this moves a few
  CEAC probabilities by 1e-4 or 2e-4 and the EVPI by up to 0.0015 (6e-8
  relative). PEx Easy and BCEA take the exact maximum. The script allows
  for exactly those near-tied samples.
- **Revisit when:** a compared package changes its conventions (rerun
  the script after updating packages).
- **Answered (D143):** the report to WARDEN’s author is drafted for the
  user to send (A3).
- **Update (22 December 2026, 11.13).** At the user’s request (“If easy
  we will correct it pre my view too”), PEx Easy’s copy of the article
  runs with `accum_backwards = TRUE`, with a dated note at its top and a
  sentence where the argument is set; its totals equal the cohort’s sums
  (4.00 and 6.03 undiscounted QALYs). The example `warden_markov` still
  reproduces WARDEN’s own article. Its description named a wrong cause,
  two schedulings of the first cycle
  ([`new_event()`](https://pexeasy.ipen.page/reference/new_event.md)
  replaces a pending event of the same name, so there is one), and now
  names the forward counting and how to count backward. **\[discuss\]**
  Correcting the example too changes the reference of an existing test
  (`pex_markov_vignette()`) and its rows in the cross-check. A3 stands:
  WARDEN’s own article is unchanged.
- **Update (22 December 2026, 11.15).** The user’s answer to G2 (PLAN.md
  7.7), “All Q as recommended”: the example `warden_markov` counts
  backward too (`accumulate = "backward"`), so the app and the article
  agree. The test reference `pex_markov_vignette()` and the
  cross-check’s `markov_vignette()` run the corrected article, and the
  example’s rows of the validation file were made again with the
  cross-check’s own code: its base case and its running totals by year.
  The guided view’s Status panel names the setting when the example is
  open, as for any model that uses an option it hides.

------------------------------------------------------------------------

## K. Improvements after the first release

### D46. The web version links to the guide — Adopted

- The web version has a *Guide* link in the menu that opens the PEx Easy
  article in a new tab. The desktop app has none: the article lives on
  the website, and the Help tab covers the same ground offline.
- The website has the app page at `app/`, next to `articles/`, but
  Shinylive runs the app in a frame at `app/app_<id>/`. `pex-web.js`
  resolves the link (`data-pex-site`) against the page that holds the
  frame, so it does not depend on Shinylive’s folder layout; if the
  browser hides that page’s address, the link falls back to a path
  relative to the frame.

### D47. Scenario analysis: named sets of changes, each run as its own model — Adopted **\[discuss\]**

- **What a scenario changes:** parameter values, calculation formulas,
  and five settings: `discount_costs`, `discount_effects`,
  `time_horizon`, `correction` and `discount_timing`. Structural
  assumptions (treatment waning, another life table) go through
  calculations: put the formula in a calculation and change it in the
  scenario. Not changeable: transitions and state values directly, the
  cycle length (every probability would need rescaling), the willingness
  to pay (a decision rule, given to the comparison instead), the
  comparator and the starting shares.
- **Stored in the model** as a long table (`scenario`, `input`,
  `value`), like lookup tables, so one grid edits it and JSON keeps it.
  Values are text, because a value can be a number, a formula or a
  choice; numbers given in R are stored as exact text.
- **Problems in scenario rows are warnings** in
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md):
  they do not affect the base case, so they do not stop it.
  [`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  refuse to run a scenario with problems.
- **Each scenario runs as a separate model** with every check (20 to 40
  ms per scenario for the examples), rather than batched like the DSA.
  Its results are exactly those of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) on the
  changed model, and every scenario gets its own warnings (parameter
  warnings, which concern the PSA and DSA, are left out).
- **Settings names are not reserved:** a parameter may be called
  `correction`, but a scenario row that changes `correction` is then
  reported as ambiguous.
- **Discount rates in scenarios are annual fractions** (0.015), as in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md),
  while the Settings step shows percentages. Typing 1.5 for 1.5% is
  refused (rates must be below 1), and rates above 15% are flagged.
  **\[discuss\]** Accept “1.5%” as text?
- **The time horizon is in years**, rounded to whole cycles as the
  Settings step does; a rounding is reported with the results.
- **Results** compare each strategy with the comparator, as
  [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
  does, with the change in net monetary benefit from the base case. The
  plot draws net monetary benefit from zero, so a scenario that changes
  the decision stands out. In the ICER view, a scenario without an ICER
  names its quadrant instead of a bar (dominant, dominated, same
  effect), and the ICER of a strategy that is less costly and less
  effective is marked as a saving per QALY lost, so it is not read as a
  cost per QALY gained.
- **\[discuss\] Next:** probabilistic scenarios in the app (in R:
  `pex_run_psa(pex_apply_scenario(model, "name"))`); a button that adds
  the usual reference-case scenarios (1.5% and 0% discounting).
- **Answered (D143):** the button for the reference-case scenarios is
  postponed.

### D48. A model report as one self-contained HTML file — Adopted **\[discuss\]**

- **HTML, not Word or PDF:** a Word or PDF report needs rmarkdown,
  pandoc or a LaTeX installation, which the web version cannot have and
  many users do not. One HTML file opens in any browser, works offline,
  can be emailed, and prints to PDF from the browser (the page has print
  styles).
- **No new package:** tables are written as HTML, plots are PNG images
  embedded as base64 with
  [`jsonlite::base64_enc()`](https://rdrr.io/pkg/jsonlite/man/base64.html)
  (`jsonlite` is already needed to save models) and state diagrams are
  the SVG of
  [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md).
- **Results must belong to the model:**
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  refuses a DSA, threshold analysis, scenario analysis or PSA that was
  run on another version of the model, so a report cannot show results
  the model did not produce. The app adds only the analyses that are up
  to date. Several threshold analyses can be given as a list (a price
  and an effect threshold are often wanted together).
- **Safe to open:** every text from the model is escaped and the report
  has no scripts, so a report made from a model file received from
  someone else cannot run code in the reader’s browser.
- **Contents:** the model in full (settings, states, strategies, inputs
  and every formula) and its results, so a reviewer can check the model
  without PEx Easy. **\[discuss\]** A shorter summary report (results
  only) for decision makers; a Word version through the R script for
  those who have
  18. 
- **Answered (D143):** a short summary report (results only) is added
  (later); a Word version is postponed.
- **Built (11.46):** `pex_report(short = TRUE)`: the methods’ key
  points, the summary of the base case (tables, frontier), the number of
  warnings and the analyses given, as in the full report; no model
  description, checks, checklist or detailed results (by state, trace,
  survival, budget impact). Same page rules (no scripts, CSP); title “…
  \| PExEasy summary”.

### D49. Threshold analysis on the net monetary benefit — Adopted **\[discuss\]**

- **Where the decision changes:**
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  finds the values of one parameter at which a strategy’s incremental
  net monetary benefit against the comparator is 0, with every other
  input at its base-case value. The INMB is defined in every quadrant;
  at a value where the strategy gains QALYs, INMB = 0 is where the ICER
  equals the threshold.
- **Grid, then root finding:** the model runs at 50 values in one engine
  call (a few milliseconds), every change of sign is refined with
  [`uniroot()`](https://rdrr.io/r/stats/uniroot.html) to 1e-14 of the
  range (Brent’s method adds a tolerance relative to the threshold
  itself, so a threshold far smaller than the range is still precise),
  and more than one threshold is found when the INMB is not monotonic. A
  threshold between two grid values where the INMB touches 0 without
  changing sign can be missed; the plot shows the curve, so such a case
  is visible. Strategies that do not differ (INMB 0 throughout) have no
  threshold and are described as such; a net benefit that overflows (an
  absurd range) stops with a message.
- **The range defaults to the DSA low and high values**, which the user
  has already chosen as plausible; any other range can be given (in the
  app, a blank lowest or highest value takes the DSA value). Values
  outside a parameter’s valid range (a probability above 1) stop with
  the run that failed rather than being skipped.
- **The answer is a sentence** (“Combination is cost-effective compared
  with Monotherapy (at GBP 20,000 per QALY) when c_lami is below
  9,236.99”), printed on one line so it can be copied, and shown in the
  app above the plot of the net benefit against the parameter.
- **\[discuss\]** Two-way threshold analysis (two parameters, a map of
  the cost-effective region) and the threshold of the willingness to pay
  (the ICER) are not included.
- **Answered (D143):** postponed.

### D50. EVPPI by regression on the PSA, with base R only — Adopted **\[discuss\]**

- **Method:** the nonparametric regression method of Strong, Oakley and
  Brennan (Med Decis Making 2014;34:311-26,
  <https://doi.org/10.1177/0272989X13505910>): each strategy’s
  incremental net benefit against the comparator is regressed on the
  parameter, using the PSA that was already run (no inner loop, no extra
  model runs).
- **Smoother without a new package:** voi, BCEA and dampack use mgcv’s
  GAM. PEx Easy builds the same penalized cubic regression spline in
  base R: the “cr” basis of mgcv (Wood 2017, section 5.3.1) with 10
  knots at evenly spaced distinct values of the parameter, its penalty
  chosen per strategy by generalized cross-validation (GCV) with a
  factor of 1.4 on the degrees of freedom so the fit does not follow
  noise (a plain-GCV spline did). The straight line is also fitted
  directly and used when its GCV score is lower, so a parameter that
  enters the model linearly (its expected net benefit is a straight
  line) gets the exact fit. The basis and penalty equal mgcv’s to 2e-15,
  and the fits equal
  `gam(y ~ s(x, bs = "cr"), method = "GCV.Cp", gamma = 1.4)` with the
  same knots to 4e-5 standard deviations (the penalty is searched on a
  grid of 0.001 decades; the GCV score is mgcv’s).
- **Speed and robustness:** one basis serves all strategies, so
  Sick-Sicker (15 parameters, 3 comparisons) takes 0.2 s at 20,000
  samples. A first version used
  [`stats::smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html):
  it gave the same EVPPI on the three examples to sampling noise, but
  took 3 s there and stopped when more than half the samples of a
  parameter were equal. When the knots are more than a million times
  closer together in one place than in another (a parameter spread over
  many orders of magnitude, in tests a gamma distribution with a shape
  below about 0.2), the arithmetic loses its accuracy, so the spline is
  built on the parameter’s ranks; the straight line stays on its values.
- **Differences from voi:** voi’s default GAM gives the same values for
  most parameters, but lower ones for some whose expected net benefit is
  a straight line (u_S1 in Sick-Sicker at 5,000 samples, seed 1: 11.73
  against 34.72 for the line). Their EVPPI comes from the few samples in
  the tail of the parameter’s distribution, where the GAM bends.
- **Checked against mgcv:** `tools/pex_crossvalidate.R` fits the same
  regression with mgcv (the same knots, `method = "GCV.Cp"`,
  `gamma = 1.4`, the line when its GCV score is lower) for every
  uncertain parameter of 5,000-sample PSAs of the three examples (seed
  12345; THR at a threshold of 2,200, near its ICER, because at 20,000
  only one parameter has an EVPPI above 0). All 36 agree within 1% of
  the EVPPI, 34 of them within 1e-5. The largest gap, 0.5% for c_med_A
  in HIV, is on mgcv’s side: its GCV score is flat near the line and its
  penalty, through rounding, penalizes the line slightly, so its search
  stops at a fit with a higher score; that EVPPI comes from 4 of the
  5,000 samples. With voi’s defaults (five knots, GCV without the
  factor, no line) the EVPPIs that come from many samples agree within
  1% and those that come from a few differ by up to 50%. The validation
  article shows the table.
- **One parameter at a time:** the EVPPI of a group of parameters needs
  a multivariate smoother (mgcv or a Gaussian process). **\[discuss\]**
  Group EVPPI, standard errors of the estimates (or a flag for an EVPPI
  that comes from a few samples), EVPPI over a range of thresholds and
  the expected value of sample information are not included.
- **Precision:** EVPPI estimates vary with the PSA sample (in the
  examples by 20% or more between seeds at 5,000 samples), so the app
  and the report say they are estimates and suggest more samples for
  decisions.

### D51. A plot of the efficiency frontier — Adopted

- **What it shows:** each strategy’s discounted QALYs (x) and costs (y),
  the efficiency frontier as a line through the strategies on it (from
  [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)),
  filled markers on the frontier and open markers off it, named next to
  the points. ICERs stay in the table next to it, so the plot carries no
  numbers that could collide with the names.
- **Colors:** strategies keep their colors from the other plots (model
  order); status is shown by the marker (filled or open), not by color.
  With more than 8 strategies the palette would repeat, so all points
  are drawn in the primary ink and only the strategies on the frontier
  are named; the table lists the rest.
- **Where:**
  [`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  the app’s *Incremental analysis* card and the report’s summary.

### D52. Two-way sensitivity analysis: a map of the optimal strategy — Adopted **\[discuss\]**

- **What it answers:** which strategy has the highest net monetary
  benefit when two parameters move together, the others at their base
  values (D49 left this for discussion). With two strategies the map is
  the region where the intervention is cost-effective, and its edge is
  the two-way threshold.
- **A grid, not root finding:**
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  runs the model at n x n combinations (31 x 31 by default, at most 101
  x 101) in one vectorized engine call, in chunks of 5,000 runs like the
  PSA (961 runs of Sick-Sicker take 0.08 s). The optimal strategy is
  reported at the grid points; ties go to the strategy listed first, as
  in the PSA. The ranges default to the DSA low and high values, as in
  the threshold analysis.
- **Drawing:** regions in the strategies’ colors with white lines where
  the optimal strategy changes. Between grid points each strategy’s net
  benefit is interpolated bilinearly for the drawing only, so the lines
  are smooth rather than stair steps; the numbers returned are the
  model’s own at the grid points. Names go inside their regions where
  they fit; a legend lists every strategy that is optimal somewhere.
- **The summary is a share of the grid** (“B is optimal at 37% of the
  combinations”), which is a share of the area searched, not a
  probability.
- **\[discuss\]** A two-way analysis of the PSA (probability
  cost-effective over the grid), maps of the INMB itself and three-way
  analyses are not included.
- **Answered (D143):** postponed.

### D53. Correlated parameters: pairs of parameters and a Gaussian copula — Adopted **\[discuss\]**

- **What:** a `correlations` table with one row per pair of parameters
  (`parameter_1`, `parameter_2`, `correlation`); parameters in no pair
  are independent, as before. Both parameters need a PSA distribution, a
  correlation is strictly between -1 and 1, a pair appears once, and the
  correlations of each group of linked parameters must be consistent
  (positive definite); otherwise the model has an error naming the
  group.
- **Method:** the Gaussian copula of heemod’s `define_correlation()`
  (heemod 1.1.1 draws multivariate normal scores with the correlation
  matrix, maps them to uniforms with
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) and applies each
  parameter’s quantile function). PEx Easy turns the seeded uniforms of
  the correlated parameters into normal scores, multiplies them by the
  Cholesky factor of their correlation matrix and maps them back before
  the quantile functions, so each parameter keeps its distribution.
  Normal parameters are then exactly multivariate normal (with their
  SEs, the covariance matrix of a regression); lognormal parameters have
  the correlations between their logarithms (log hazard ratios from one
  model); beta, gamma, uniform and triangular parameters have them
  between their normal scores, whose rank correlation is (6/pi)
  asin(rho/2), within 0.02 of rho.
- **Reproducibility:** the uniforms are drawn as before, so a model
  without correlations gives the same samples for the same seed, and the
  uncorrelated parameters of a model with correlations keep theirs.
- **Pairs rather than a matrix:** most parameters are independent; pairs
  paste from a spreadsheet, are checked one by one, follow renames, and
  are heemod’s form too. A covariance matrix is entered as the SEs of
  the parameters and the correlations
  [`cov2cor()`](https://rdrr.io/r/stats/cor.html) gives; the app says
  how.
- **The hip replacement example (resolves D32):** the five revision
  coefficients are normal with the published SEs and the ten
  correlations of the covariance matrix of Briggs et al. (2006), as
  given in hesim’s vignette “Time inhomogeneous Markov cohort models”.
  All its PSA distributions are now those of hesim’s version, which
  samples the same coefficients with `multi_normal_rng()`. The
  validation article checks the base case (exact) and the PSA (seven
  summaries, each within three standard errors of the difference)
  against hesim. Drawing the coefficients independently would raise the
  standard deviation of the incremental cost from 35 to 52.
- **Not included:** correlations in one-way analyses (each parameter
  moves alone; for strongly correlated parameters such as regression
  coefficients the one-way ranges overstate their separate effects,
  which the PSA shows jointly), a built-in Dirichlet type (D17: gamma
  counts are exact), correlations between strategies’ parameters
  (parameters are shared, D13).
- **\[discuss\]** Pasting a covariance matrix as a block and converting
  it; an EVPPI for a group of correlated parameters (D50); rank
  correlations as an alternative input for non-normal parameters.
- **Answered (D143):** postponed.

### D54. Time spent in a state: tunnel states built by the engine — Adopted **\[discuss\]**

- **What:** formulas can use `cycle_in_state` (1 in the first cycle
  spent in the current state) and `time_in_state` (years in it at the
  start of the cycle). A state whose transitions or values use them
  tracks the time in it: the engine splits it into one tunnel state per
  cycle spent there. The user never sees the tunnel states; results are
  reported for their states.
- **Why automatic:** a tunnel built by hand needs one state per cycle
  and copies of every formula, the main reason tunnels are error-prone
  in spreadsheets. heemod also expands the states that use `state_time`.
- **Counting:** arrivals start at 1 in the next cycle, the starting
  cohort is in its first cycle, staying moves on by one cycle, leaving
  and coming back starts again, and the k-th cycle’s transitions and
  values use k under every half-cycle correction. This is heemod’s
  `state_time` (equal costs on a test model with each of its counting
  methods) and the tunnel of the DARTH time-dependent tutorial.
- **Names:** `cycle_in_state` and `time_in_state` mirror `cycle` and
  `time`. heemod’s name `state_time` is avoided: it counts cycles, while
  PEx Easy’s `time` variables are in years.
- **Length:** the number of cycles, or fewer with the states column
  `max_cycle_in_state`; from that cycle on the count stays at the limit
  (the last tunnel state keeps those who stay). A limit on a state that
  does not track time is a warning.
- **Entry values** cannot use the time in a state: they are counted on
  arrival, before any time in the state has passed.
- **Engine:** the trace stays one column per state. A tracked state also
  keeps its cohort by cycle in the state, a runs x L block beside the
  trace whose rows add up to the state’s column. Its transition rows are
  evaluated for all its cycles at once, as extra rows beside the runs,
  so complements, checks and error messages work unchanged. A column
  that does not change with the time in the state is applied to the
  state’s total, so only the columns that change (and the complement)
  are summed over the tunnel, by a matrix product with a vector of ones
  (four times faster than
  [`rowSums()`](https://rdrr.io/r/base/colSums.html)). Models without
  tracked states keep their arithmetic: identical results, same speed.
  Runs are processed in chunks of at most about 4 million cells per
  tunnel matrix. Measured: a PSA of the example (tunnel of 75 cycles)
  takes about 0.7 s for 1,000 samples and 3 s for 5,000; with
  `max_cycle_in_state = 10`, 0.75 s for 5,000.
- **Example:** Sick-Sicker with the Weibull progression and transition
  rewards of the DARTH time-dependent tutorial, but the constant
  mortality of the first tutorial: the tutorial’s US life table is only
  in its repository and supplement, and its published results are for
  the model without tunnels. The validation uses heemod (exact), a
  WARDEN microsimulation that tracks each person’s time in the state,
  and a test that rebuilds the tutorial’s expanded matrices.
- **Microsimulation limit:** the 20 averages of the WARDEN
  microsimulation (cost, QALYs and life years per strategy) may each
  differ from PEx Easy’s by three standard errors rather than the 1.96
  of the other microsimulation: judged together, 1.96 would fail a
  correct engine up to 64% of the time, three at most about 5%. The
  limit was set before the final run; every average came within 1.5
  standard errors.
- **\[discuss\]** Helpers for parametric survival curves (Weibull,
  Gompertz, log-logistic) in formulas; a time limit per strategy (heemod
  allows it); tracking time in a state only in the strategies that use
  it.
- **Answered (D143):** postponed.

### D55. Transition probabilities from parametric survival curves — Adopted **\[discuss\]**

- **What:**
  [`tp_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the probability of the event in a cycle that starts at `time`,
  among those at risk: 1 - S(time + cycle_length) / S(time). They work
  in formulas and in R.
- **Names:** `tp` is Briggs et al.’s tp(t); the distribution is spelled
  out for readers without R. Arguments are `time` and `cycle_length`
  first, then the parameters, with flexsurv’s names and parametrizations
  (including weibullPH’s `scale`, the multiplier of the cumulative
  hazard), so numbers from a flexsurv fit can be typed as they are.
- **Accuracy:** computed from the difference of the log survival at both
  ends, so tails do not give 0 / 0; Gompertz shape 0 and generalized
  gamma Q = 0 are handled as their limits (exponential, lognormal).
- **Not included:** survival functions S(t) themselves (needed for a
  future partitioned survival front end), spline (Royston-Parmar) and
  mixture cure models, and acceleration factors as an argument (dividing
  the scale does it).
- **\[discuss\]** Royston-Parmar splines and mixture cure models (TSD
  21), and whether the app should offer a form that writes the formula
  for the user (choose a distribution, enter its parameters). Splines
  and cure models came with D110 to D112, the form with D121.

### D56. Population value of information — Adopted **\[discuss\]**

- **What:** `pex_population(per_year, years, discount)` gives the number
  of people a decision affects, sum over k = 1..years of per_year_k /
  (1 + discount)^(k - 1);
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  take `population` (default 1, per person) and multiply the values, as
  dampack’s `calc_evpi(pop = )` does. The results carry the population
  as an attribute so the plots say “per person” or “population”.
- **Formula:** the ISPOR value of information task force (Rothery et al.
  2020, equation 15) sums I_t / (1 + d)^t from t = 0, so the first year
  is not discounted, as in a model that discounts from the start of each
  cycle (the default); PEx Easy sums exactly `years` years (t = 0 to
  years - 1). voi’s `pop_voi()` discounts continuously, pop (1 - exp(-d
  T)) / d, and with d = 0 returns VOI x pop without the years, so its
  `pop` is people per year for d \> 0 but everyone for d = 0; PEx Easy’s
  `per_year` keeps one meaning.
- **App:** the value of information card asks for the people treated a
  year (blank: per person), the years (10) and the discount rate (blank:
  the model’s rate for costs) and shows the population and the EVPI at
  the model’s threshold per person and for the population. The
  per-person EVPPI is kept and scaled, so changing the population does
  not repeat the regressions.
- **Not included:** the uptake of the strategy over time (a growing
  `per_year` vector does it in R; the app takes one number), the
  prevalent cohort, research costs and the expected net benefit of
  sampling.
- **\[discuss\]** Should the population be saved with the model (JSON, R
  script), like the threshold, rather than being an input of the
  analysis like the number of PSA samples? Should the app take a yearly
  uptake?
- **Answered (D143):** the population is saved with the model (later).
- **Built (8.2, D83):** the population (people a year, years, discount
  rate) is an analysis setting, saved in files and links, listed by
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  and written by the R script.

### D57. Convergence of the PSA: the running mean INMB — Adopted

- **What:**
  [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
  gives, for each strategy other than the comparator, the mean
  incremental net monetary benefit (INMB) of the first 1, …, n samples
  with its 95% Monte Carlo interval (mean -/+ qnorm(0.975) x sd /
  sqrt(n));
  [`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws it; the app (a card on the PSA page with the final mean and
  interval) and the report (plot and table with the Monte Carlo standard
  error) show it.
- **Why the INMB:** it decides the choice of strategy and is an average,
  so its Monte Carlo error is sd / sqrt(n); the ICER is a ratio that
  jumps when the mean incremental QALYs come near 0, and the probability
  of being cost-effective is a step function of the samples.
- **Accuracy:** running sums of the INMB minus its overall mean, so the
  sum of squares keeps its digits when the mean is large compared with
  the spread (a test adds 1e9 to the costs).
- **Display:** the vertical axis covers the last 95% of the samples and
  the bands are clipped, so the wide start does not flatten the rest;
  one row per sample (60,000 rows for 20,000 samples and four
  strategies) keeps the result simple to check.
- **Not included:** a rule that says when to stop (a target relative
  error), quasi-random sampling to converge faster, and convergence of
  the CEAC or EVPI.

### D58. Results by time horizon from one run — Adopted

- **What:**
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  gives the discounted costs, QALYs and life years of every strategy for
  every time horizon from one cycle to the model’s, with the incremental
  results against the comparator and the strategy with the highest net
  monetary benefit;
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the INMB (or the incremental costs or QALYs) against the
  horizon; a sentence lists the horizons over which each strategy has
  the highest net monetary benefit. The app (a card on the Results page)
  and the report (Results section) show them.
- **Why one run is exact:** nothing that happens in a cycle depends on
  the cycles after it. Formulas can use the cycle and the time in a
  state but not the horizon, and a tunnel capped at a shorter horizon
  holds the same people in its first cycles. The results with a horizon
  of k cycles are therefore the totals of the first k cycles, with the
  same half-cycle correction and discounting. Tests compare horizons 1,
  2, 7 and the last but one with
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for all
  four examples, including entry values and tunnels (to 1e-10; the
  differences are about 1e-15).
- **The sentence** speaks of whole cycles (“up to 3 years”, “from 4
  years”) and does not interpolate between them; years have three
  significant digits, so monthly cycles read “from 0.333 years”.
- **Not included:** results by horizon for the PSA (the probability of
  being cost-effective by horizon), undiscounted totals by horizon (the
  per-cycle table has them), and a horizon chosen for the report (a
  scenario can change the time horizon).

### D59. Results by health state — Adopted **\[discuss\]**

- **What:**
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) results
  gain `by_state`, the discounted and undiscounted life years, QALYs and
  costs of each strategy in each state;
  [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  tabulates one outcome by state with the increments against the
  comparator and a total row; the app (Results page, under “Results by
  health state”) and the report (three tables) show them. NICE asks for
  these disaggregated results in the appendix “Clinical outcomes and
  disaggregated results from the model” of its company evidence
  submission template.
- **How:** the engine already computes each state’s share of the cohort
  times its value in every cycle, plus the arrivals times the values on
  entry, before adding them up. In the single run of the base case
  (`keep_cycles`) it now also keeps them by state, so the PSA and the
  DSA are not slowed and the totals are computed exactly as before. The
  cycles in a tunnel count for their state; values on entry count for
  the state entered, so a cost of dying appears in the death state;
  death states have no life years.
- **Checks:** for each strategy the states add up to the totals of the
  four examples (to 1e-10); the three-state model by hand; a tunnel with
  entry values by hand; hesim’s costs and life years by state (HIV) and
  costs and QALYs by state (hip replacement), exact.
- **Not included:** costs by state and category together (a long table;
  the costs by category are given), and results by state for the PSA.
- **\[discuss\]** HTA submissions often add each state’s share of the
  absolute increments (“% absolute increment”). Should the table have
  it? Should the report give the undiscounted life years by state as
  clinical outcomes, for comparison with trials?
- **Answered (D143):** postponed.

### D60. Standard errors from confidence intervals — Adopted **\[discuss\]**

- **What:** `pex_se_from_ci(lower, upper, dist, level = 0.95)` converts
  a published confidence interval into the standard error that a
  parameter’s distribution takes. On the app’s Parameters page,
  “Standard error from a confidence interval” sets the standard error of
  the chosen parameter, and its DSA range if wanted, after showing the
  interval its distribution then has. Entering the standard error of a
  hazard ratio where that of its logarithm is needed, or the width of
  the interval as the standard error, are common errors in probabilistic
  analyses.
- **How:** for a lognormal, (log(upper) − log(lower)) / (2z), because
  the interval of a ratio is symmetric on the log scale; for the normal,
  beta and gamma distributions, (upper − lower) / (2z), the normal
  approximation, with z = qnorm((1 + level) / 2). `dist` has no default,
  so that the log scale is never chosen, or missed, silently. The
  interval shown in the app comes from `.pex_quantile()`, the function
  the PSA samples with, so it is the interval of the distribution the
  PSA will use. A parameter value outside the interval gets a warning:
  the two are probably for different quantities (a log hazard ratio and
  a hazard ratio, say).
- **Checks:** the HIV example’s relative risk of 0.509 (95% CI 0.365 to
  0.710) gives the example’s standard error, 0.1697, and the lognormal
  with it has the published interval back; a beta utility of 0.85 (0.79
  to 0.91) has an interval of 0.785 to 0.905, and a gamma cost of 2,756
  (1,500 to 4,500) one of 1,470 to 4,450.
- **Not included:** uniform and triangular parameters (they take a
  minimum and maximum), observed counts such as those of the HIV example
  (D17: their standard error is the square root of the count), and a
  normal parameter with an asymmetric interval (the standard error then
  uses its width only).
- **\[discuss\]** For a skewed interval, the beta or gamma distribution
  with the normal-approximation standard error matches the published
  limits less well (the app shows by how much). Should the calculator
  instead fit the distribution to both limits? Should it also write the
  interval into the parameter’s description, for traceability?
- **Answered (D143):** the calculator also fits the distribution to both
  limits, and writes the interval into the parameter’s description
  (later).
- **Built (11.41):** `pex_se_from_ci(value = )` fits the standard error
  of a beta or gamma distribution to both limits: the one whose
  distribution with that mean has the interval closest to them, by least
  squares of the two limits (a grid on the log scale, then
  [`optimize()`](https://rdrr.io/r/stats/optimize.html)). The normal’s
  formula is already that fit, and the lognormal’s is the fit on the log
  scale, so they do not change. The calculator offers *Fitted to both
  limits* (the default) or *From the interval’s width alone*, shows the
  other’s standard error and interval too, and adds “95% CI lower to
  upper” with the way chosen to the parameter’s description, once.
  **\[discuss\]:** the fit weighs the two limits on their own scale, as
  the normal’s formula does, so the upper limit of a skewed interval
  counts for more; SHELF fits elicited quantiles on the probability
  scale instead.

### D61. Copying a strategy in the app — Adopted

- **What:** “Add a copy” on the Strategies page adds a strategy with the
  description and every formula (transitions, state values, values on
  entry) of the strategy chosen, under a new name; a blank name gives “
  (copy)”, then “(copy 2)” and so on. A name already used, or longer
  than 60 characters, is refused with a message. One undo step.
- **Why:** a new row in the Strategies table copies the first strategy,
  usually the comparator; a second new treatment that resembles the
  first one then had to be rebuilt cell by cell.
- **How:** models keep one row per strategy and cell, so copying the
  rows of the chosen strategy copies its formulas exactly; the copy has
  the same results as the original until it is changed (tested).
- **Not included:** an R function (in R a strategy is copied by binding
  rows) and a warning that two strategies are identical (a copy is meant
  to be edited).

### D62. Partitioned survival models — Adopted

- **What:** `pex_model(type = "psm")` and a `curves` table (strategy,
  state, formula). Each alive state, in the order of the states table,
  has a curve: the share of the cohort in that state or an earlier one.
  With Progression-free, Progressed and Death, the curves are
  progression-free and overall survival. The first alive state’s share
  is its curve, each later alive state’s share is its curve minus the
  one before, and the only dead state has the rest.
  [`surv_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and seven other `surv_` functions give S(t) with flexsurv’s
  parameters; `^ hr` applies a hazard ratio. New example
  `pex_example("cancer_psm")` (made-up inputs; ICER about 32,000 at a
  threshold of 30,000, so the PSA and value of information have
  something to show).
- **Why:** partitioned survival is the usual model structure of oncology
  appraisals, and the main structure PEx Easy lacked.
- **How:** the curves are evaluated at the cycle boundaries, with `time`
  = years since the start and `cycle` = cycles completed (calculations
  are evaluated again at those times, so curves can use them). The trace
  then goes through the Markov code unchanged: correction, discounting,
  results by state and horizon, DSA, scenarios, PSA (with correlations)
  and value of information. One-off values are allowed on the dead state
  only, for the increase in its share. Errors: a share outside 0 to 1, a
  curve that goes up, not exactly one dead state, a curve on the dead
  state, a missing curve, `cycle_in_state` or `time_in_state` in a
  formula. Warning: a curve above a later state’s curve, which is
  lowered to it. Markov models ignore the curves and partitioned
  survival models ignore the transitions; both are kept, so changing the
  type loses nothing. The `initial` column is not used (the curves at
  time 0 give the start).
- **In the app:** *Model type* on the Start page. For a partitioned
  survival model, step 6 becomes *Survival curves* (one grid per
  strategy, with the alive states and a dead state only if it already
  has a curve, so the error can be fixed) and the transitions page is
  hidden; the states grid hides the share at start and the cycles to
  track, and keeps their values. Changing the type is one undoable
  change.
- **Checked:** hand calculations for every correction and discount
  timing, the example against
  [`pweibull()`](https://rdrr.io/r/stats/Weibull.html) directly, the PSA
  against runs one by one, and heemod’s `define_part_surv()` and hesim’s
  `Psm` (exact; 36 numbers in the validation article).
- **\[discuss\]** Crossing curves: PEx Easy lowers the earlier curve
  (PFS can never exceed OS), hesim raises the later one (OS raised to
  PFS) and heemod keeps both with no one progressed, so its shares add
  up to more than 1. Is lowering PFS the right default, or should
  crossing be an error?
- **\[discuss\]** `time` in a curve is the time at the cycle boundary;
  in a cost or utility it is the time at the start of the cycle, as in a
  Markov model. Clear in the documentation, but should curves use a name
  of their own?
- **\[discuss\]** A one-off cost at progression (the fall in PFS minus
  the deaths among the progression-free) is a common approximation, but
  the curves do not say who progresses; not included. Neither is reading
  curves from flexsurv fits (restricted mean survival is now in D63).

### D63. Survival curves of the results — Adopted **\[discuss\]**

- **What:** `pex_survival_summary(results)` gives, for each curve and
  strategy, the median, the mean over the time horizon and the share
  left at its end; `pex_plot_survival(results)` draws one panel per
  curve and one line per strategy. A partitioned survival model has one
  curve per alive state (named after the states it covers), the last one
  overall survival; a Markov model has overall survival only. The app
  shows them in a *Survival* card on the Results page and under the
  curves grid of a partitioned survival model, and the report has a
  *Survival* section. The Results page’s *Markov trace* card is now
  *Cohort trace*, as in the report: a partitioned survival model has no
  Markov trace.
- **Why:** appraisals check extrapolated curves by eye and against the
  trial’s medians, and judge whether the long-term tail is plausible
  (NICE DSU TSD 14); the share left at the end shows whether the time
  horizon is long enough.
- **How:** from the trace, with no new run: the curve of alive state j
  is the sum of the shares of the alive states up to j (one matrix
  product), so the curves are the ones the model used, after any
  lowering. Median: the first time the curve is at or below 50%, with
  straight lines between the cycle boundaries (the curves are known
  there only; the result moves smoothly with the inputs). Mean: the
  model’s half-cycle correction, undiscounted, so the mean of overall
  survival is exactly the undiscounted life years.
- **\[discuss\]** With annual cycles and a steep curve, the
  straight-line median can differ from the median of the fitted curve by
  part of a cycle. For a partitioned survival model the curve formula
  could be solved for 50% instead (not possible for a Markov model). Is
  the interpolation enough?
- **Revisit when:** Kaplan-Meier data can be uploaded, to overlay on the
  curves; medians of the PSA samples are wanted.
- **Answered (D143):** partitioned survival models report their curve’s
  exact median; Markov models keep straight lines; the methods say which
  (later).
- **Built (11.43):** the engine’s base case solves each curve, lowered
  to the later curves as the model used it, for 50% with
  [`uniroot()`](https://rdrr.io/r/stats/uniroot.html) between the two
  cycle boundaries where the trace crosses 50% (`psm_medians()`,
  results’ `medians`); a curve built with `surv_from_tp()`, or lowered
  to one, or that cannot be evaluated between the boundaries keeps
  straight lines. The report’s note says which; the methods do not
  report medians.

### D64. Starting a new model with a short dialog — Adopted **\[discuss\]**

- **What:** *Start a new model* on the Start page opens a dialog that
  asks for the name, the model type, the health states (one per line,
  the last one death), the strategies (one per line, the first the
  comparator), the cycle length and unit, and the time horizon. *Create*
  builds the outline: everyone starts in the first state; a Markov model
  has each state’s transition to itself (C, and 1 for death), so it runs
  at once; a partitioned survival model has no curves yet, and 8. Check
  lists them. Other settings are the defaults (3.5% discounting, 20,000
  per QALY, GBP). The description of the new model says what to enter
  next. The worked template (Healthy, Sick, Dead with illustrative
  values) stays one button away in the dialog.
- **Why:** a first step towards guiding users without health economics
  training (tier 2): they describe their question in their own words and
  get their own model to fill in, rather than a worked example to take
  apart. Experts save the typing of the states and strategies.
- **How:** `.pex_skeleton_model()` checks the answers (two states or
  more, one strategy or more, no repeated names, a positive cycle
  length, at least one and at most 10,000 cycles) and stops with a plain
  message that the dialog shows, keeping the dialog open. Opening the
  model follows the usual rule (the app asks first if the current model
  has unsaved edits); the question replaces the dialog.
- **\[discuss\]** The defaults (3.5%, 20,000, GBP) suit NICE; should the
  dialog ask for the country or currency? Should the dialog also ask the
  questions that guide the next steps (for example “Does the risk of
  death depend on age?”, which would add a life table)?
- **Answered (D143):** NICE’s defaults are kept; country presets are
  postponed (B4).

### D65. Standard errors and correlations from a covariance matrix — Adopted **\[discuss\]**

- **What:** `pex_set_covariance(model, matrix, parameters, type)` sets
  the standard errors of the named parameters (square roots of the
  variances) and the correlations between them (each covariance divided
  by the two standard errors), or with `type = "correlation"` the
  correlations only. The pairs of these parameters replace the ones the
  model had; pairs with a correlation of exactly 0 are left out; pairs
  with other parameters stay. On the Parameters page, *Paste a matrix*
  (under *Correlations between parameters*) reads a matrix with the
  parameter names in its first row and first column, copied from a
  spreadsheet (tabs), a CSV file (commas or semicolons) or R’s printout
  (spaces), in one undoable change. The hip replacement example now
  builds its coefficients’ standard errors and correlations with the
  function (the model is bitwise the same).
- **Why:** fitted survival curves and regressions come with a covariance
  matrix (flexsurv’s [`vcov()`](https://rdrr.io/r/stats/vcov.html) for
  log shape and log scale; the published matrix of the hip replacement
  regression). Typing each standard error and each pairwise correlation
  by hand (5 and 10 for that regression) is slow and error-prone; a
  model that leaves them out understates or overstates the uncertainty
  in the PSA.
- **How:** the matrix is used on the scale of each parameter’s standard
  error: logarithms for lognormal parameters, values for normal ones;
  gamma and beta take the standard error of their values and the
  correlation acts between normal scores (D53). Uniform and triangular
  parameters are set by their minimum and maximum, so they can only be
  in a correlation matrix. Errors in plain words for a matrix that is
  not square and numeric, names that are missing, repeated, not
  parameters or of fixed parameters, a variance not above 0, a
  correlation diagonal not 1, an asymmetric matrix (beyond 1e-8 in
  correlation units: a matrix computed by inverting a Hessian need not
  be exactly symmetric), a correlation of -1 or 1 or beyond, or a matrix
  that is not positive definite. Correlations come from
  [`stats::cov2cor()`](https://rdrr.io/r/stats/cor.html), so the hip
  replacement example keeps its numbers. The paste reader refuses a
  number written with a decimal comma or a thousands separator rather
  than guessing: “1,487” could be either.
- **\[discuss\]** Should the dialog accept a lower-triangular matrix, as
  papers often print correlation matrices, completing it by symmetry?
  Should it map other names (flexsurv’s `shape` and `scale`) to the
  model’s parameters in the dialog, rather than asking for the names to
  be edited in the pasted text?
- **Answered (D143):** postponed.

### D66. Expected loss curves — Adopted

- **What:** `pex_expected_loss(psa, wtp, population)` gives, for each
  threshold and strategy, the net monetary benefit given up on average
  by choosing the strategy rather than the best one in each PSA sample
  (Alarid-Escudero et al. 2019), per person or for a population, and
  marks the strategy with the highest expected net benefit, whose loss
  is the EVPI.
  [`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the curves; the app’s PSA page (*Expected loss*, after the
  acceptability curves, for the population of *Value of information*)
  and the report show them.
- **Why:** acceptability curves count how often a strategy is best, not
  what is lost when it is not, so a strategy that is best in most
  samples can still be the riskier choice. Expected loss curves show the
  optimal strategy, the stakes of each alternative and the value of
  further research in one figure; their authors recommend them as a
  complement to the acceptability curves and the EVPI.
- **How:** the same arithmetic as
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) (the
  sum of each sample’s best net benefit, column sums, the same guard
  against rounding below 0), so the optimal strategy’s loss equals the
  EVPI exactly and the optimal strategy is the one
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) marks.
  The plot uses a log scale by default, as dampack’s does, because a
  dominated strategy can lose a hundred times more than those near the
  frontier; a loss of 0 (a strategy best in every sample) cannot be
  drawn on it and is left out, and with no loss above 0 the scale is
  linear. Checked against dampack’s `calc_exp_loss()` on dampack’s
  example PSA and a Sick-Sicker PSA, with the allowance for dampack’s
  random tie-breaking used for the EVPI (D45).

### D67. Warnings about common mistakes — Adopted **\[discuss\]**

- **What:**
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about six mistakes that leave a model valid but change its
  results: parameters, calculations or tables that no formula of the
  model uses, directly or through calculations (a scenario’s formula for
  a calculation counts as part of it); a dead state with a utility or a
  cost per cycle; a state not marked as dead, with a utility of 0, that
  people are in at the end of a cycle; a state no one is ever in;
  strategies whose discounted and undiscounted costs, QALYs and life
  years agree to a relative 1e-12; a parameter above 0 whose normal
  distribution gives values below 0 with a probability above 0.1%. They
  show wherever warnings show: the app’s *Check* step and status, the
  results’ `checks` and the report.
- **Why:** the earlier checks find models that cannot run and values
  that are out of range; these find models that run and are wrong, such
  as a treatment effect entered as a parameter that no transition uses,
  or a copied strategy that was never edited. Model reviewers look for
  such mistakes (Tappenden and Chilcott 2014). TECH-VER’s black-box
  tests (Büyükkaramikli et al. 2019, Table 2) include three of them in
  another form: “Normal for other variables as long as samples do not
  violate the requirement to remain positive when appropriate” (gamma or
  lognormal for costs and hazard ratios, beta for utilities and
  probabilities); “Check if all sampled input parameters in the PSA are
  correctly linked to the corresponding event/state calculations”; and
  equal inputs for all options giving the same life years and QALYs, of
  which PEx Easy checks the converse (the same results where the inputs
  should differ). A dead state with values per cycle and a state no one
  is ever in are not in that table; they follow from what the states
  mean. The existing warnings already cover TECH-VER’s tests that
  everyone has died at the end of a lifetime horizon (more than 1% alive
  warns) and that the dead never decrease (people leaving a dead state).
- **How:** the unused inputs come from the compiled formulas of the
  model’s type (transitions or survival curves) and its values, then the
  calculations they reach, until nothing new is reached; the check waits
  until no formula has an error, which would hide what it uses. The run
  of the base case keeps each state’s lowest and highest utility and
  cost per cycle next to the ones it kept for the existing warnings; a
  state’s share at each cycle boundary comes from the trace. A starting
  state that everyone leaves in the first cycle, such as the hip
  replacement model’s primary operation (utility 0, as published), is
  not flagged: people spend no time in it beyond the start of the model.
  A warning common to several strategies is given once (“in every
  strategy”). None of the five examples gets one of these warnings.
- **Not repeated for each model:** TECH-VER’s black-box tests of the
  arithmetic (discounting, the within-cycle correction, parts adding up
  to totals, shorter horizons). A model’s inputs cannot change whether
  they pass; PEx Easy’s own tests and the cross-checks of the validation
  article test that arithmetic.
- **\[discuss\]** The 0.1% threshold for normal distributions, and
  whether a parameter kept on purpose (for a planned scenario, say)
  should be able to silence the warning about unused inputs.
- References: Büyükkaramikli NC, Rutten-van Mölken MPMH, Severens JL,
  Al M. TECH-VER: a verification checklist to reduce errors in models
  and improve their credibility. PharmacoEconomics.
  2019;37(11):1391-1408. <doi:10.1007/s40273-019-00844-y>. Tappenden P,
  Chilcott JB. Avoiding and identifying errors and other threats to the
  credibility of health economic models. PharmacoEconomics.
  2014;32(10):967-979. <doi:10.1007/s40273-014-0186-2>.
- **Answered (D143):** unused inputs always warn; the warnings gain a
  line saying that they need to be read in the light of the model and
  may or may not be harmless (later).
- **Built (11.40):** `.pex_warnings_note`, in the app’s *Check* step,
  the report’s checks and the printed checks, wherever there is a
  warning.

### D68. Observed survival to compare with — Adopted **\[discuss\]**

- **What:** a model can hold observed survival (`observed` in
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md):
  `strategy`, `curve`, `time` in years, `survival` from 0 to 1), such as
  the Kaplan-Meier estimates of the trial its curves were fitted to. The
  data change no result.
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them as points over the model’s curves (also on the app’s
  *Survival curves* step);
  [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
  gives, for each curve and strategy, the observed points within the
  time horizon and the largest difference between the model and them,
  with its time; the report shows the points and the comparison; the app
  enters them in *Compare with observed survival* in the Results page’s
  *Survival* card. They are saved with the model (JSON and R script).
- **Why:** survival curves are often typed into a model from a fit, a
  publication or a submission, and parameters in another parametrization
  or other time units than the formula expects (a Weibull scale for a
  rate, months for years, survreg’s scale for flexsurv’s shape) give a
  curve that still looks plausible on its own. Drawn over the data it
  was fitted to, the mistake shows at once. Latimer (2013), the journal
  version of NICE DSU TSD 14, found that none of 45 NICE cancer
  appraisals systematically justified its survival model and that the
  plausibility of the extrapolated part of the curves was very rarely
  considered. How a curve fits the observed data and what it does after
  them are both on the plot.
- **How:** a curve is named as in the curves table: “Overall survival”
  (also when left empty) or, in a partitioned survival model, an alive
  state, for the share in that state or an earlier one; the last alive
  state’s curve is overall survival, and a Markov model has overall
  survival only. Rows that cannot be used (an unknown strategy or curve,
  a missing or negative time, a survival outside 0 to 1, with “0.85 for
  85%” when it looks like a percentage) are warnings, one per problem
  with its rows, and are left out of the plot and the comparison. The
  model’s curve is joined by straight lines between the cycle
  boundaries, as for the median; points after the time horizon are drawn
  (the time axis extends to them) but not compared. The absolute value
  of the largest difference is the Kolmogorov-Smirnov distance between
  the curves at the observed times. In the app, observed data follow
  renamed states and strategies, go with deleted ones, are not copied
  with a strategy, and text in a time or survival cell is refused;
  editing them keeps the DSA, threshold, two-way, scenario and PSA
  results current, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  accepts analyses whose model differs only in its observed survival.
  The examples have no observed data, as their inputs are illustrative;
  the guide uses overall survival of the NCCTG lung cancer trial (`lung`
  in the survival package) with the Weibull curve flexsurv fits to it.
- **\[discuss\]** Should
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warn when a curve is far from its observed points within the follow-up
  (say by more than 10 percentage points), as a likely parametrization
  mistake? Not done: how far is too far depends on the number at risk,
  which the table does not hold. A later version could keep the number
  at risk to draw confidence bands. Points rather than a step function:
  the Kaplan-Meier curve is a step function, but points also suit
  survival read off a published figure or reported at a few times.
- Reference: Latimer NR. Survival analysis for economic evaluations
  alongside clinical trials—extrapolation with patient-level data:
  inconsistencies, limitations, and a practical guide. Med Decis Making.
  2013;33(6):743-754. <doi:10.1177/0272989X12472398>.
- **Answered (D143):** postponed.

### D69. EVPPI of groups of parameters — Adopted **\[discuss\]**

- **What:**
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  takes groups of two to four parameters as elements of a list (labeled
  by the list’s names, an unnamed group by its parameters joined with
  ” + “) and estimates each group’s EVPPI next to the single parameters;
  the output gains `n_parameters`, and a group’s description lists its
  parameters. A model holds named groups (`parameter_groups`: `group`,
  `parameter`), saved in JSON and the R script, which
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) adds
  by default when the PSA has enough samples; they change no result,
  like observed survival (D68). The app enters them under *Groups of
  parameters* in the *Value of information by parameter* card
  (parameters chosen from a list; renamed parameters follow); the plot
  draws groups in a second color with a legend; a note names the groups
  that need more samples and the estimates above the EVPI; the report
  lists the groups among the inputs and in the EVPPI table.
- **Why:** a study usually measures several parameters at once (a trial
  gives the treatment effect and the utilities, a cost survey all the
  costs), and EVPPIs do not add up. In Sick-Sicker (5,000 samples,
  seed 1) each utility alone is worth at most \$35 per person and the
  three together \$178, because the benefit of treatment A turns on the
  difference between two utilities. The value of a proposed study is the
  EVPPI of the parameters it would measure (ISPOR task force, Rothery et
  al. 2020).
- **How:** the regression of Strong, Oakley and Brennan (2014) on the
  tensor product of the parameters’ cubic regression splines, mgcv’s
  `te(..., bs = "cr")`, built in base R from the basis of D50: five
  knots per parameter at evenly spaced distinct values (four for four
  parameters, as in voi), one penalty per parameter scaled to a largest
  eigenvalue of 1 as in mgcv, the product constrained to mean 0 with the
  intercept fitted apart, and the penalties chosen per strategy by GCV
  with the factor 1.4. The search, on the logs of the penalties between
  1e-5 and 1e7 times the mean diagonal of X’X: the best common penalty
  on a 13-point grid, L-BFGS-B, then each penalty alone over the grid,
  with L-BFGS-B again from any better point (the score often has several
  local minima). A group needs twice as many samples as coefficients
  (50, 250 and 512); fixed parameters are left out of a group (they
  change nothing);
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about rows and groups it cannot use (no name, an unknown or
  fixed parameter, fewer than two or more than four parameters with a
  distribution, the name of a parameter). Two parameters take 0.05 s;
  for two strategies, three take 0.5 s at 1,000 samples and 1.3 s at
  5,000, four 4 s and 6 s (mgcv: up to 20 s for one group).
- **Checked against mgcv:** `tools/pex_crossvalidate.R` fits nine groups
  (three per example, 5,000 samples, seed 12345, each model near its
  ICER: HIV at 6,300, THR at 2,200, Sick-Sicker at its threshold) with
  `gam(y ~ te(..., bs = "cr", k = k), method = "GCV.Cp", gamma = 1.4)`
  and the same knots. At the same penalties the GCV scores agree to
  about 1e-7. Eight EVPPIs agree within 1e-5 of their value; for the
  Sick-Sicker utilities the two searches stop at different local minima
  (ours lower for two strategies, mgcv’s lower by 1e-4 for the third)
  and the EVPPIs differ by 0.7%; 1% is allowed, as for one parameter.
  voi 1.0.3’s default (mgcv’s own knot placement, GCV without the
  factor) agrees within 2%. mgcv’s search can go to penalties of 1e11
  times the scale of the data, where rounding in the penalty (about
  1e-16 of its size) penalizes the products of straight lines, which
  have no penalty in exact arithmetic: at HIV’s threshold of 20,000
  (EVPI 1.59 per person, every EVPPI from a few samples), mgcv’s fit of
  the three state costs then has 7 degrees of freedom instead of 8 and
  an EVPPI of 0.026 against our 0.071. A lower bound below 1e-5 lets the
  search reach lower scores in some cases (HIV’s four parameters at
  20,000: 3,899.7 at 1e-8 against mgcv’s 3,929.6 and our 3,940.8, EVPPIs
  within 0.5%), but at 1e-10 the factorization failed when some
  penalties were small and others large, so the bounds stay; 80 random
  groups of two to four parameters of the five examples (300 to 2,000
  samples) all ran.
- **Impossible estimates:** at HIV’s threshold of 20,000 both tools give
  2.09 for the effect and the cost in state A, against an EVPI of 1.59,
  and with seed 1 the three state costs together get 1.63 against 1.80
  for the cost in A alone; near the ICER (6,300) the same samples give
  801 and 717. An EVPPI that rests on a few samples is imprecise, and a
  group’s regression has more freedom near the corners of the
  parameters’ range, where samples are few. The app and the report say
  so when an estimate is more than 1% (and 0.005 per person) above the
  EVPI or a group’s is that much below one of its parameters’; the help
  example of a group uses 6,300.
- **\[discuss\]** Groups of more than four parameters need a Gaussian
  process (voi’s default beyond four), which is not included; the app
  and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  explain the limit. A search from several starting points would find
  the lowest GCV score more often, at several times the cost. Standard
  errors of the estimates (Strong et al. give a method) would show how
  far an EVPPI can be trusted. The examples have no groups; the guide
  shows one on Sick-Sicker.
- References: Strong M, Oakley JE, Brennan A. Estimating multiparameter
  partial expected value of perfect information from a probabilistic
  sensitivity analysis sample: a nonparametric regression approach. Med
  Decis Making. 2014;34(3):311-326. <doi:10.1177/0272989X13505910>.
  Rothery C, Strong M, Koffijberg HE, et al. Value of information
  analytical methods: report 2 of the ISPOR Value of Information
  Analysis Emerging Good Practices Task Force. Value Health.
  2020;23(3):277-286. <doi:10.1016/j.jval.2020.01.004>. Wood SN.
  Generalized Additive Models: An Introduction with R. 2nd ed. CRC
  Press; 2017 (section 5.6).
- **Answered (D143):** kept; several starting points are postponed (the
  rest came with D93 and D108).

### D70. Spline survival curves — Adopted **\[discuss\]**

- **What:**
  [`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`surv_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the survival S(t) of a Royston-Parmar spline model (flexsurv’s
  `flexsurvspline()`) on the hazard, odds and normal scales, and
  [`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  the probability of the event in a cycle, 1 - S(t + h) / S(t). They
  take the coefficients `gamma` (`coef(fit)`) and the knots on log time
  `knots` (`fit$knots`). In a formula each is written as
  [`c()`](https://rdrr.io/r/base/c.html) of numbers or formulas,
  `surv_spline(time, c(gamma0, gamma1, gamma2), c(-6.68, -0.24, 2.28))`,
  and each run keeps its own values; in R they can be vectors or
  matrices with one row per value of `time`, as in flexsurv. The formula
  help, the glossary (spline curve, cure fraction), step 6 *Survival
  curves*,
  [`?pex_survival`](https://pexeasy.ipen.page/reference/pex_survival.md)
  (reading a fit, covariates, the PSA with `vcov(fit)` and
  [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md),
  mixture cure curves), the guide and a section of the validation
  article describe them.
- **Why:** when the hazard changes shape over time the standard
  distributions fit poorly, and NICE DSU TSD 21 (Rutherford et al. 2020)
  describes flexible parametric models as the next step after TSD 14;
  Royston-Parmar splines are the most used of them and flexsurv fits
  them. D55 left them out, so a spline fit had to be copied into a
  lookup table of probabilities, which loses the PSA.
- **How:** with x = log t, the spline s(x) = gamma0 + gamma1 x + sum_j
  gamma\_(j+1) v_j(x), with flexsurv’s natural cubic terms v_j(x) = (x -
  k_j)+^3 - lambda_j (x - k_min)+^3 - (1 - lambda_j) (x - k_max)+^3 and
  lambda_j = (k_max - k_j) / (k_max - k_min), is the log cumulative
  hazard (S = exp(-exp(s))), the log cumulative odds (S = 1 / (1 +
  exp(s))) or the probit (S = Phi(-s)). Formulas cannot hold text, so
  each scale has its own function, as the Weibull has
  [`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  (D55). The probability comes from the difference of log S at both ends
  of the cycle, each scale with its own stable form
  ([`expm1()`](https://rdrr.io/r/base/Log.html),
  [`log1p()`](https://rdrr.io/r/base/Log.html), `pnorm(log.p = TRUE)`),
  so it stays exact where S itself is too small to represent; flexsurv’s
  `psurvspline(lower.tail = FALSE)` computes S as 1 - (1 - S), with a
  relative error of about 1e-16 / S (half the digits at S = 1e-8), so
  its 1 - S(t + h) / S(t) drifts in the tail and gives NaN once S rounds
  to 0.
- **[`c()`](https://rdrr.io/r/base/c.html) in formulas:** every value in
  a formula is one number per run, so
  [`c()`](https://rdrr.io/r/base/c.html) would join the runs. It is
  allowed only as the `gamma` and `knots` arguments of the six functions
  (matched by name or position with
  [`match.call()`](https://rdrr.io/r/base/match.call.html)), each with
  at least two values and the same number in both; there it builds a
  matrix with one row per run, flexsurv’s own form. Anywhere else it
  stays an error, so no existing formula changes meaning.
- **Checks:** all values finite, knots increasing, the lengths recycled
  with `time`. The slope gamma1 must be above 0: below the first knot
  the spline is a straight line in log t, and only a positive slope
  makes S start at 1 (then S(0) = 1 follows from log 0 = -Inf, with no
  special case). A spline whose sampled coefficients make it decrease
  somewhere would have survival going up; the Markov engine stops at the
  negative probability and the partitioned survival engine at the rising
  curve, both naming the run, rather than clamping the curve, which
  would hide the invalid sample (none of the 2,000 samples of the hesim
  fits below does).
- **Mixture cure:** no new function:
  `cure + (1 - cure) * surv_weibull(time, shape, scale)` in a curve, or
  1 - S(time + cycle_length) / S(time) of it as a transition, with any
  curve for those not cured; the help and the glossary show it.
- **Warning:** coefficients of a spline are often negative, so the
  warning about normal parameters that can fall below 0 (D67) skips
  parameters used in `gamma` of a spline curve, directly or through
  calculations; its advice (a gamma or lognormal distribution) would be
  wrong for them.
- **Checked:** against flexsurv 2.4.0’s `psurvspline()` for the three
  scales with 0, 1 and 3 internal knots, before, between and beyond the
  knots (S within 1e-12, the probability within 1e-10), the tails
  against closed forms, and without internal knots against the Weibull
  (PH), log-logistic and lognormal curves. `tools/pex_crossvalidate.R`
  adds heemod’s `define_surv_spline()` on the three scales (annual and
  monthly cycles) to the survival curve checks, and a partitioned
  survival model of spline fits to hesim’s `psm4_exdata`
  (progression-free survival on the hazard scale with one internal knot,
  overall survival on the odds scale with two, two treatments as
  covariates; three strategies, monthly cycles for 20 years) against
  heemod’s `define_part_surv()` and hesim’s `Psm`, and its PSA with the
  fits’ covariance matrices against hesim’s (2,000 samples each; means
  and SDs within 3 SE). The PSA takes about 1 s (hesim 3.3 s).
- **In the guide:** a spline with one internal knot fitted to the lung
  data is no closer to the Kaplan-Meier curve than the Weibull, and its
  AIC is higher; a more flexible curve is not always a better one, and
  the comparison with observed survival (D68) shows it.
- **\[discuss\]** flexsurv’s `timescale = "identity"` and
  `spline = "splines2ns"` are not included. Clamping a rising sample to
  its running minimum, or resampling it, would let a PSA finish where it
  now stops; both change the distribution, so neither is done. An app
  form that fills in the formula, the parameters and the covariance
  matrix from a fit’s printout would spare the typing (the roadmap item
  of D55). Cure models fitted with flexsurvcure are possible by formula
  but not cross-checked.
- References: Royston P, Parmar MKB. Flexible parametric
  proportional-hazards and proportional-odds models for censored
  survival data, with application to prognostic modelling and estimation
  of treatment effects. Stat Med. 2002;21(15):2175-2197.
  <doi:10.1002/sim.1203>. Jackson C. flexsurv: a platform for parametric
  survival modeling in R. J Stat Softw. 2016;70(8):1-33.
  <doi:10.18637/jss.v070.i08>. Rutherford MJ, Lambert PC, Sweeting MJ,
  et al. NICE DSU Technical Support Document 21: flexible methods for
  survival analysis. 2020.
- **Answered (D143):** impossible samples keep stopping the PSA (C1);
  the other options are postponed.

### D71. Models edited in R — Adopted **\[discuss\]**

- **What:** every exported function that takes a model
  ([`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md),
  the analyses,
  [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md),
  the exports,
  [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  and the print method) reads it as
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  reads its arguments, and warns once about names that are not part of a
  model: elements of the list, settings and columns of a section.
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  warns in the same way about a file’s names, and the app shows the
  warning in plain words when it opens such a file. Results and returned
  models hold the model as read.
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  itself warns about the columns and settings it ignores (a `Dist`
  column given to it was dropped without a word too), and a section
  column with more values than rows (a matrix) or settings that are not
  a list are refused in plain words.
- **Why:** a model is a list of data frames, and R users edit it
  directly. Only
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), the
  app and the JSON reader normalized a model, so an edited one could
  crash with an R error (a section without its `dist` column, strategies
  as plain text, a misspelled column: “argument is of length zero”, “\$
  operator is invalid for atomic vectors”), be checked as written rather
  than as
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  reads it (numbers as text “missing or not a number”, “Beta” an unknown
  distribution, a row with a blank strategy naming an unknown strategy
  ’’), or lose an input without a word: a misspelled setting
  (`m$settings$horizon`), element (`m$parameter`) or column was ignored,
  and a column `Dist` would have made every parameter fixed in the PSA
  once normalized.
- **How:** `.pex_read_model()` checks the class (anything else is
  refused, as before), warns with `.pex_warn_unknown()` and normalizes
  with `.pex_as_model()`. A model already normalized comes back
  identical, so no result changes (the five examples and the test models
  are identical before and after, and the 556 cross-checked numbers do
  not move). The internal runs of the analyses (`.pex_prepare()`,
  `.pex_engine()`) and the app’s runs on each edit are unchanged.
  Normalizing took about 4.5 ms per model, mostly in
  [`data.frame()`](https://rdrr.io/r/base/data.frame.html) and in
  subsetting data frames; it now builds them with
  [`list2DF()`](https://rdrr.io/r/base/list2DF.html) and selects rows
  column by column (`.pex_rows()`), with identical output, in about 2 ms
  (most of the rest is [`trimws()`](https://rdrr.io/r/base/trimws.html)
  on each text column, kept for clarity). The warning is a condition of
  class `pex_unknown_names` carrying the names, so the app words it for
  people who do not use R.
- **Warning, not error:** an unknown name changes nothing, so the model
  still runs; the warning names each one so that a misspelling is
  noticed. Users who keep their own columns (a source for each
  parameter, say) see the warning every time; the `description` column
  holds such notes and is saved with the model.
- **\[discuss\]** Extra columns are dropped rather than kept: keeping
  them would carry them into JSON and the app, which have no place for
  them. Editing a model with `$<-` could normalize on assignment instead
  (an S3 method), but sub-assignment such as
  `m$parameters$value[1] <- 2` goes through it too, and a model
  normalized half-way through a series of edits (rows dropped,
  reordered) would surprise; reading at the entry points catches every
  way of editing.
- **Lists of columns (10.46):** a section given as a list of its columns
  is read as a data frame is, by the columns of its section’s names, and
  no longer by
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html), which
  repeated a column into rows it fits a whole number of times (two
  values for four parameters became 1, 2, 1, 2), counted the rows of
  columns that are then ignored, split a column that is a list, a data
  frame or a matrix into columns of other names (the column read as
  missing values) and stopped at an element `NULL`. Each column holds
  one value per row, or one value for all rows, as
  [`data.frame()`](https://rdrr.io/r/base/data.frame.html) repeats one;
  an element `NULL` is no column, as in
  [`data.frame()`](https://rdrr.io/r/base/data.frame.html); a list
  without names, a column of another length, a column that is not a
  vector of values and two columns of one name (in a list or a data
  frame, as [`cbind()`](https://rdrr.io/r/base/cbind.html) gives) are
  refused in plain words. States given as a list keep their `initial`
  shares. After the code review: one value is repeated into every row
  only from a list (a data frame built by hand with a column of one
  value is still refused); a list element without a name is refused,
  where it was dropped with a warning; tables in the long form are told
  from a list of tables by a column `name`, `x` or `y`; a matrix of text
  with more than one column is read by its columns in the sections given
  by names (states, strategies, cost categories, events, nodes), where
  each cell became a name; a subgroup weight of text that is not a
  number is marked NaN when given once or in a matrix too; and model
  files keep their columns’ names as written (`optional = TRUE`,
  `fix.empty.names = FALSE`), so two columns of one name are refused
  there as well.
- **Matrices (10.47):** the warning about names that are ignored names
  the columns of a section given as a matrix that are not part of a
  model, as those of a data frame (“column ‘SE’ of ‘parameters’”), and a
  matrix without column names (“columns without names of ‘parameters’”),
  which [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  names V1, V2 and so on; text in one column is the names of the
  sections given by names, whatever its column’s name, and is not named.
- **Answered (D143):** kept.

### D72. Budget impact analysis — Adopted **\[discuss\]**

- **What:** a model section `budget` gives the numbers of people who
  start each strategy in each year, without the new technology
  (current mix) and with it (new mix).
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  gives the cost of each year in both worlds, the budget impact (new
  minus current) and its running total, by strategy and by cost
  category, with the cost per person in each year after starting;
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws it, and the app and the report show it. The section changes no
  other result.
- **Why:** budget holders ask what adopting a technology costs each
  year, and many reimbursement bodies ask for a budget impact analysis
  next to the cost-effectiveness analysis. According to the ISPOR good
  practice report (Sullivan et al. 2014,
  <https://doi.org/10.1016/j.jval.2013.08.2291>; earlier Mauskopf et
  al. 2007, <https://doi.org/10.1111/j.1524-4733.2007.00187.x>), its key
  elements are the eligible population, the current and the new mix of
  treatments and their costs; a cohort model can supply the costs if it
  accounts for people entering and leaving the population, and users
  should be able to include or exclude cost categories.
- **How:** each year’s starters are a cohort of the model: the cost of
  year t is the sum over strategies and over years y up to t of the
  people who started in year y times the model’s cost per person in
  their year t - y + 1. The cost per person of a year is the sum of the
  model’s undiscounted costs per cycle in it, with the model’s
  half-cycle correction and one-off costs, so that the budget impact
  uses the costs of the cost-effectiveness analysis; a cycle that spans
  the end of a year is shared between the two in proportion to its time
  in each (exact when cycles divide a year). The base case keeps each
  category’s cost per cycle (`results$cycles_by_category`) for the split
  by category. Checked against heemod’s open cohort
  (`run_model(inflow = )`), whose people entering in a cycle are counted
  from its start: with method “beginning” (correction “start”) the two
  agree exactly (70 numbers: annual and monthly cycles, two cost
  categories, five budget years); with “end” and “life-table” heemod
  counts people entering at a cycle boundary in the cycle before it as
  well, and its `model_time` is calendar time, so time-dependent models
  differ by design.
- **\[discuss\]** Starters only: people already treated before year 1
  are not followed unless counted as starters of year 1, whose costs
  then follow the model from its start; switching treatments part-way
  (prevalent patients moving to the new technology from a state other
  than the starting one) would need a starting distribution per cohort.
  Each cohort follows the model from its start, so formulas of time
  count the time since starting; calendar changes, such as a price drop
  when a patent ends, are not modeled (a scenario with the changed price
  shows its effect). Costs are not discounted, as a budget is the money
  spent in each year. The table holds numbers of people rather than an
  eligible population and market shares, which users multiply
  themselves. Costs only: the number of people treated or alive and the
  health outcomes of each year are not reported, and the analysis is
  deterministic (no PSA of the budget impact).
- **Answered (D143):** kept; the extras are postponed.

### D73. Models shared as links — Adopted **\[discuss\]**

- **What:** `pex_to_link(model, url)` writes a link that opens a model
  in the web version of PEx Easy, and
  [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  reads one. The web version opens such a link when it starts, and its
  Save and export page has a *Share as a link* card.
- **Why:** on the web, people share by link. The web version is a static
  site with no server to store models, so the model travels in the link
  itself.
- **How:** after `#model=` comes the model’s JSON (as
  [`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  writes it, so numbers stay exact) as a gzip file (RFC 1952), written
  in the URL-safe base64 alphabet without padding (RFC 4648, section 5).
  Browsers do not send the part after `#` to the web server, so the
  model is stored only in the link. Opening a link checks the model as
  opening a file does. Links hold up to 50,000 characters of model; the
  examples need 2,200 to 3,200, and the app warns above 8,000, which
  some email and chat programs cut. A link made in the app disappears
  when the model changes, so that no one copies a link to an older
  version, and the app takes the model out of its address once it has
  read it, so that the address bar never holds an older model than the
  one on the screen.
- **Why a gzip file, read through a temporary file:**
  [`memDecompress()`](https://rdrr.io/r/base/memCompress.html) never
  returns from compressed data that is cut short. Since R 4.0 it doubles
  its buffer whenever zlib asks for more input, so a link missing its
  last characters filled 13.5 GB of memory here (R 4.3.3; R’s
  development version still does this unless R is built with
  libdeflate). [`gzfile()`](https://rdrr.io/r/base/connections.html)
  reads at most what the file holds, warns when the data are damaged or
  the CRC-32 does not match, and deflate unpacks to at most about 1,000
  times its size, so a link of 50,000 characters gives at most about 39
  MB. [`gzfile()`](https://rdrr.io/r/base/connections.html) checks the
  CRC only when the compressed data end where they should, so the length
  in the file’s last four bytes must also match what was read. Whatever
  is cut or changed, a link opens the model it was made from or nothing
  (a test cuts and changes links; 3,000 random changes gave no other
  model).
- **\[discuss\]** Anyone who has a link can open its model, and links
  stay in browser histories and messages; there is no password or
  expiry. A future format would use another key (such as `#model2=`), so
  that old links keep working. The local app has no card, because its
  address (localhost) is not one others can open, and
  [`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  needs the address of a web version, because the package does not know
  where one is hosted. Reloading a page opened from a link starts the
  app afresh, because the app takes the model out of the address;
  keeping the address in step with every change instead would fill the
  browser’s history with versions.
- **Answered (D143):** before a link is copied, the app says that anyone
  with it can open the model; links leave out patient data (D77)
  (later).
- **Done (`progress.md` 11.3):** the box that shows a link and *Copy
  link* holds, above them, the note that anyone who has the link can
  open the model, with all its inputs, including any patient data, that
  the link has no password and does not expire, and that it stays in
  browser histories and in the emails and chats it is sent in; the web
  check reads it. **\[discuss\]** A simulation’s table of patient data
  (D86) is one of its inputs, so its links carry it, as its files do;
  leaving it out would give a model that cannot run. Page 6a’s data are
  in no model yet (D77). The later item, links that leave out patient
  data, is to be settled for these tables too.

### D74. Survival curves from fitted models — Adopted **\[discuss\]**

- **What:** `pex_survival_fit(fit, name)` turns a flexsurv fit into PEx
  Easy parameters (with standard errors and correlations) and the
  formulas of its curve for each covariate pattern;
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds them to a model. The warning about normal distributions below 0
  skips arguments that can be negative.
- **Why:** entering a fitted curve by hand (estimates, back-transforms,
  covariate effects, covariance, formula) invites errors that change the
  results silently; reading them from the fit removes the copying.
- **How:** each estimate becomes a parameter on the scale flexsurv
  estimated it on: lognormal with the median at exp(estimate) for
  log-scale parameters, since PEx Easy’s lognormal takes the median and
  a standard error on the log scale, and normal otherwise. With the
  fit’s correlations, the PSA draws exactly flexsurv’s multivariate
  normal on that scale. Covariates enter the formula as flexsurv applies
  them: a factor exp(coefficient) on a log-scale parameter, an added
  coefficient on the others. The helper reads the fit’s elements and
  calls no flexsurv function: the covariates of each pattern are
  evaluated as flexsurv’s `form.model.matrix()` evaluates new data (the
  fit’s terms with their `predvars`, levels and contrasts), so factors,
  interactions and terms such as `ns(age, 2)` give flexsurv’s design
  rows, and the coefficient names and `mx` of the fit are checked
  against them. Without `newdata`, a fit whose covariates are all
  factors of the data gets every combination of levels; any other
  covariate needs `newdata`, so no curve silently sits at the mean of
  the data, which is flexsurv’s default.
- **Precision:** flexsurv’s `summary(type = "survival")` computes 1 −
  F(t), which loses relative precision where S(t) is small (at 40 years,
  a Weibull curve with S = 9.27e-14 is off by 3e-4 relative); the
  `surv_*()` helpers compute S(t) directly and agree with
  `pweibull(lower.tail = FALSE)`. The tests therefore compare up to 15
  years, where the gap is at most 9e-13 relative (Gompertz, S = 2.8e-5),
  within their 1e-12.
- **\[discuss\]** Only flexsurv fits for now; fits from other software
  (survreg, Stata, SAS) use other parametrizations, which an app form
  could convert. Numeric covariates enter at the values given, so a
  curve for a population is the curve at those values, not the average
  of individual curves (NICE DSU TSD 14 prefers the latter for
  heterogeneous groups). One-way sensitivity analysis of correlated
  curve parameters is of little use, so the helper leaves their DSA
  ranges empty. The Gompertz case of the tests sits within 10% of its
  tolerance because of flexsurv’s 1 − F(t); comparing with exp(−H(t))
  from `summary(type = "cumhaz")`, which flexsurv computes without that
  loss, would widen the margin (a change to a test, so it waits for your
  permission).
- **Answered (D143):** postponed.

### D75. Fitting survival curves to data — Adopted **\[discuss\]**

- **What:** `pex_fit_survival(data, time, event, name, group)` fits the
  exponential, Weibull, Gompertz, log-logistic, lognormal, gamma and
  generalized gamma curves to right-censored times by maximum
  likelihood, in base R, and returns each as a curve in the format of
  D74 (parameters with standard errors and correlations, and formulas
  per group) with its log-likelihood, AIC and BIC.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
  Kaplan-Meier curve of each group with the fitted curves.
- **Why:** fitting and choosing the survival curves (NICE DSU TSD 14) is
  the step of most cancer models that still needs R and flexsurv. The
  web version loads only base R and PEx Easy’s own files (D44), so
  curves fitted in base R let a visitor go from trial data to a model in
  the browser (the app page is a later batch).
- **How:** flexsurv’s parametrizations and estimation scales (the log of
  each positive parameter), so the results feed D74’s formulas unchanged
  and can be checked against flexsurv. The negative log-likelihood is
  minimized by BFGS with central-difference gradients, starting from
  nested fits: the exponential (exact in closed form, per group) starts
  the Weibull (shape 1), Gompertz (shape 0) and gamma (shape 1); the
  Weibull starts the lognormal; the lognormal starts the log-logistic;
  the best of the Weibull (Q = 1), lognormal (Q = 0) and gamma (Q =
  sigma) starts the generalized gamma, so its likelihood is never below
  theirs. Newton steps with a finite-difference Hessian and a five-point
  gradient then polish the estimates, and the covariance is the inverse
  of that Hessian. The differences step 1e-3 of 1 / sqrt(curvature)
  along each axis, the distance over which the log-likelihood changes by
  about 1/2: with a step of 1e-3 of the parameter, the Gompertz fitted
  in days (a shape near -0.0015 per day with a standard error of 6e-4)
  had standard errors 0.4% and 0.8% off the exact Hessian’s; with the
  scaled steps they agree within 4e-8. A curve counts as converged only
  if the Hessian is positive definite and a Newton step could raise the
  log-likelihood by less than 5e-9; any other is listed with the reason,
  without a curve. A group (such as the treatment arm) changes the
  location parameter only, as flexsurv’s `~ group`: a hazard ratio for
  the Gompertz, a time ratio for the log-logistic, lognormal, gamma and
  generalized gamma, both for the exponential and Weibull. Separate
  curves per group come from fitting each group’s data.
- **Precision:** the generalized gamma’s density is written so that the
  terms that cancel near Q = 0 are computed as series, and its survival
  uses a second-order expansion in Q for \|Q\| \< 1e-5, where
  [`pgamma()`](https://rdrr.io/r/stats/GammaDist.html) (as in flexsurv)
  loses digits; at 1e-5 the two agree within 6e-12. In the prototype,
  against flexsurv run with a tight tolerance on `bc` with and without
  the group, the log-likelihoods agreed within 1e-9 (PEx Easy’s never
  lower), the estimates within 4e-6 and the standard errors within
  1.2e-5 relative. At its default tolerance flexsurv’s Gompertz and
  generalized gamma estimates were up to 4e-4 away, with lower
  log-likelihoods. The cross-check (validation article) compares 98
  estimates, standard errors and log-likelihoods on `bc` by group and on
  survival’s `veteran` data in days; where the estimates differ most
  (4e-6, the gamma on `bc`), PEx Easy’s log-likelihood is 5e-10 higher.
- **Speed:** with 10,000 people and a group, each curve with the fits
  that start it takes 0.1 s (exponential, Gompertz) to 1.3 s
  (generalized gamma); the seven curves of `bc` by group take 0.4 s
  together.
- **Refusals:** times of 0 or less (flexsurv refuses them too; some
  analysts add half a day to events on day 0), events other than 0/1,
  missing values, a group with one value or without an event.
- **\[discuss\]** BIC uses the number of people, as flexsurv’s
  [`BIC()`](https://rdrr.io/r/stats/AIC.html) does by default; some
  prefer the number of events. Spline curves are not fitted yet
  (flexsurvspline’s knots at quantiles of the log event times); no left
  truncation, weights or interval censoring; a group acts on the
  location parameter only.
- **Answered (D143):** the fit table shows both BICs, counting people
  and counting events (later).
- **Built (11.44):** `bic_events` beside `bic` in
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)’s
  table and statistics, in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)’s
  statistics (flexsurv’s `events`), in both printouts and in page 6a’s
  table (“BIC (people)”, “BIC (events)”).
- **Added (11.16):** the steps are 3% of 1 / sqrt(curvature), and the
  stencils’ errors fall with the fourth power of the step: the
  five-point stencil on the axes, Richardson’s extrapolation of the
  four-point stencil off them. Over steps of 1e-3 the log-likelihood
  changed by only 1e-6, so its rounding errors reached the Hessian’s
  sixth digit, and the ill-conditioned Hessian of a cure curve passed
  them on: on `bc` by group, against a Richardson Hessian, the standard
  errors of the seven curves and two cure curves were 2e-7 to 7e-6 off,
  and a cure curve’s were 1e-4 from flexsurvcure’s on a Mac with an
  Apple processor (where a long double is a double), 2e-6 here. Now they
  are 3e-9 to 6e-8 off, arithmetic like Apple’s (valgrind’s) moves them
  by less than 3e-8, and the 14 fits of `bc` take 6% longer.

### D76. Patient data from published Kaplan-Meier curves — Adopted **\[discuss\]**

- **What:** `pex_reconstruct_ipd(curve, at_risk, events)` rebuilds
  patient data (each person’s time and event) from the points read off a
  published Kaplan-Meier curve, the numbers at risk printed under it
  and, if published, the total number of events, with the algorithm of
  Guyot et al. (2012). Two attributes show how: `points` (the people at
  risk, events and people censored at each cleaned point, with the
  rebuilt Kaplan-Meier estimate) and `at_risk` (the published and
  rebuilt numbers at risk).
- **Why:** most trials publish only their Kaplan-Meier curves, and D75
  fits curves to patient data, which an analyst rarely has. Rebuilding
  the data with Guyot’s algorithm is the usual way round, and in base R
  it runs in the web version (the app page is a later batch).
- **How:** the counts are those of the authors’ R code (as survHE
  distributes it, `digitise()`), read line by line, computed in the same
  order of floating-point operations: with readings to three decimals,
  `n (1 - S)` is often an exact half (300 × 0.015 = 4.5), and the order
  decides how it rounds. The censored times are counted between the
  points with [`hist()`](https://rdrr.io/r/graphics/hist.html) itself,
  as the code does, so its fuzz applies. The points are first cleaned as
  the paper asks its users to do by hand: sorted, a reading above an
  earlier one lowered to it (with a warning), (0, 1) added, and a point
  added at each time with a number at risk, with the step’s survival
  there. `.pex_guyot_search()` runs the code’s search for the number
  censored, whose stop rule differs between the intervals and the total
  of events.
- **Guards:** a random search found five ways the code fails, each now
  tested with an example worked by hand: (1) after an exact half is
  rounded up, the next point at the same survival gets -1 event, which
  the code’s last step refuses: events are kept at 0 or more; (2) once
  the estimate reaches 0, or with the curve at 0 at a time with a number
  at risk, the code divides 0 by 0: no events after the estimate reaches
  0, and a first guess of no censoring; (3) an interval can end with
  fewer than 0 people at risk, which the next starts from: it is redone
  without censoring; (4) a total of events already passed by the events
  at the last time at risk makes the code raise the censoring for ever:
  no events or censoring after that time, the code’s own rule when the
  events before it pass the total; (5) a last interval of one point
  makes the code write 0 over the censoring of the point before it: no
  censoring in it; and with no point between 0 and the last time at
  risk, the code divides by 0 when it estimates the censoring rate: the
  rate is measured up to that time. A search that would repeat a count
  (none did in 30,000 random intervals) or that reaches 1,000 passes
  keeps the count nearest its target, the smaller at a tie.
- **Checks:** the cross-check compares the counts at every point and the
  patient data with the code, run in memory on the same points:
  identical on IPDfromKM’s digitization of the paper’s example (the
  Bonner trial, both arms, with no total and with totals of 120 and
  150), on `bc`’s curves digitized by group (with numbers at risk each
  year or at the start only, with and without the total: 11 identical,
  and the code stops with an error on the Poor group with yearly numbers
  and the total), and on 956 random curves on which the code finishes;
  on the 44 where it stops, PEx Easy rebuilds every person with no count
  below 0. The rebuilt Bonner data give the trial’s published results
  (survival at 1 to 3 years, medians, the hazard ratio of 0.72 against
  0.68) within the reconstruction errors Guyot et al. report with
  numbers at risk and a total of events (Table 4; the trial gives no
  total, for which their errors are larger), and data rebuilt from
  `bc`’s digitized curves give back `bc`’s curves, medians and hazard
  ratios within the same errors.
- **Speed:** a curve of 400 points with yearly numbers at risk for 5,000
  people takes about 0.1 s; a total of events far below what the curve
  allows (10 events among 5,000 people, with the number at the start
  only) makes the search climb slowly, and it stops at the pass limit
  after 3.5 to 5 s with a warning, where the code has no limit.
- **\[discuss\]** The code’s own assumptions are kept: people censored
  half way between two points, at the average rate of the earlier
  intervals after the last time at risk (which is why the Poor group’s
  Weibull scale rebuilt from `bc` is 1.06% off the fit to the data, more
  than the 1% the round-trip test allows: a test fix awaits your
  permission). Inputs that cannot be right are refused rather than
  clipped (survival above 1, with a hint to divide percentages by 100; a
  point at time 0 below 1). Rises are lowered, not removed as outliers.
  Later variants of the algorithm, such as IPDfromKM’s (Liu et
  al. 2021), are not implemented; agreeing exactly with the published
  code keeps the results checkable.
- **Answered (D143):** Guyot’s code is kept exactly; newer methods are
  postponed.

### D77. A page of the app to fit survival curves — Adopted **\[discuss\]**

- **What:** the Build step *6a. Fit survival curves*, shown for both
  model types after step 6, brings D75 and D76 to users who do not write
  R: the patient data come from a file (CSV or tab-separated) or are
  rebuilt from published Kaplan-Meier curves pasted as text (the points
  read with a digitizer and the numbers at risk, one per line); the page
  fits the chosen distributions, shows the table of fits and the
  Kaplan-Meier curves with the fitted curves to the model’s time
  horizon, and adds a curve’s parameters (with their correlations) to
  the model and, in one undoable step, its formula as the curve of a
  state (partitioned survival) or a transition probability (Markov).
- **Why:** every earlier step of PEx Easy works without code, and
  survival curves are the input most models get wrong; fitting outside
  the app and copying numbers by hand is where transcription errors
  creep in.
- **How:** the page calls
  [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md),
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  and
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  unchanged, so it gives exactly what the R functions give. The points
  and numbers at risk are pasted text, not a grid: a digitizer’s export
  or a spreadsheet’s columns paste as they are, separated by tabs,
  semicolons, commas or spaces, as the *Paste a matrix* dialog reads
  them (D65), with an optional header line. Numbers take a decimal point
  and no thousands separators, as everywhere in the app: “1,500” is
  refused rather than guessed. Files are read with R’s own reader
  (quoted text with commas inside it, a spreadsheet’s byte-order mark,
  removed by its bytes so in any locale; a line that is not UTF-8 is
  read as Latin-1), separated by tabs, semicolons or commas, whichever
  the first line has outside quotes, else by spaces. Blank lines are
  skipped. A time or event column whose values are numbers written with
  commas is refused when the fit starts, with its first such line, since
  R reads them as text and the fit would only say that the column must
  hold numbers; columns not used in the fit are left alone, so a quoted
  list such as “1,3” in another column does not stop the file.
- **Messages:** every refusal names the line at fault as the user sees
  it: the line of the pasted text (blank lines and a header counted), or
  the line of the file, which is also its row in a spreadsheet. The R
  functions’ own messages are reworded for the page: their name goes,
  their argument names become the boxes (“the points”, “the numbers at
  risk”, “the total number of events”), “row k” becomes that line, and
  the hint to divide percentages by 100 becomes the hint to tick
  *Percentages*. With *Percentages* ticked, readings above 100, and
  readings that are all 1 or less (proportions, not percentages), are
  refused.
- **Plots:** three groups give three panels in a row, for which R
  shrinks text to two thirds; panels in one row are tall enough for text
  at full size, which this plot, the trace and the survival curves of
  three strategies now keep (two rows of panels keep R’s sizes).
- **Safety:** nothing is guessed that could mislead without showing it:
  the unit of the times and the columns of the file have no default and
  the fit refuses until they are chosen, since a wrong unit rescales
  every curve; readings in percentages are divided by 100 only when the
  user says so. The distribution chosen at first is the one with the
  lowest AIC, and the page says that the choice rests on the fit to the
  Kaplan-Meier curve and the plausibility of the extrapolation, not on
  AIC alone (NICE DSU TSD 14).
- **Groups:** the groups of a file’s group column, or the rebuilt
  curves, can be chosen: one group gets its own curve, several one curve
  with a group effect on the location parameter (a shared shape), as
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits them; separate curves per arm come from fitting one group at a
  time under different names.
- **Clock:** the curves of a partitioned survival model use the time
  since the start; a Markov model’s formulas can use the time since
  entering the state instead (`time_in_state`, D54). A curve fitted with
  the time in the state is refused as a partitioned survival curve.
- **\[discuss\]** The data and the fits are not saved with the model,
  only the parameters and formulas added from them; saving the data
  would make models larger and is left with the VOI population (D56).
  The page shows no plots of the hazards yet, which help judge whether a
  curve’s shape can be carried beyond the data; they are the next
  addition. Decimal commas are refused rather than converted, so
  European spreadsheet exports need decimal points.
- **Answered (D143):** files also save page 6a’s data and fits, and the
  app notes when a file holds patient data; links leave the data out
  (later).
- **Built (11.41):** files saved by the app keep page 6a’s data (the
  file’s rows, its name and line numbers), the rebuilt curves, the
  choices and the pasted readings, in a part of the file, `app_session`,
  that R’s readers of models leave out and links never carry. Opening
  such a file puts them back and, if curves were fitted, fits them again
  with the saved choices (the same data and choices give the same fits).
  Saving and opening a file with patient data say so, and so does the
  page’s note. Opening a file without this part leaves the page as it
  is. **\[discuss\]:** whether the page needs a box to leave the data
  out of a saved file; the curve made from its parameters keeps only its
  boxes’ defaults (it is made again with *Make the curve*).

### D78. Hazard plots of fitted curves — Adopted **\[discuss\]**

- **What:** [`plot()`](https://rdrr.io/r/graphics/plot.default.html) of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  results takes `type`: `"survival"` (as before), `"hazard"` (the hazard
  of each fitted curve over time, with the data’s hazard) and
  `"cloglog"` (the Kaplan-Meier cumulative hazard of each group against
  time, both on log scales, as survival’s
  `plot.survfit(fun = "cloglog")`). Step 6a of the app chooses among
  them.
- **Why:** curves that follow the Kaplan-Meier curve equally well can
  have hazards of different shapes (falling for the log-logistic, rising
  for the Gompertz), and the shape carries on beyond the data: it
  decides the extrapolation. NICE DSU TSD 14 checks with log cumulative
  hazard plots whether the groups’ hazards are proportional and whether
  a Weibull curve suits the data; TSD 21 asks for the hazard over time,
  which a survival plot hides.
- **How:** the hazard of a curve is computed from the arguments of its
  survival formula for the group, evaluated as the engine evaluates
  them, so the plot shows the curve the model would use. Closed forms
  for the exponential, Weibull, Gompertz and log-logistic; for the
  lognormal, gamma and generalized gamma, exp(log f - log S) from R’s
  log densities and log upper tails and D75’s generalized gamma
  functions, so no 0/0 arises in the tails. Hazards are per unit of the
  data’s times (“Hazard per month”) and drawn from the first point after
  time 0, where some are infinite. The data’s hazard is the number of
  events divided by the time at risk, constant within intervals that
  hold equal numbers of events: with E events, max(1, min(10, floor(E /
  10))) intervals, the jth ending at event round(jE / k) and the last at
  the group’s last time, an event at an end belonging to the interval it
  ends. The vertical axis runs to twice the data’s largest hazard: a
  curve whose hazard rises higher (a Gompertz extrapolated over a
  lifetime) or is infinite at 0 (a shape below 1) leaves the top of the
  plot instead of flattening the data (an axis that took in every
  curve’s extrapolation was tried first and left the data of `bc` as a
  flat line). The log cumulative hazard plot is one panel with a line
  per group (palette order, the reference group first): parallel lines
  suggest that one curve with a group effect suits the groups (shifted
  up or down for proportional hazards, sideways for an accelerated
  failure time; the same for straight lines, a Weibull), lines that
  cross suggest separate curves.
- **\[discuss\]** The data’s hazard is piecewise constant rather than
  kernel smoothed (muhaz, bshazard): its numbers can be checked by hand
  and need no bandwidth, but its steps are coarse with few events; the
  rule of at least 10 events per interval and at most 10 intervals is a
  choice. The log cumulative hazard plot shows the data only, not the
  fitted curves, which would add a line per curve and group. The
  vertical axis at twice the data’s largest hazard is a choice too.
- **Answered (D143):** postponed.

### D79. A checklist of next steps — Adopted **\[discuss\]**

- **What:**
  [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
  lists what a model needs before its results are used: nine tasks, from
  naming the model to comparing its survival with observed data, each
  done, to do or to check, with what was found and the step of the app
  where it is done. The app’s Status panel lists the tasks left as *Next
  steps*, step 8 *Check* shows them all, and the report has a
  *Checklist* section.
- **Why:** the first step towards the guided mode of the original brief:
  a researcher new to economic models does not know when a model is
  complete, and an expert preparing a submission checks the same things
  by hand.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  finds errors and likely mistakes; the checklist adds what a sound
  model can still lack: a comparison, utilities, costs, the source and
  the uncertainty of each input, and a check of its survival against
  data. CHEERS 2022 asks a report to give every input’s value, range and
  reference with its uncertainty or distribution (Husereau et al. 2022),
  and NICE DSU TSD 14 asks for survival curves to be judged against the
  observed data.
- **How:** nine tasks in the order of the Build steps: name the model
  (1. Start); compare two or more strategies (4. Strategies); give the
  source of each parameter, in its description, and give uncertain
  parameters a distribution (5. Parameters); give each alive state a
  utility in each strategy, a missing one counting as 0, and add costs
  (7. Costs and utilities); fix the errors and review the warnings (8.
  Check); compare the survival with observed data (Results \> Survival),
  only for a partitioned survival model or one whose formulas use a
  survival helper. “To do” for what changes the results or their use;
  “check” for what may be intended: warnings, parameters fixed in the
  PSA (a list price is certain) and survival with no observed data to
  compare with. Tasks that do not apply are left out (the two on
  parameters when there are none). The Status panel leaves out the
  errors and warnings, which its badge counts. The checklist reads the
  model and its checks only; it runs nothing of its own when given the
  checks, as the app and the report do.
- **\[discuss\]** Which tasks belong: a price year, a perspective, the
  population and the source of each utility and cost are not part of the
  model yet. Whether “to do” tasks should hold back the report, and
  whether a parameter fixed in the PSA should be “to do”.
- **Answered (D143):** kept.

### D80. The changes between two versions of a model — Adopted **\[discuss\]**

- **What:** `pex_changes(old, new)` lists what `new` changes from `old`:
  the name, description and type, each setting, and each row added,
  removed or changed in every section (states to budget), with the old
  and the new value of each field. The app’s *Save and export* page
  lists what the current model changes from the model as it was opened,
  or from a saved file.
- **Why:** a model for a decision goes through versions: a company’s
  base case, the review group’s corrections, the committee’s preferred
  assumptions, a colleague’s edits. Reviewers list every change between
  versions, which with spreadsheets is done by eye; undo covers one
  session only. A list of changes is also a quality check: an edit made
  by mistake shows up before the results are used.
- **How:** both models are read as
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  reads them, so the same model entered in two ways (a blank strategy
  for every strategy, numbers as text) has no changes. Rows are matched
  by their key: the name of a state, strategy, cost category, parameter,
  calculation or table row (with its x); strategy, from and to of a
  transition; strategy and state of a curve; strategy, state and value
  of a state or entry value; scenario and input; the pair of parameters
  of a correlation, in either order; strategy, curve and time of an
  observed point; group and parameter; year and strategy of a budget
  row. A repeated key (an invalid model) is matched by its occurrence.
  Numbers are compared exactly, as saved files keep them, and shown with
  15 significant digits (17 when 15 would show two different numbers
  alike). Fields carry the names the app’s tables use (“Distribution
  (PSA)”, “Formula”).
- **\[discuss\]** Renamed rows show as removed and added (a rename
  cannot be told from a removal and an addition without the app’s
  history); the changes are not in the report. Exact comparison lists
  numbers that a spreadsheet or a JSON writer rounded to 15 significant
  digits (Excel keeps 15; `jsonlite::toJSON(digits = NA)` writes 15) as
  changes, shown with 17 digits so that the two values differ; comparing
  to 15 digits would hide them, and also a real difference in the 16th
  or 17th digit, which changes results only in their last digits. The
  app’s own files, links and grid keep numbers exactly, so they never
  cause such changes.
- **Answered (D143):** kept.

------------------------------------------------------------------------

## L. A standalone package

### D81. PExEasy: a standalone package that includes WARDEN — Adopted **\[discuss\]**

- **What:** the repository is the R package **PExEasy**, version
  0.0.0.9000. PEx Easy is the package; WARDEN’s code (its discrete event
  simulation engine, C++ files, datasets, articles and tests) is
  included, credited and exported unchanged, so that PEx Easy can use it
  and users keep every WARDEN function. Supersedes D03 (an app inside
  the WARDEN package) and settles D43’s question of where the site
  lives: `https://aaqibsh.github.io/PExEasy/`, without the upstream
  analytics tag.
- **Credit and licence:** WARDEN is GPL (\>= 3), which allows copying
  its code into another package on three conditions: the package has the
  same licence, the copyright and licence notices stay, and the changes
  are stated. Credit alone would not be enough. So PExEasy is GPL (\>=
  3); WARDEN’s author is an author and copyright holder in DESCRIPTION
  and its two contributors are contributors; `inst/COPYRIGHTS` lists the
  files that come from WARDEN and the one change made to them (the
  compiled code registers under the new package name);
  `citation("PExEasy")` cites WARDEN; the README, the website and
  [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md)
  credit it; WARDEN’s history is kept in `inst/NEWS-WARDEN.md`. Methods
  that PEx Easy reimplements from other work (Guyot’s algorithm, mgcv’s
  splines, heemod’s copula) are listed in `inst/COPYRIGHTS` too.
- **Maintainer:** a placeholder (`PEx Easy maintainer`, an `example.com`
  address) until the user gives the details; no personal details are in
  the repository.
- **Names:** the package is `PExEasy` (R is case-sensitive:
  [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy)); the app
  keeps its name, PEx Easy, and its functions keep theirs
  ([`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
  `pex_*()`). Exported R scripts call
  [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy), and scripts
  and reports name PEx Easy’s version. WARDEN’s own output keeps its
  name (“WARDEN Simulation Results”), because it is WARDEN’s engine.
- **Alternatives:** (1) importing WARDEN from CRAN: the cleanest credit,
  but every change PEx Easy needed in WARDEN would wait for a CRAN
  release, and CRAN’s WARDEN brings 72 packages with it; it remains the
  plan once both settle (the user’s answer: “we may later call WARDEN
  from outside”). (2) Leaving WARDEN’s engine out: PEx Easy uses only
  two of its functions today, but the user plans to bring WARDEN’s
  features into the app. (3) Keeping the name WARDEN: a fork published
  under another author’s package name confuses users and CRAN.
- **\[discuss\]** Before a CRAN release: CRAN may ask why a package on
  CRAN is copied rather than imported, and attaching both packages masks
  one with the other (the same functions). Asking WARDEN’s author (who
  may prefer importing, or a joint package) is the courteous step before
  publishing. The maintainer’s name and address are needed.
- **Revisit when:** WARDEN’s author is consulted, a CRAN release is
  planned, or the included WARDEN falls behind the published one.
- **Answered (D143):** the website is planned now and CRAN later; WARDEN
  stays copied and is corrected (A2a); one source, two builds (B2c); the
  maintainer is named before the web release and before any CRAN
  submission.
- **Changed by D145:** the website may go public without contributors’
  names for now; CRAN still needs a named maintainer.

### D82. Which WARDEN functions PEx Easy reuses — Adopted

- **Reused:**
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
  (beta and gamma quantiles from a mean and standard error) for the PSA.
  They are pure R, so the web version runs them too
  (`tools/build_pexeasy_web.R` copies them).
- **Not reused, with the reason:**
  - [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md),
    [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md),
    [`rdirichlet()`](https://pexeasy.ipen.page/reference/rdirichlet.md),
    [`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md),
    [`pick_psa()`](https://pexeasy.ipen.page/reference/pick_psa.md):
    they draw random numbers. PEx Easy’s PSA turns one set of seeded
    uniforms into every parameter by inverse CDFs, which is what makes
    the Gaussian copula of correlated parameters (D53) and the
    reproducibility from a seed work.
  - [`disc_cycle_v()`](https://pexeasy.ipen.page/reference/disc_cycle_v.md),
    [`disc_instant_v()`](https://pexeasy.ipen.page/reference/disc_instant_v.md),
    [`disc_ongoing_v()`](https://pexeasy.ipen.page/reference/disc_ongoing_v.md):
    compiled (C++) code, which the web version cannot run (webR runs R
    compiled to WebAssembly, not packages’ C++ code unless they are
    built for it). PEx Easy discounts by exact time in base R (D09),
    checked against WARDEN’s engine run as a cohort (exact).
  - [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md),
    [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md),
    `summary_results_*()`: they read the results of
    [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md). PEx
    Easy’s versions read its own results and add the efficiency
    frontier, the population and the per-strategy analyses; they are
    checked against BCEA and dampack.
  - [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md),
    `qcond_*()`,
    [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and
    the event queue: discrete event simulation only.
  - [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md):
    it takes one time at a time (`if (time_on_tx <= start)`), while PEx
    Easy evaluates a formula for all runs and cycles at once. A
    vectorized form for formulas is a candidate for 8.5.
  - The conversion helpers
    ([`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
    …
    [`apply_or()`](https://pexeasy.ipen.page/reference/pex_conversions.md))
    and the survival helpers (`surv_*()`, `tp_*()`) are PEx Easy’s own,
    written for its formulas (vectorized, argument checks with plain
    messages).
- **Revisit when:** WARDEN gains vectorized pure-R versions of these, or
  PEx Easy gets a discrete event front end (then WARDEN’s engine is the
  natural back end).
- **Answered (D143):** copying and changing code with credit is allowed
  where the licenses allow it (A2a); PEx Easy keeps its own code for
  other packages’ methods (B2b).

### D83. Analysis settings saved with the model — Adopted **\[discuss\]**

- **Decision:** the choices made on the analysis pages are a section of
  the model, `analysis_settings`
  ([`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)):
  the number of PSA samples and the seed, the highest willingness to pay
  of the curves, the parameter, strategy and range of the threshold
  analysis, the parameters, ranges and grid of the two-way analysis, the
  people, years and discount rate of the population for the value of
  information, and the cost categories of the budget impact. Files and
  links save them, *Open* brings them back,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  lists them and the R script writes them and runs its commented
  analyses with them. Like the budget table, they change no result.
- **Why:** a model built over several visits should come back as it was
  left, analyses included; a choice that is not saved has to be made
  again at each visit, and may be made differently.
- **Rules:**
  - A blank box is a missing value (`NA`) and means what it means in the
    app: a random seed, the DSA range, values per person, the model’s
    discount rate for costs. JSON writes it as `null`, which now also
    reads back as a missing value for the number settings (a blank
    horizon or discount rate came back as the default before), so
    unfinished models open as they were saved.
  - The R functions keep their arguments and defaults: the saved choices
    set the app’s boxes and the R script’s arguments, never a function’s
    defaults behind the user’s back.
  - Undo and redo step through edits of the model and leave the analysis
    settings as they are.
  - A saved name that is no longer in the model (a removed parameter,
    strategy or cost category) is not shown and stays saved until
    another is chosen; renaming a parameter, strategy or cost category
    renames it in the analysis settings.
  - In the app, the model and its analysis settings are kept apart, so
    that choosing the number of PSA samples reruns nothing; they are put
    together to save, share, compare or export.
- **Left out:** what is displayed (the strategy of a trace or plot, the
  outcome of the tornado), which are views of results rather than
  inputs; results (the PSA is seeded, so the same settings give the same
  results); the fit page’s data file (patient data stay on the user’s
  computer) and its pasted curve readings (only the fitted curves added
  to the model are part of it).
- **Also adopted:** a *Save* button in the navigation bar, next to Undo
  and Redo, that saves the same file as *Save and export*; while the
  model has changes since it was opened or last saved, the button is
  marked and the browser asks before the page is closed or reloaded, and
  opening another model asks first only then (before, it asked after any
  edit, even once saved).
- **\[discuss\]:** whether some display choices should be saved too (a
  user who always looks at the same strategy); whether the welcome of
  the guided view (8.4) should offer to open the last file.
- **Answered (D143):** display choices are saved in files; the app
  offers to open the last model, with a way to clear it at the end of a
  session (later).
- **Done (5.1 item 13, A1):** the PSA tab’s scenario and the number of
  runs and the numbers of patients of a simulation’s repeated runs are
  analysis settings too (`psa_scenario`, `replicate_runs`,
  `replicate_patients`): files, links, the R script (the scenario in its
  PSA line), the list of changes and the app keep them, and opening a
  model shows them again. A saved scenario that the model no longer has
  is not shown and is kept until another is chosen, as for the other
  names; numbers of patients that cannot be read are not stored, and the
  run says why. The other choices kept for the session (the
  calibration’s method, the *Value of a study* card’s choices, the
  study’s costs and the standard-error boxes) come with the files that
  keep everything (PLAN.md 5.3, step 11).
- **Built (11.41):** files saved by the app also keep the display
  choices and the choices kept for the session (`.pex_session_inputs`:
  the strategy or outcome each table, plot and analysis shows, the
  calibration’s method, the *Value of a study* card’s boxes, the
  standard errors of the value of information) in their `app_session`
  part, put back once the opened model’s lists have their choices.
- **Built (11.42):** the browser keeps the model being worked on
  (`localStorage`, the saved file without page 6a’s part), two seconds
  after the last change once the user has changed or opened a model; the
  copy of the last visit is offered on the *Start* page and not replaced
  until the offer is answered; *Forget the copy in this browser* (Save
  card) removes it and keeps none for the rest of the visit.
  **\[discuss\]** The desktop app takes a new port, so a new origin,
  each time R starts it, and the copy lasts only within a run: a fixed
  port in
  [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
  or a copy in R’s user folder (never for a deployed app, whose users
  share the folder), would keep it between runs.

### D84. Methods file in fixed sentences and equations — Adopted **\[discuss\]**

- **Decision:**
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  writes the methods of a model and of the sensitivity analyses run on
  it, by fixed rules: a sentence template for each fact and an equation
  for each calculation, chosen by the model’s settings and filled in
  with its values, as Markdown with LaTeX equations or as a web page.
  The app downloads both from *Save and export*.
- **Why:** the user asked for the key points of the methodology,
  “formulaic, exactly what was done in that model”, without generative
  AI. Every statement can then be traced to the model, and the same
  model always gives the same text.
- **Rules:** only what the model and the analyses determine is stated;
  what a model does not record (decision problem, perspective,
  population and setting, price year, reasons for the choices) is left
  to the authors, pointing to CHEERS 2022 (Husereau et al. 2022);
  equations appear only when they apply (the chosen correction and
  discount timing, one-off values, tunnels, partitioned survival);
  references only for the methods used.
- **Left out:** the results of the sensitivity analyses (they are in the
  report, which keeps its form); a Word file (it needs a zip program or
  a package; pandoc turns the Markdown into one, with native equations).
- **Settled while building it:**
  - A model keeps a parameter’s source in its description (the
    checklist, D79, asks for it there), so the parameters table has no
    source column.
  - Numbers are written as the report writes them (a month is 0.08333333
    years), and the analyses follow the report’s order.
  - Markdown: every character of plain text that could start markup is
    escaped with a backslash, a line may not start a block (a list, a
    heading underline), formulas are code spans with a longer fence when
    they hold a backtick, and `|` is escaped in table cells, formulas
    included, as pandoc and GitHub need.
  - Symbols outside ASCII are written as `\u` escapes in the R code: R
    CMD check asks for it, and a raw `×` became `<U+00D7>` when the
    package was loaded in the C locale.
  - The report shares its code for the checks of the analyses (which
    name the calling function), the thresholds of the curves, the
    results tables, the cycle length, the states table, the uncertainty
    of a parameter, the formula tables and the reasons a budget impact
    cannot be computed. Its output is unchanged: the reports of the five
    example models with every analysis are identical to those of the
    previous version but for the date.
  - The text follows what was computed, not only what was asked for: a
    PSA of one strategy is described up to its sampling (the report
    shows no curves or values of information for it), the groups table
    lists the groups as the EVPPI uses them, and the engine’s own rules
    are stated where they decide a number (ties go to the strategy
    listed first, an ICER only for costs and QALYs of the same sign, the
    EVPPI regression’s rules for few distinct values, a rounded time
    horizon in a scenario).
- **\[discuss\]:** whether the report should also carry the methods
  text; whether a later version should map the text to the CHEERS 2022
  items.
- **Answered (D143):** the methods text in the report and its mapping to
  CHEERS 2022 are postponed.
- **Done (5.1 item 10, A1):** in a table, a formula that holds `|` is
  written as escaped text in `<code>`, which GitHub and pandoc both show
  without a stray backslash; other formulas stay code spans.

### D85. One app, two views: expert (the master) and guided — Adopted **\[discuss\]**

- **Decision:** the app keeps one user interface and one server. The
  view is a class on the page that the browser sets. Guided-only notes
  (plain-language text on each step and page) and expert-only options (a
  short list, hidden in the guided view) are marked in the one
  interface; the server never learns the view.
- **Why:** the user asked for an expert view as the master and a guided
  view adapted from it, on a common base that is easy to maintain, so
  that checking one view checks both. With one server and no view input,
  every behavior is in both views; the guided view only adds text and
  hides options, so the tests of the server cover both and the
  differences are few enough to check by rules.
- **Rules:** a guided-only note holds no input and no button; an
  expert-only option is hidden by the page’s style, never removed (its
  inputs keep their values and work as in the expert view); the guided
  view sets no value and changes no default; when a model uses an
  expert-only option, the Status panel of the guided view says so.
- **Expert-only:** discounting from the end of the cycle (a convention;
  the default is the usual one); correlations between parameters and
  *Paste a matrix* (they come from a regression’s covariance matrix);
  expected loss and the values of information, with the groups of
  parameters (they inform decisions about further research, after the
  standard results of the PSA); the R script (for R users).
- **Kept in both views:** everything else, including the time spent in a
  state, lookup tables, fitting survival curves, the two-way and
  threshold analyses, scenarios, the convergence of the PSA, the budget
  impact and observed survival, so that the views stay close.
- **Choosing the view:** a switch in the menu bar; on the first visit, a
  welcome dialog asks which view. The choice is kept in a cookie, which
  belongs to a host and not a port, so the desktop app, which takes a
  new port at each start, remembers it too.
- **\[discuss\]:** the list of expert-only options (the HIV example
  discounts from the end of each cycle, as the published model does, so
  in the guided view its first screen names that option: `progress.md`
  5.1 item 11 proposes showing the timing in both views); whether the
  welcome dialog should let a visitor close it without choosing;
  referenced definitions behind “i” buttons in the guided notes
  (post-v1, as the user asked).
- **Answered (D143):** the welcome can be closed without choosing
  (later); the timing shown in both views comes with test change 11
  (A1); the ‘i’ buttons stay after version 1.
- **Built (11.40):** a close button, Escape and a click beside the
  dialog close it; the page keeps the expert view and saves no choice,
  so the next visit asks again. **\[discuss\]** whether closing should
  save the expert view instead.
- **Done (5.1 items 11, 20 and 45, A1):** the timing of discounting is
  shown in both views, and the guided view has notes for the *Subgroups*
  tab and for a decision tree’s steps 3, 6 and 7.

------------------------------------------------------------------------

### D88. The app’s coverage of the package — Adopted **\[discuss\]**

- **Decision:** the app covers every task of PEx Easy’s R functions
  except these, each with its reason in the guide’s section *The app and
  R*: fitted flexsurv models (R objects, which a web page cannot
  receive; step 6a fits the same distributions), the model of one
  scenario for its PSA (probabilistic scenarios are planned),
  simulations in the web version (deferred, D86), WARDEN’s constrained
  engine, code statements and Sobol points (D86, phase 3), WARDEN’s
  lower-level functions (for programmers; the R script of a simulation
  can use them) and the [`print()`](https://rdrr.io/r/base/print.html)
  and [`summary()`](https://rdrr.io/r/base/summary.html) methods. The
  one task without any route in the app, taking out the PSA’s samples,
  is now *Download samples (.csv)* on the PSA tab: the table of
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) of a
  PSA, a row per sample with the parameters and each strategy’s
  discounted costs, QALYs and life years.
- **Why:** the user asked for most or all of the package’s features in
  the app, with a reason for each one left out (third request, 8.5). The
  reasons sit in the guide, where users look for what the app does; the
  samples are what analysts take into other software to check or plot a
  PSA.
- **\[discuss\]:** (1) the samples table holds discounted results only
  (the undiscounted ones stay in the R object); (2) results by cycle and
  the tables of the one-way, scenario and subgroup analyses are not
  downloaded separately: they are in the report and can be copied from
  the page; (3) a probabilistic scenario stays on the roadmap.
- **Answered (D143):** kept.

## M. Patient-level simulations

### D86. WARDEN’s simulations in the app, as a third model type — Adopted **\[discuss\]**

- **Decision:** discrete event simulations are a third model type
  (`type = "des"`), built from tables (items, events, reactions,
  outcomes) next to the shared sections (strategies, parameters,
  calculations, scenarios), translated statement by statement into
  WARDEN’s inputs and run by WARDEN’s
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md),
  unchanged: on the desktop the copy included in PExEasy, in the web
  version WARDEN’s WebAssembly build. Phases: (1) the type end to end on
  example_ssd; (2) the vignettes that need cycle outcomes, random
  streams, patient data and timed outputs; (3) the expert view’s code
  statements and functions, shared resources, workbook tables, Sobol
  points; (4) heemod’s one-way analysis and subgroups, hesim’s
  individual-level models. `progress.md` section 9 lists the 13
  vignettes with their phase.
- **Why:** the user asked for WARDEN’s other features, all its vignettes
  included, and earlier asked to reuse WARDEN’s functions where they
  fit, for easier and more acceptable validation. One engine, WARDEN’s
  own, gives the vignettes’ exact results when the tables keep their
  statements in order, because the order decides each patient’s random
  numbers.
- **Web version:** WARDEN 2.0.6 from repo.r-wasm.org gives the desktop’s
  results to 10 decimals in webR. Shinylive downloads every package it
  bundles before the app starts, so WARDEN and its imports (about 83 MB)
  go into a folder of the site that Shinylive does not know about, and
  the app installs them with `webr::install()` when a simulation first
  runs (23 seconds from a local server in the check). Cohort models
  download nothing more.
- **Formulas:** WARDEN evaluates statements in its own environments,
  whose parents reach PExEasy’s namespace and the global environment, so
  every formula is checked before a run: each function on a list for
  simulations, each name the model’s or a built-in one (`strategy`,
  `time`, `previous_time`, `patient`, `patients`, `run`, which become
  WARDEN’s `arm`, `curtime`, `prevtime`, `i`, `npats`, `simulation`). No
  `function`, `::`, `$` or `[[` in phase 1
  ([`unlist()`](https://rdrr.io/r/base/unlist.html) reads a list since
  10.48, and `[[` is D130’s \[discuss\] (1)).
- **Runs:** the base case, each one-way run and each scenario are one
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) each
  with the model’s seed, so they simulate the same patients (WARDEN
  reseeds every run alike); the PSA is one
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) with one
  simulation per sample, so each sample has its own patients, as in
  WARDEN. PEx Easy draws the PSA samples (seeded, with correlations), so
  the PSA’s results and the EVPPI work as for cohort models.
- **Observed:** WARDEN seeds a patient with
  `seed * (simulation * 1007 + patient * 53)` (and with 349 for the
  events), so seeds repeat across simulations: patient 20 of simulation
  1 and patient 1 of simulation 2 get the same random numbers for their
  patient items. PEx Easy keeps WARDEN’s seeding unchanged, so its PSA
  is WARDEN’s.
- **Phase 1a, as built (R):** `R/pex_des_f.R`. WARDEN leaves a missing
  outcome out of its totals and a patient with no event out of its means
  without a word, so the translation adds two checks to the code: every
  outcome a number after the start and after each event, and an event
  with a finite time for every patient. Start rows cannot use `time` or
  [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md)
  (WARDEN has no events yet) but see the events scheduled above them.
  Reserved names are WARDEN’s and the functions only simulations have
  (stats, flexsurv, WARDEN); base functions such as `c` stay usable as
  names. Results add the Monte Carlo standard errors from the patients’
  totals (paired for differences). Analyses that need the cohort’s
  cycles, and threshold and two-way analyses (many runs), stop with a
  message. The R script of a simulation is a WARDEN script that gives
  the same base case. After the code review: a start row sees only the
  events scheduled above it for every strategy it is for; `Inf` is
  allowed; an `end` row’s condition is tested where the row is, the
  simulation ending after the event’s other rows; the app refuses
  simulations until it has their pages. The app and the web engine are
  phase 1b.
- **Web engine deferred (2026-12-12):** the user asked to build the
  simulations “as comfortable” first and to explore later how to keep
  them web-based, the final aim. Phase 1b gives the desktop app its
  simulation pages; the web version offers no simulation and refuses to
  open one, with a message, until its engine is chosen.
- **Phase 1b, as built (desktop app):** `R/pex_app_f.R`,
  `R/pex_app_grid_f.R`, `R/pex_app_guided_f.R`, `pex-grid.js`. A
  simulation runs only on *Run simulation* (or when an analysis or a
  download needs it); `sim_res()` keeps the run with
  `.pex_des_run_inputs()`, the model without the sections and settings
  that change no simulated patient (also what only the analyses use:
  scenarios, correlations, distributions and DSA ranges), and
  `base_run()` makes the results from it while those are identical, so
  the threshold, currency and comparator change the results without a
  run and undo restores them. Its warnings and errors join the checks
  while it is current. Each analysis of a simulation first makes the
  base case current, which times a run, and asks before one estimated at
  more than 120 seconds. Renames: an event in
  [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md)/[`has_event()`](https://pexeasy.ipen.page/reference/has_event.md)
  and a strategy compared with `strategy` are renamed in R’s parse data
  (`.pex_rename_tokens()`), keeping quotes and formatting; a rename
  reaches the formulas only when it is clean, as for parameters (D27).
  Selects show labels for stored values, and a row of choices only
  counts when a choice marked `counts` differs from a new row’s
  (`initial` sets a new row’s choice), so an *End the simulation* row is
  kept. Found in the browser: the reactions grid needs about 1,000
  pixels, so it scrolls on small screens (the action and level choices
  are wider). The step on screen when a change of type hides it gives
  way to the step in its place (`type_pages`).
- **Phase 2a/2b (2026-12-12):** WARDEN’s articles example_markov and
  inputs_selector need no new feature and become the examples
  `warden_markov` (its event `cycle` named `annual`, a reserved name;
  the article’s double count of the first cycle and the comparator
  paying `cost_int` kept, so the numbers are the article’s) and
  `warden_inputs`. example_ssd_stream needs random streams: an item
  whose whole formula is `random_stream(n)` (patient or
  patient-and-strategy level), the formula functions `draw_n(s)` and
  `random_n(s)` (translated to `s$draw_n()` and `s$random_n`, as
  formulas forbid `$`) and the action `set_random_n`
  (`s$random_n <- formula`) for luck adjustments; a stream’s name is
  used nowhere else, so a formula cannot replace it or count it. Example
  `warden_ssd_stream`. All three are identical to the articles’ code,
  one-way runs and scenarios included (cross-check, tests).
- **Phase 2c (2026-12-12):** WARDEN’s article example_eBC is the example
  `warden_ebc`. Its first events differ by strategy (the comparator’s
  times have a hazard ratio, only the intervention has the added
  treatment), and its later start rows, for both strategies, use the
  times each strategy’s rows scheduled (`idfs`, `ttot.early`): a start
  row for every strategy may now use an event that the rows above
  schedule for each strategy (before, only events scheduled in rows for
  every strategy). The article’s `if` blocks are rows with conditions,
  in its order; its other_inp `os.early` and `os.mbc` are items that
  start at Inf, the value WARDEN gives one never assigned; its event
  `2ndline_mbc` is `second_line_mbc`, as names start with a letter; its
  utility’s last `else if` is an `else` (the same with flags of 0 or 1).
  Kept, so the numbers are the article’s: each reaction computes the
  utility and cost from the flags before it changes them, the utility
  off treatment evaluates to 1 (`util.idfs.offtx` is unused, which
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about), and the times after a recurrence add the disease-free
  time to the time of the recurrence, which already includes it.
  Identical to the article’s code with its 2,000 patients (cross-check,
  tests).
- **Phase 2d (2026-12-13):** WARDEN’s article example_avoiding_cycles is
  the examples `warden_cycles` and `warden_no_cycles`. The second needs:
  outcomes counted per cycle (accrual `"cycle"`, costs and QALYs, as
  WARDEN’s cycle lists), with the cycles in items named as WARDEN names
  them (`<outcome>_cycle_l`, `_cycle_starttime`, `_max_cycles`; missing:
  a year, from 0, no limit; checked before the run when a number, and by
  the code written for WARDEN otherwise), rather than new columns of the
  outcomes (an existing test fixes their columns, and items let the
  cycles differ by patient);
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) in
  formulas, whose formulas of time use the name `at` (now reserved),
  translated to WARDEN’s `function(.time)` and `.time` from a checked
  formula, so formulas still define no functions; `next_event_time()`
  (WARDEN’s `next_event()$time`, in reactions); the built-in names
  `discount_costs` and `discount_effects`. WARDEN counts the cycles that
  start in each interval between events, from the first event, plus one
  at an event that falls on a cycle’s start with nothing after it (death
  exactly then), and discounts the j-th cycle of an interval from t1 as
  at t1 + jL; PEx Easy passes this through and states it in the methods
  file. Both identical to the article’s code with its 5,000 patients
  (cross-check, tests). **\[discuss\]** (6): the name `at` for the time
  inside those two functions (WARDEN’s is `.time`, which PEx Easy’s
  names cannot start with).
- **Phase 2e (2026-12-13):** WARDEN’s article example_ipd is the example
  `warden_ipd`. It needs a new model section, `patient_data` (patient,
  variable, value; numbers only), added last so the sections’ existing
  order is unchanged: values for each simulated patient, read with
  `patient_value("variable")` in patient-level items and reactions (not
  run items), translated to `patient_data[["variable"]][i]` with the
  data as a list in WARDEN’s inputs of each run (`patient_data` is now
  reserved). Checked: every variable has one value for each patient from
  1 to the last, the same patients for every variable, at least as many
  as the simulation’s. A cohort model keeps it unused, as it keeps
  items. Also [`paste0()`](https://rdrr.io/r/base/paste.html) (for
  WARDEN’s seeds from the patient and the run) and `NA` (WARDEN stops on
  an event time that is NA, and the outcomes are checked after each
  event). The article draws the sex and age without a seed, so the
  example draws them once with a fixed seed (age to 0.1 years) and
  leaves the session’s random numbers as they were; the report shows a
  summary per variable, not the rows. Identical to the article’s code
  with its 500 patients (cross-check, tests). The app’s grid is folded
  on the items page in both views, as the expert-only options are a
  fixed list. The article’s choices stay as written and are noted in the
  description (flags read before they change; an adverse-event rate of
  about 1.05 a year, as
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) takes
  a log rate; `beta_tx = 1.2` lengthens the redrawn Weibull time). The
  app’s formula reference called `beta_tx` a hazard ratio; for “weibull”
  and “llogis” it multiplies the scale, which the reference now says.
- **Phase 2f (2026-12-13):** WARDEN’s article example_uncertainty is the
  example `warden_uncertainty`: the early breast cancer model, whose
  utilities, costs and coefficients are run items that draw their own
  values when the new built-in name `psa` is `TRUE` (WARDEN’s
  `psa_bool`: `TRUE` in a PSA’s runs only), with `mvrnorm()` (MASS’s,
  now allowed in simulation formulas and reserved),
  [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)
  and [`rnorm()`](https://rdrr.io/r/stats/Normal.html), in the article’s
  order, so the PSA draws the article’s numbers; the model has no
  parameters. `coef16_psa` is drawn but used nowhere, as in the article.
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  repeats the base case `n` times for each number of patients (WARDEN’s
  `n_sim` with `psa_bool = FALSE`): runs are seeded as PSA samples are,
  so run 1 is the base case. Terminology: the article calls the spread
  between these runs structural uncertainty; according to PubMed, Briggs
  et al. 2012 (ISPOR-SMDM Task Force-6,
  <https://doi.org/10.1016/j.jval.2012.04.014>) call it stochastic
  (first-order) uncertainty, apart from parameter uncertainty,
  heterogeneity and structural uncertainty (about the model’s
  structure); PEx Easy calls it the Monte Carlo error. WARDEN’s
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) gives
  every strategy a probability of 0 at a threshold where any sample’s
  largest net benefit is not positive (its `sum(best == strategy)` is
  `NA` there, then set to 0);
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) counts
  the samples in which each strategy is best at every threshold, so the
  two agree only where every sample’s largest net benefit is positive
  (cross-check, tests). Identical to the article’s code with its 1,000
  patients: base case, 20 runs of 50 to 1,000 patients, the PSA,
  acceptability curves and EVPI.
- **Phase 2f, repeated runs in the app and the documents (2026-12-13):**
  [`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  spreads each group’s runs across it in the order of the runs (a plot
  draws no random numbers, so it is the same each time), with the mean,
  the mean plus and minus one SD and the CV taken from
  [`summary()`](https://rdrr.io/r/base/summary.html), so the plot and
  the table agree. The app’s card *Repeated runs* is on the Results page
  in both views, after *Simulated patients*; its time estimate scales
  the base case’s time by the patients simulated, and “1,000” is refused
  rather than read as one number or two. Its choices last for the
  session: saving them with the analysis settings would change an
  existing test’s list of names (`progress.md` 5.1 item 13, awaiting
  permission).
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take the runs as a last argument `replicate`, refused when run on
  another version of the model; the report shows the table and each
  strategy’s ICER plot (the cost with one strategy), the methods a
  section with the equation of the coefficient of variation and Briggs
  et al. (2012).
- **Phase 2g, what each event changes (2026-12-13):** WARDEN’s
  [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
  is not called: it reads code, so PEx Easy would first translate its
  rows and then read back the translation’s own statements
  (`curtime <- Inf` for an end, the flag of a conditional end), with
  rows for one strategy merged into conditional ones, without the start
  (WARDEN keeps it in
  [`add_tte()`](https://pexeasy.ipen.page/reference/add_tte.md)) or
  removals
  ([`remove_event()`](https://pexeasy.ipen.page/reference/remove_event.md)
  is not read), and it stops on a statement that defines a function,
  such as the `function(.time)` the translation of
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
  writes.
  [`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
  reads the rows instead, in WARDEN’s columns plus the strategy, the
  action and the condition; the cross-check runs WARDEN’s function on
  the translation of its nine examples and finds the same rows. The
  event diagram shares the state diagram’s drawing (rows of five, arcs
  over a row, loops, two-way pairs), whose output is unchanged; the
  start’s box reads *At the start*, as in the reactions grid, because an
  event may be named Start (warden_ipd). Arcs that reach above or below
  the rows now widen the image instead of being cut off. One diagram
  serves every strategy unless a reaction is for one strategy.
- **Phase 2h, a simulation’s results over time (2026-12-13):** WARDEN’s
  timed outputs (`run_sim(timed_freq = )`) are not used. They agree with
  the patient-level data on the nine examples, where every patient has
  an event at time 0, but `compute_outputs_timseq()` adds each time
  step’s pieces in the order in which the steps first appear in the data
  and fills its vector by position: when no patient has an event at time
  0, every running total moves one step earlier, and when only the first
  patient starts later, the intermediate totals are wrong. PEx Easy
  works out each year’s results from WARDEN’s patient-level data
  instead, sharing WARDEN’s value of each time between events among the
  years it covers (by discounted time, or by WARDEN’s discounted
  cycles), so the years add up to the totals. A year counts what happens
  from its start up to its end: an event at exactly time k counts in
  year k + 1, so a value charged at the start of every year counts once
  in each year; WARDEN’s timed outputs count such an event by time k,
  and the cross-check allows for it. Survival is the share of patients
  whose simulation has not ended, as life years are counted until then.
  Opening the analyses to simulations waits for the user’s permission to
  change an existing test (`progress.md` 5.1 item 16).
- **Phase 2i, several cores on the desktop (2026-12-13):** `cores` runs
  a simulation’s PSA samples or repeated runs with WARDEN’s
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md),
  which seeds each run by its number exactly as
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) does, so
  the results do not depend on the number of cores. One-way analyses and
  scenarios stay on one core (WARDEN runs its sensitivities one after
  another). The cores available come from
  `future::nbrOfWorkers(future::multisession)` rather than the
  deprecated
  [`future::availableCores()`](https://parallelly.futureverse.org/reference/availableCores.html)
  or a new dependency on parallelly. PEx Easy restores the future plan
  and every option a WARDEN call changes (also
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)‘s
  progress-bar handler, which every simulation left in the session until
  now). A failing parallel run loses WARDEN’s messages on where it
  stopped, so the error suggests one core. The number of cores belongs
  to the computer, not to the model, so it is not saved with the model
  or its analysis settings; the web version has one. Each core’s R
  session loads the installed PExEasy, so several cores need the session
  to run that copy too
  ([`library(PExEasy)`](https://github.com/aaqibsh/PExEasy)): under
  `devtools::load_all()` the cores would run the installed code, not the
  source, and lose the internal functions that `load_all()` attaches
  (found in testing). From 2026-12-22 (11.16), SIGPIPE is ignored from
  the start of such a run to the end of the plan’s restore, which stops
  the cores’ R sessions (`src/pex_signals.cpp`, PEx Easy’s own). On a
  Mac, once R has caught its own error for a SIGPIPE, the signal stays
  blocked on R’s thread, and the next goes to another thread, such as
  later’s timer, where R’s handler crashes R (the macOS checks on
  GitHub); ignored, a failed write to a core is an error that future
  handles. Confirmed by 78bb7b0’s macOS job: every test ran without a
  crash, a second run counted no SIGPIPE, and the writes to stopped
  cores failed as such errors. Changed (2026-12-22, 11.16): future
  1.83.0 starts the plan’s R sessions to count them, one per core (4
  sessions in 1.1 s here), when the app opens and at each run, so the
  count comes from parallelly’s
  `availableCores(constraints = "connections-16")`, the default of
  future’s multisession plan, which starts none (0.1 s). parallelly (\>=
  1.45.0), installed with future, is in Imports: the user’s answer of 22
  December 2026, “Do all the things for release except big checks”, to
  the question that asked for it.
- **Phase 2j, patients drawn from the patient data (2026-12-13):** the
  settings `patient_rows` (in order, the default; with or without
  replacement) and `patient_weight` (equal weights or a variable of the
  patient data) draw the simulated patients from the patient data with
  WARDEN’s
  [`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md),
  so that a simulation can follow more patients than a trial had, each
  standing for a weighted share of a population. The draw is the last
  statement of the run’s common inputs, where WARDEN has seeded the run
  by its number, rather than once before
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md): one-way
  analyses and scenarios then draw the base case’s patients and each PSA
  sample and repeated run its own, as each already simulates its own
  patients, the run’s items keep the numbers they draw, and the draws do
  not depend on the number of cores. A model that takes the rows in
  order gets no new statement, so its results and script do not change.
  The two inputs are on the items page’s patient data panel in both
  views.
- **Phase 4a, heemod’s one-way analysis vignette (2026-12-13):** a check
  only, with no change to the package. heemod’s vignette “Deterministic
  Sensitivity Analysis”, run unchanged, and the same model in PEx Easy
  agree exactly in the base case, in each one-way run and with each
  discount rate. The discount rate is one of the model’s parameters in
  heemod but a setting in PEx Easy, whose one-way analysis varies
  parameters, so its two values are scenarios.
- **\[discuss\]:** (1) installing WARDEN at the first simulation (about
  83 MB once per visit) rather than a smaller engine written for the
  browser (it would need its own validation) or simulations on the
  desktop only (deferred by the user, above);
  2.  tables of formulas in both views, with code statements and
      functions only in the expert view (phase 3), still checked; no
      mode that runs any R code, because a shared model file or link
      would then run code on the recipient’s computer; (3) the built-in
      names follow PEx Easy’s words (`strategy`, `time`, `patient`)
      rather than WARDEN’s (`arm`, `curtime`, `i`), and the R script
      uses WARDEN’s; (4) Sobol points (example_ssd_sobol) need
      randtoolbox, a new dependency, or a generator of our own: to ask
      before phase 3. (5) checked with WARDEN: a random stream made for
      each patient is shared by the strategies, which draw from it in
      turn, and one made for each patient in each strategy holds other
      numbers in each strategy, so a stream never gives the strategies
      common random numbers (they come from values drawn at the patient
      level); PEx Easy keeps WARDEN’s behavior and documents it, rather
      than giving each strategy a copy of the patient’s streams, which
      would change the articles’ results. (6) WARDEN’s timed outputs
      (above): report their misalignment to WARDEN’s author?
- **Answered (D143):** (1) the web builds, checks and saves simulation
  models before the website’s launch, and runs them after A2’s
  corrections, from a browser build of the corrected engine with a timed
  trial run (B1, B2c); (2) to (5) kept; (6) reported to WARDEN’s author
  (A3).
- **Changed by D146:** the web version builds, checks and saves
  simulations; *Run simulation* gives the model file, an R script and
  the steps to run them in R on the user’s computer. The refusal stays
  only in `.pex_warden()`, as a safety net.

### D87. Subgroups, each run as its own cohort and pooled by weights — Adopted **\[discuss\]**

- **Decision:** two model sections, `subgroups` (name, description,
  weight) and `subgroup_values` (subgroup, input, value), and
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md),
  which runs the base case and each subgroup as a model of its own and
  gives the population’s results as the subgroups’ weighted means per
  person.
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  writes both sections from a table with a row per subgroup, as heemod’s
  `update(model, newdata)` takes one.
- **Why:** results for subgroups and for the population they make up are
  common in HTA, and a cohort model run at the population’s average
  characteristics does not give the population’s results when the
  outcomes are not linear in them (Zaric 2003,
  [doi:10.1177/0272989X03256883](https://doi.org/10.1177/0272989X03256883);
  Groot Koerkamp et al. 2010,
  [doi:10.1177/0272989X09342277](https://doi.org/10.1177/0272989X09342277)).
  heemod’s vignette “Heterogeneity & demographic analysis” is the phase
  4 item of D86, and the cross-check compares it.
- **Rules:** a subgroup changes parameters (a number) and calculations
  (a formula, in which the calculation’s own name stands for its
  base-case formula), as a scenario does, but not settings, which the
  subgroups share so that their results can be pooled. Weights are any
  numbers of at least 0, scaled to add up to 1, or all blank for equal
  weights. The population’s ICER comes from its mean costs and QALYs, as
  in heemod, not from the subgroups’ ICERs. Rows that cannot be used are
  warnings of the model’s checks (they do not change its results) and
  stop the analysis; a weight given as text that is not a number, such
  as “25%”, is one of them, not a blank weight. A simulation runs each
  subgroup with the model’s seed.
- **Plot:** one bar per subgroup with the population as the reference,
  as for scenarios; above 30 subgroups, whose bars could not be labeled,
  the share of the population in each range of the outcome (a histogram
  weighted by the shares).
- **Checks:** heemod’s vignette, run unchanged after `set.seed(2026)`,
  gives exactly PEx Easy’s base case, the cost and QALYs of each of its
  100 profiles in both strategies and its combined results with equal
  and with random weights (416 numbers, largest relative difference
  2e-14). The vignette’s profiles replace the parameter `age` (the age
  at each cycle), so a profile’s age does not grow over the 60 years;
  the subgroups do the same. heemod gives a dominant strategy a negative
  ICER, where PEx Easy names the quadrant.
- **App, report and methods (9.16b):** *Sensitivity \> Subgroups* edits
  both sections in grids (a renamed or deleted subgroup takes its value
  rows with it) and pastes a table with a header row and a row per
  subgroup, separated by tabs, semicolons or commas (whichever a line
  has outside quoted cells, in that order), with CSV quoting for cells
  that start with a quote and other quotes kept, as formulas such as
  `has_event("death")` need them. A column named after an input of the
  model is that input, so a parameter called `weight` can be pasted;
  other columns called name or subgroup, weight or share, and
  description give those. The methods file describes the subgroups in a
  section of their own, not among the sensitivity analyses: a subgroup
  analysis describes heterogeneity, which CHEERS 2022 reports apart from
  uncertainty. With one strategy, the app, the report and the methods
  give each run’s results per person and compare nothing. The guided
  note of the tab waits for a change to the guided-view test, which
  lists the notes (5.1 item 20).
- **\[discuss\]:** (1) the base case stays in the results, next to the
  population, to show what averaging the characteristics misses; (2) a
  subgroup cannot change the time horizon, which could follow the age of
  each subgroup with a lifetime horizon; (3) the population’s results by
  cycle, and probabilistic and one-way analyses of the population, are
  left for later.
- **Answered (D143):** kept; a horizon per subgroup and the PSA of the
  population are postponed.

### D89. WARDEN’s colon cancer article in the tables, with flexsurv’s quantiles — Adopted **\[discuss\]**

- **Decision:** WARDEN’s article on the colon cancer model of Degeling
  et al. (2025) becomes two examples: `warden_colon`, its “one to one
  conversion” (an event for each treatment cycle and monitoring visit,
  counters, a toxicity drawn per cycle, a cure model for the
  recurrence), and `warden_colon_cycles`, its reworked model with the
  treatment, toxicity and monitoring costs counted per cycle, whose run
  items draw the article’s probabilistic case in a PSA. Simulation
  formulas gain flexsurv’s quantiles (`qgompertz()`, `qllogis()`,
  `qweibullPH()`, `qgengamma()`) and `pgengamma()`, called as
  `flexsurv::` because WARDEN does not import them. The article’s user
  functions are written as formulas: the cure model’s quantile is
  `if (q1 < cure) Inf else qllogis(q2, shape = ..., scale = ...)`, and
  `thetaToProb(x)` is `exp(x) / (1 + exp(x))`. Both examples reproduce
  the article’s runs exactly, its PSA included; its oddities are kept
  and described (the number of treatment cycles is always 10; the PSA’s
  probabilities of a toxicity have half the base values as means). The
  one to one model draws a random number for each treatment cycle
  (`runif(n_max_adjuvant_cycles)`, the article’s `runif(10)` with its 10
  cycles), so that more cycles do not stop it. The WARDEN script of a
  simulation passes `psa_bool = FALSE` to
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md), whose
  default (NULL) stopped the script of any model whose formulas use
  `psa`, such as this one and `warden_uncertainty` (found in the code
  review). The check of each year’s results against WARDEN’s timed
  outputs (9.12a) leaves out the reworked model’s discounted costs:
  WARDEN’s timed outputs discount the cycles of each yearly piece as if
  they started at the piece’s start, so its running totals of the
  monitoring visits, which start at 0.63 years, are too high, the last
  one included, whereas PEx Easy’s years add up to WARDEN’s own results.
- **Why:** D86 put this article in phase 3 for its user functions and
  counters, and planned code statements and functions in the expert view
  for it. Rebuilt row by row, it needs neither: counters are items, the
  choice between two actions is a row’s condition, and each function is
  one formula. Only `qllogis()` was missing, and a cure model needs a
  quantile function to use the patient’s own random numbers in every
  strategy, as the article does.
- **\[discuss\]:** (1) code statements and functions in the expert view
  are not added: every WARDEN article so far fits the tables, and a
  function written in a model would be a second way of writing a
  formula; a `functions` section (a name, arguments and a formula,
  checked as formulas are) remains possible if users repeat long
  formulas; (2) the examples keep the article’s names (`HighRisk`,
  `AdjuvantCycles`, `d_TTR_cure_1_low`, …) so that they can be read
  against its code; (3) the reworked model’s base values are written in
  the run items’ formulas (`if (psa) <draw> else <value>`), as in the
  uncertainty article, rather than as parameters.
- **Answered (D143):** kept.

### D90. Resources the patients share, with WARDEN’s constrained engine — Adopted **\[discuss\]**

- **Decision:** a simulation gains a `resources` section (name,
  description, kind, formula), computed once per run after the
  parameters and calculations; WARDEN copies it for each strategy. A
  resource of units (`kind = "units"`, the default) becomes
  `resource_discrete(n)` and needs a whole number of units of at least
  0; a shared value (`kind = "shared"`) becomes `shared_input(value)`.
  Formulas use a resource only through functions that name it:
  `seize(r)` (takes a unit or joins the queue, and is `TRUE` when the
  patient got one), `n_free()`, `n_using()`, `utilization()`,
  [`queue_size()`](https://pexeasy.ipen.page/reference/queue_size.md),
  `had_to_queue()`, `queue_time()` (WARDEN’s
  `queue_wait_time_current()`), `shared_value(s)` and `shared_add(s, x)`
  (WARDEN’s
  [`shared_incr()`](https://pexeasy.ipen.page/reference/shared_incr.md));
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md),
  `had_to_queue()`, `queue_time()` and `shared_add()` only in reactions
  to events. The new reaction `release` gives a unit back; its formula
  is empty or the event that the next patient in the queue then has
  (`release(r, resume_event = "ev")`).
  `pex_settings(constrained = TRUE)` runs WARDEN’s constrained engine,
  which processes the events of all the patients of a strategy in time
  order; reactions then read the patient’s own next event with
  [`next_event_pt()`](https://pexeasy.ipen.page/reference/next_event_pt.md),
  because
  [`next_event()`](https://pexeasy.ipen.page/reference/next_event.md)
  returns the next event of any patient in that engine.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about a model with resources that is not constrained, random
  draws in the reactions of a constrained model, a resource of units
  that is taken but never given back and a resource that nothing uses.
  WARDEN’s article “Example for a Resource Constrained Sick-Sicker-Dead
  model” is the example `warden_ssd_constrained`, which reproduces the
  article’s base case, the model not constrained and with 1,000 beds,
  its one-way analysis and its “simple PSA” (10 runs of 100 patients
  with 65 beds and the inputs fixed, which
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  repeats) exactly. The event diagram draws an arrow labeled “next in
  the queue” from an event that releases a unit to the event it resumes,
  and the report, the methods and
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  list the resources.
- **Why:** capacity, such as beds, theatres or staff, can change a
  comparison when one strategy needs more of it, and WARDEN’s
  constrained engine is the one feature of its own that other R packages
  for health economic evaluation lack (D86 put it in phase 3). Functions
  that name a resource keep formulas inside the sandbox (D21): a
  resource is an environment, and `$` stays out of formulas; each
  function’s argument is checked as a resource of the right kind before
  anything runs. Random numbers drawn during the events of a constrained
  run come from one stream in the order the engine processes all the
  patients’ events, so a change that moves one patient’s events changes
  other patients’ draws; the article draws them before the simulation,
  and PEx Easy warns rather than refuses, as some models accept it.
  Values accumulate forward from each patient’s first event, as in every
  WARDEN run, which the first hand-worked test missed (5.1 item 21).
- **\[discuss\]:** (1) WARDEN’s other queue options are left out: last
  in, first out (`discipline = "LIFO"`), a longest queue (`max_queue`),
  priorities, several units per request, units added during a run
  (`add_resource()`), changing a priority and
  [`seize_all()`](https://pexeasy.ipen.page/reference/seize_all.md)/[`release_all()`](https://pexeasy.ipen.page/reference/release_all.md)
  for several resources at once, which the article shows without
  running; each can become a column, an argument or a function when a
  model needs it; (2) `shared_add()` with a negative amount takes away,
  so
  [`shared_decr()`](https://pexeasy.ipen.page/reference/shared_decr.md)
  is not added; (3) the article’s probabilistic one-way analysis
  (`psa_bool` with `sensitivity_bool`) has no counterpart in PEx
  Easy; (4) in the desktop app (9.18b), *3. Events* lists the resources,
  renaming one follows into the formulas and reactions that use it, and
  *Patients share the resources (constrained)* in *2. Settings* sets the
  engine; both are in the guided view as well as the expert view,
  because hiding them would hide a part of the model that the guided
  view runs (D85).
- **Answered (D143):** kept.

### D91. WARDEN’s Scottish CVD article, with adj_val()’s vectorized — Adopted **\[discuss\]**

- **Decision:**
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) in
  simulation formulas takes a sixth argument, `vectorized` (`TRUE` or
  `FALSE`, `FALSE` when left out), written for WARDEN as `vectorized_f`:
  WARDEN then evaluates the formula of `at` once for all the times
  rather than time by time. The code PEx Easy writes checks the
  formula’s values first and stops, naming
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md), when
  they are not one for each time or include a missing value; the values
  themselves are not changed. Anything but `TRUE` or `FALSE` is an error
  of the checks. WARDEN’s article “Lin and Briggs (2025) Scottish CVD
  DES using WARDEN” is the example `warden_scotcvd`: the workbook’s
  coefficients are run items written as
  [`c()`](https://rdrr.io/r/base/c.html) and
  [`matrix()`](https://rdrr.io/r/base/matrix.html) (15 significant
  digits, which read every value back exactly), with the article’s
  calibration in their formulas; the tables of each sex are patient
  items; the article’s spline functions become formulas of `at`, in
  which [`findInterval()`](https://rdrr.io/r/base/findInterval.html)
  picks the row of a matrix of the segments’ coefficients (a zero row
  before the first knot), and `outer(t, b)` is `t %*% t(b)`. With 300
  patients in the tests and the article’s 30,000 in the cross-check,
  every total is identical to the article’s own code; the cross-check
  also ties the tests’ copy of the workbook to the workbook, when readxl
  is installed.
- **Why:** the article is WARDEN’s largest example, a published model
  (Lin and Briggs 2026) whose costs and utilities change continuously
  with the time since an event and with age. Without `vectorized_f`,
  WARDEN evaluates each month’s formula on its own: hours instead of
  minutes for 30,000 patients over up to 100 years. WARDEN does not
  check the vectorized values: without a discount rate it averages a
  value of another length recycled, with one it stops with an unclear
  message, and it keeps a missing value that it stops on time by time;
  the check makes both mistakes stop with a message that names the
  formula. [`outer()`](https://rdrr.io/r/base/outer.html) is not allowed
  in formulas, as it calls a function given by name (D21), and
  `m[3:6, ]` is written `m[3:6, 1:4]`, as formulas do not allow an empty
  index. WARDEN’s
  [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
  reads the variable of the check (`.pex_value`) as an item, so the
  cross-check of what each event changes leaves it out, as it does the
  flag of an end with a condition.
- **\[discuss\]:** (1) the article’s PSA
  ([`pick_psa()`](https://pexeasy.ipen.page/reference/pick_psa.md) with
  `mvrnorm()` of the 12 coefficient vectors and the workbook’s
  covariance matrices) is defined but not run, and its means of the
  women’s post-event coefficients are the men’s; the example leaves it
  out, as there is no result to check it against; (2) statements whose
  values nothing uses are left out (`status`, the table `coef_c2` that
  the spline coefficients replace, the second value of `status_2`); (3)
  the article merges the four first events into `event_1` and the second
  ones into `event_2`, as the original model does; WARDEN’s article
  suggests an event for each, which a PEx Easy model can also have, but
  the example keeps the article’s structure so that its results can be
  checked.
- **Answered (D143):** kept.

## N. After the fourth request

### D92. The PSA of a scenario, in R and in the app — Adopted **\[discuss\]**

- **Decision:**
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  takes `scenario`, the name of one of the model’s scenarios: the PSA is
  then exactly that of `pex_apply_scenario(model, scenario)`, and the
  result keeps the model given, with the scenario’s name and the
  warnings of its model that the base case does not have (with the
  parameter warnings about distributions, not those about DSA ranges). A
  parameter whose value the scenario changes keeps its distribution and
  standard error, centered on the new value (its mean; its median for
  lognormal and its mode for triangular distributions); a uniform
  parameter is drawn from its minimum to its maximum whatever its value,
  and the result has a warning for it. The report and the methods accept
  the PSA of a scenario for the model it was run on, and name the
  scenario and its changes. The app’s PSA tab has a *Scenario* box (the
  base case by default), whose choice is kept for the session.
- **Why:** the decision maker often wants to know how uncertain the
  decision is under the main alternative assumptions (D47’s *Next*,
  D88’s item 3). Running the scenario’s model through the PSA’s own code
  gives the same results as the R route by construction, and drawing the
  same uniform numbers for the same parameters (the seed and the
  parameters are the same) makes the base case’s PSA and the scenario’s
  differ by the scenario, not by the samples. Keeping the model given
  lets the report check that the PSA belongs to this version of the
  model, scenarios included. The parameter warnings about distributions,
  which the scenario analysis leaves out as they concern the PSA and the
  DSA, are kept because this is a PSA; those about DSA ranges are not.
- **\[discuss\]:** (1) a scenario cannot change a distribution, its
  standard error or a uniform or triangular range, so “the same input
  with less uncertainty” needs a copy of the model; (2) one scenario per
  run: the PSA of every scenario at once, with acceptability curves side
  by side, is possible next; (3) the app keeps the choice for the
  session until the analysis settings can hold it (5.1 item 13).
- **Answered (D143):** the PSA of every scenario at once is postponed
  (B3); the rest is kept.

### D93. The EVPPI of five or more parameters by Gaussian process regression — Adopted **\[discuss\]**

- **Decision:**
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  estimates the EVPPI of a group of five or more parameters by Gaussian
  process regression (Strong, Oakley and Brennan 2014), as voi does by
  default for more than four parameters, with voi’s model, priors,
  optimizer and samples: the first 5,000 samples at most, the
  hyperparameters from the first min(30 per parameter, 250). A group of
  five or more needs 512 samples and has at most 100 parameters (from
  111, voi’s prior, a product of densities, is 0 even at the start). The
  model’s parameter groups keep two to four parameters for now (5.1 item
  24). voi’s documentation gives 5,000 as the default of `maxSample`,
  but its `evppi()` passes none to `gp()`, which then fits every sample,
  and a `maxSample` below the number of samples stops with an error (voi
  1.0.3: its result keeps a row per sample). PEx Easy keeps the
  documented 5,000: up to 5,000 samples its results are those of voi’s
  `evppi()`, and past that those of voi’s `gp()` with its default.
- **Why:** the tensor product splines of D69 have 4^d coefficients, so
  they cannot go past four parameters; the Gaussian process’s cost
  depends on the number of samples instead. Following voi exactly makes
  its results a reference (they agree to rounding), and factoring the
  matrix once instead of inverting it makes it faster than voi with the
  same answer.
- **\[discuss\]:** (1) the cap of 5,000 samples (voi’s) trades precision
  for time and memory: a lower cap would be faster in the web version, a
  higher one more precise on the desktop; (2) lifting the model’s limit
  of four (5.1 item 24) brings groups of five or more to the app, the
  report and the methods.
- **Answered (D143):** kept.
- **Done (5.1 item 24, A1):** a model’s groups take two to 100
  parameters,
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)’s
  limit; the report and the methods name the Gaussian process of a group
  of five or more, which has no standard error.

### D94. The uncertainty of the budget impact — Adopted **\[discuss\]**

- **What:** the PSA of a cohort model with a budget table keeps each
  sample’s undiscounted cost per person of each strategy and cost
  category in each year after starting, up to the table’s last year.
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  of the PSA gives each year’s budget impact and the cumulative impact
  as means over the samples with 95% intervals (the 2.5th and 97.5th
  percentiles), the share of samples in which the new mix costs more,
  and each sample’s results;
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each year’s impact with its interval; the app’s PSA tab, the
  report and the methods file show it.
- **Why:** D72 left the budget impact deterministic. According to
  PubMed, the ISPOR task force recommends that the sensitivity analysis
  of a budget impact be of alternative scenarios chosen from the
  decision maker’s perspective (Sullivan et al. 2014,
  <https://doi.org/10.1016/j.jval.2013.08.2291>), and published analyses
  also report probabilistic intervals of the budget impact
  (Neppelenbroek et al. 2024,
  <https://doi.org/10.1136/bmjoq-2023-002578>) or the probability that
  it is a saving (Piemontese et al. 2022,
  <https://doi.org/10.1371/journal.pone.0268708>). The budget impact of
  a scenario was already available in R
  (`pex_budget_impact(pex_run(pex_apply_scenario(model, s)))`), and the
  PSA of a scenario (D92) now gives its budget impact too; the intervals
  add the parameter uncertainty that a single run hides.
- **How:** the engine adds each cycle’s undiscounted costs into the
  years after starting that the cycle spans, with D72’s shares (exact
  when the cycles divide a year), into an array of samples x years x
  strategies x categories: at most two additions per cycle and category,
  for the cycles in the budget’s years, and none for a model without a
  budget table. Each sample’s budget impact is the base case’s sum over
  cohorts with that sample’s costs; the means come from the mean costs
  per person, so the results by strategy and category add up to the
  totals. Checked: each sample’s budget impact equals heemod’s open
  cohort (`define_inflow()`) run at the sample’s values (three samples,
  five years, exact; the validation article), and each sample’s yearly
  costs equal the base case run at its values (the HIV, hip replacement
  and partitioned survival examples in the tests, and the Sick-Sicker
  model with time in a state and one-off costs, to 1e-15). A
  1,000-sample PSA of the HIV example takes 3 ms longer with its
  five-year budget table (0.095 s; median of 40 alternating runs), and
  keeps 0.2 MB more.
- **\[discuss\]:** (1) the PSA keeps the years of the budget table as it
  is when the PSA runs: as the table changes no result, a longer table,
  or one added after the PSA, asks for the PSA to be run again; keeping
  every year up to the time horizon would take more memory, in
  proportion.
  2.  The intervals are those of each year’s budget impact and of the
      cumulative impact; the costs with each mix and the results by
      strategy and category are means (each sample’s totals are in
      `samples`). (3) The app does not show the budget impact of each
      scenario, ISPOR’s recommended sensitivity analysis, which R gives;
      it is proposed as the next roadmap item.
- **Answered (D143):** kept.

### D95. The budget impact of each scenario — Adopted **\[discuss\]**

- **What:** a scenario analysis of a cohort model keeps each run’s
  undiscounted cost of each cycle, strategy and cost category
  (`costs_by_cycle`), and
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  of it gives the budget impact of the base case and of each scenario,
  each with the costs of its own model and the people of the budget
  table: each year’s impact, the total and its change from the base
  case. A scenario whose time horizon is shorter than the budget is not
  computed and says why.
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each run’s total; the app’s Scenarios tab, the report and the
  methods file show them.
- **Why:** according to PubMed, the ISPOR task force recommends that the
  sensitivity analysis of a budget impact be of alternative scenarios
  chosen from the decision maker’s perspective (Sullivan et al. 2014,
  <https://doi.org/10.1016/j.jval.2013.08.2291>); D94 left this to R
  (`pex_budget_impact(pex_run(pex_apply_scenario(model, s)))`), out of
  the app’s reach.
- **How:** the engine already computes each run’s costs per cycle; the
  scenario analysis now keeps them as arrays rather than a data frame
  like [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)’s,
  which takes 3.6 to 5.2 times the memory in the examples (5.4 times at
  1,200 cycles); keeping them adds no measurable time to the scenario
  analysis of the examples. Each run’s costs per person and costs of
  each year are computed by the helpers of the base case’s budget
  impact, so each run’s results equal those of the scenario’s own model.
- **\[discuss\]:** (1) the scenarios of a budget impact are those of the
  model, which change the model’s inputs; scenarios of the budget itself
  (the market shares, the size of the population or the uptake of the
  new technology) need a budget table of their own, which the model
  holds only one of; (2) the report and the methods use all cost
  categories, as the other budget sections, while the app uses those
  ticked in its budget card; (3) the report and the app now leave the
  budget table’s warnings out of the scenarios’ warnings: they were
  those of the table when the scenarios ran, and the table can change
  after them (it changes no result), so they could disagree with the
  budget impact of each scenario, which says with the table as it is now
  which scenarios it cannot compute.
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  still keeps them in `checks`, as the warnings of its own runs; (4) the
  bars of the scenario and subgroup plots now widen the axis for every
  note, including those of rows without a value, drawn from 0: before, a
  note at 0 could be cut off when every bar was negative.
- **Answered (D143):** kept; scenarios of the budget table itself are
  postponed.

### D96. Larger text in the diagrams, and arrowheads without ids — Adopted **\[discuss\]**

- **What:** the state and event diagrams have larger text relative to
  their layout (names 15 px, arrow labels 13, from 13 and 11) with boxes
  and gaps sized to hold them and tighter margins, state their natural
  size, and in the app are shown between 80% and 125% of it, scrolling
  sideways in a narrower card. Arrowheads are drawn as triangles rather
  than an SVG marker.
- **Why:** scaled to their card, wide diagrams showed names at about 10
  pixels and labels at about 8 at a window 1,400 pixels wide (8 and 7
  for a row of five). The marker’s id was the same in every diagram, so
  the event diagram took the marker of the state diagram in its hidden
  step and lost its arrowheads.
- **How:** sizes measured in the browser: 17 characters at 15 px take at
  most 130 px, and 18 at 13 px at most 135, so boxes are 152 wide and
  296 apart; labels are cut at 18 characters (the hover text keeps them
  whole). The side margins are 24, or wider where a name or the label of
  a loop, at 1 em per East Asian wide character and 0.7 per other
  character, is wider than its box (names in Chinese or Japanese). Arcs
  rise 62, 76 and 90 over two, three and four columns (from 62, 88 and
  114), so the widest arc in a row of five and its label stay clear of
  the rows above and below. The SVG’s `width` and `height` let the
  report keep a diagram at most at its size (rows of four at 88% in its
  960-pixel column); the app’s box sets the 80% to 125% range. Shiny
  passes an output with children through (`display: contents`), which
  cannot scroll, so the diagram’s output is made a block that scrolls by
  itself, not its whole card, and spans the card’s padding, as the image
  has margins of its own. Measured in the app at a window 1,400 pixels
  wide: rows of four fit at 80%, names at 12 px and labels at 10.4 (from
  9.9 and 8.4), and rows of three are at 110%; at 1,920, rows of four
  are at 117% and rows of three at 125%.
- **\[discuss\]:** scrolling sideways keeps the text readable but hides
  part of a wide diagram until scrolled: measured, rows of four scroll
  by 28 pixels at a window 1,366 pixels wide (the image’s margin and the
  edge of the last box) and by 99 at 1,280. A floor of 70% would fit
  rows of four at 1,280 (names at 10.6 px) but needs the app test’s 80%
  changed, with your permission; rows of four states rather than five
  are the other alternative.
- **Answered (D143):** kept: text no smaller than 80%, wide diagrams
  scroll.

### D97. Starting shares that differ by strategy — Adopted **\[discuss\]**

- **What:** a Markov model can give a strategy its own starting shares
  (section `initial_shares`: strategy, state, formula; `C` for everyone
  else); other strategies start as the States table says (D14). The
  shares are formulas of the parameters, so the DSA, PSA and the other
  analyses vary them; the app enters them under *6. Transitions*.
- **Why:** strategies that act before the model starts (a test, surgery,
  screening) send people to different states at once: the outcomes of
  the decision tree that often comes before a Markov model. A shared
  start cannot show them, and numbers per strategy would leave their
  uncertainty out.
- **How:** each run’s shares are evaluated once, before the first cycle,
  and checked like a row of transition probabilities; time-dependent
  formulas are refused, as the start has no cycle. Those who start in a
  state that uses the time spent in it have their first cycle there in
  the model’s first (`cycle_in_state` = 1), as with heemod’s
  `state_time`; heemod, run from the shares of each strategy, gives the
  same costs, QALYs and life years in the HIV and Sick-Sicker models (12
  numbers, exact).
- **\[discuss\]:** (1) a state without a row starts empty in a strategy
  that has rows, rather than taking the States table’s share, so each
  strategy’s shares are given in one place; (2) the people who start in
  a state do not count as entering it, so its one-off values are not
  counted for them (as for the shared start): a decision tree’s own
  costs belong in the model’s values or a calculation; (3) files with
  the section keep `spec_version` 1, as every section added during
  development has: an older PExEasy would drop the section with a
  warning.
- **Answered (D143):** kept.

### D98. Values counted at the start, by strategy and state — Adopted **\[discuss\]**

- **What:** a model can count one-off costs and QALYs at the start
  (section `start_values`: strategy, state, value, formula), once for
  the people who start in each state of each strategy, before the first
  cycle. The app enters them on *7. Costs and utilities*, beside the
  one-off values on entry.
- **Why:** what a strategy does before its first cycle, such as an
  operation, a test or the decision tree before a Markov model, has
  costs and QALYs that a value of the starting state cannot count in
  full: the trapezoid correction counts half the people who leave the
  state in the first cycle, and discounting from the end of a cycle
  discounts it. heemod’s non-homogeneous vignette counts the cost of a
  hip prosthesis with the starting values of each strategy, for this
  reason. Values per state (rather than per strategy) give each branch
  of a decision tree its own, with a strategy’s starting shares (D97).
- **How:** the values at the start are the sum over the states of the
  share starting there times its value: undiscounted, not multiplied by
  the cycle length and outside the within-cycle correction, as heemod’s.
  Their formulas are evaluated once for each run and cannot use the
  time. They count in the totals and in the first cycle of the tables of
  each cycle (as heemod’s first row), so the cycles add up to the totals
  and every time horizon includes them; the results by state give them
  to the states people start in; the budget impact puts them in the
  first year after starting, even when a cycle is longer than a year.
  heemod’s vignettes run unchanged give the same results: the
  introduction, the homogeneous HIV model and the non-homogeneous hip
  replacement model, the last with the prosthesis cost at the start.
- **\[discuss\]:** (1) a strategy added as a new row of the Strategies
  grid takes the first strategy’s other formulas but no values at the
  start, as with its starting shares, while *Add a copy* copies
  them; (2) the first cycle’s row of the tables of each cycle holds the
  values at the start in its discounted columns undiscounted, so its
  cost is not its discount factor times its undiscounted cost when there
  are values at the start and the first cycle is discounted (discounting
  from its end);
  3.  heemod also has starting values of a state, which count everyone
      entering it later as well: in PEx Easy those are the one-off
      values on entry, which count the people entering in each cycle
      with that cycle’s discount factor.
- **Answered (D143):** kept.

### D99. heemod’s probabilistic analysis and tabular input, with no new distribution or file reader — Adopted **\[discuss\]**

- **What:** the cross-check runs heemod’s vignettes “Probabilistic
  Uncertainty Analysis” and “Tabular Input” unchanged, and their PSAs
  again with 2,000 samples, and compares PEx Easy’s models of them: the
  base cases, every one-way run and the demographic profiles (as
  subgroups) exactly, the PSAs within three standard errors. The package
  does not change; the guide says how heemod’s distributions are written
  in PEx Easy.
- **Why:** the vignettes’ distributions map onto PEx Easy’s. heemod’s
  lognormal is given by its mean, PEx Easy’s by its median (D17): mean ×
  exp(-sdlog^2 / 2). heemod draws a multinomial group as a gamma for
  each count divided by their total, as PEx Easy’s gamma counts do
  (D17). heemod’s binomial(prob, size), the share of successes in `size`
  trials, is discrete and seldom the distribution of a probability, for
  which a beta with the same mean and standard error is the usual
  choice; the cross-check draws it exactly, by the inverse of its
  distribution function, with a uniform parameter looked up in a table
  of the binomial distribution function. heemod’s tabular files are a
  model’s tables, which PEx Easy’s sections already are
  ([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  takes data frames, the app pasted tables and model files); a reader of
  the files would have to translate heemod’s formulas, which are R code,
  and the vignette’s own files use text values (sex as “Males” or
  “Females”) and a look-up over two columns, which PEx Easy’s formulas
  do not take.
- **How:** heemod’s one-way analysis also varies `rr`, a formula
  (`exp(np1)`); PEx Easy varies parameters, so two scenarios replace the
  formula with its bounds. The PSA of the tabular model has means away
  from its base case (lngamma 0.27 against 0.374, agecoef -0.04 against
  -0.0367, `rr` binomial around 0.12 against 0.261); PEx Easy centers a
  distribution on its parameter’s value, so its PSA is that of a copy of
  the model with these means.
- **\[discuss\]:** (1) a binomial distribution type, for heemod’s users;
  2.  a reader of heemod’s tabular files, for the formulas PEx Easy can
      take; (3) the vignettes’ quirks, kept as they are: the
      probabilistic vignette draws the costs of the living states, which
      its states do not use; the tabular vignette’s profiles code women
      as 2, which its mortality look-up reads as women and its revision
      hazard as twice a man; its PSA’s means differ from its base case.
- **Answered (D143):** postponed; the vignettes’ quirks are drafted into
  a report to heemod’s authors (A3).

### D100. heemod’s survival models as formulas and lookup tables, with no new function — Adopted **\[discuss\]**

- **What:** the cross-check runs heemod’s vignette “Survival models”
  unchanged and compares PEx Easy’s versions of every curve it defines
  (at 10 times each), of its two printed sets of probabilities and of
  its two models (cost and QALYs, in total and in each cycle), all
  exactly. The package does not change; the guide shows how a
  Kaplan-Meier curve and heemod’s operations on curves are written in a
  model.
- **Why:** each piece maps onto what PEx Easy has. A Kaplan-Meier curve
  is a lookup table: the key 0 with the value 1, then each time with the
  survival after it; `lookup()` takes the value of the largest key at or
  below the time, the step that survival’s `survfit()` and heemod
  ([`stepfun()`](https://rdrr.io/r/stats/stepfun.html)) use. The fits
  are
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)’s
  parameters and formulas (D74), one per group, where heemod’s
  `set_covariates()` picks a group. The operations are formulas:
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  is S^hr, `apply_af()` S(t / af),
  [`apply_or()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  1 / (1 + (1 - S) / S × or), `join()` ifelse(t \< at, S1(t), S1(at) ×
  S2(t) / S2(at)), `mix()` the weighted mean of the curves and
  `add_hazards()` their product; `compute_surv()`’s probability is 1 -
  S(t + h) / S(t), which a Markov model takes as two calculations and a
  transition.
- **How:** heemod’s `cycle_length = 365` counts 365 days in a year, so
  the cross-check’s formulas take `time * 365` (PEx Easy’s unit “days”
  counts 365.25). The second survival vignette (“Survival Models Part
  2 - PSA”) refits curves to draws from them or to bootstrap samples of
  the data (`resample_surv()`); PEx Easy draws a fit’s coefficients from
  their multivariate normal distribution instead, as flexsurv’s
  `normboot.flexsurvreg()` does (D74). That vignette shows the spread in
  plots only, so the article explains the difference and compares
  nothing.
- **\[discuss\]:** (1) a function and a button of the fit page that add
  a Kaplan-Meier curve as a table, joined to the fitted curve at a
  chosen time (a Kaplan-Meier curve with a parametric tail, NICE DSU TSD
  14), which also means choosing where to join and whether the tail is
  fitted to all the data or to the later data only; (2) a guard against
  reading a Kaplan-Meier table beyond the follow-up, where `lookup()`
  keeps the last value (a flat curve, as if nobody died) and heemod’s
  curve is missing, which stops its model; (3) a Kaplan-Meier table is
  fixed in the probabilistic analysis: a bootstrap of the data, as
  `resample_surv()` does, would vary it, but needs the patient data and
  a refit in each sample.
- **Answered (D143):** the Kaplan-Meier curve with a parametric tail is
  postponed (B3).

### D101. Calibration of parameters to targets — Adopted **\[discuss\]**

- **What:** `pex_calibrate(model, parameters, targets)` looks for the
  values of one or more parameters at which the model’s shares of the
  cohort in states at given times best match the targets (strategy,
  state, time in years, share, weight), by minimizing the weighted sum
  of squared differences with
  [`stats::optim()`](https://rdrr.io/r/stats/optim.html): Nelder-Mead,
  the default for two or more parameters; BFGS; L-BFGS-B, within bounds;
  Brent’s method, the default for one parameter, between bounds that
  default to its DSA low and high values. It runs from one start or
  several, and returns the model with the calibrated values as base-case
  values, each search’s values, sum, convergence and number of
  evaluations, and the model’s shares at the start and at the calibrated
  values. The engine keeps the shares at each cycle boundary of every
  run on request (`keep_trace`), so that a calibration costs a plain run
  per evaluation.
- **Why:** inputs that cannot be measured directly, such as the natural
  history of a disease or a relative risk with no trial, are estimated
  by matching the model’s outputs to observed data (Vanni et al. 2011).
  heemod’s `calibrate_model()` does this, and its vignette was the last
  of heemod’s vignettes outside the cross-check. Shares in states at
  times cover most targets of cohort models: survival, the prevalence of
  a state, the share free of progression.
- **How:** a target’s share is joined by straight lines between the
  cycle boundaries, as the survival curves (D63). A point outside the
  bounds, not allowed by its parameter’s distribution or where the model
  stops is infeasible (an infinite sum) and counted: Nelder-Mead moves
  away from it, and Brent’s method, which assumes that every value
  between the bounds is feasible, warns. The model must run at each
  start, and only the strategies with targets are run.
  [`optim()`](https://rdrr.io/r/stats/optim.html)’s own defaults, as in
  heemod (no scaling of the parameters, a relative tolerance of 1.5e-8):
  from the vignette’s start, PEx Easy follows the same search and
  reaches the same values to the last digit. A search that does not
  converge, and a calibrated value at or near a bound, are warnings.
  Simulations are refused: their sums are noisy and slow.
- **In the model, the app, the report and the methods (10.10b):** the
  targets and the parameters to calibrate (bounds and starts, a start
  being one or more numbers, one search each) are two sections of the
  model that change no result, as observed survival (D68): they travel
  with the model in files, links and the R script,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  lists them, renames follow into them,
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about rows that cannot be used, and `pex_calibrate(model)` uses
  them by default. A missing weight counts as 1, also when given (in
  10.10a an explicit missing weight was an error). A bound or start
  given to
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  replaces the section’s, problems included. The calibration runs on the
  base case alone, so the runs of scenarios and subgroups leave out the
  warnings about these sections, such as a target after a scenario’s
  shorter time horizon.
  [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  compares the base case with the targets and
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  draws the shares over time with the targets, a panel per state
  (targets of different states can differ by orders of magnitude). The
  app’s card *Calibration* (Results) holds both sections, the
  comparison, the plot, the method (for the session), *Calibrate* and
  *Use the calibrated values*, one undoable step; Brent’s method, the
  automatic choice for one parameter, takes one start, so several starts
  of one parameter need L-BFGS-B. A calibration stays current while the
  model differs at most in the calibrated values and in what changes no
  result, and its two sections are unchanged; the report and the methods
  take it with `calibration =`, refuse one of another version or with
  other sections, and say whether the base case uses the calibrated
  values.
- **\[discuss\]:** (1) Bayesian calibration (Menzies et al. 2017): prior
  distributions, a likelihood of the targets’ data and a sample of the
  posterior that feeds the PSA, instead of a single best fit whose
  uncertainty the PSA leaves out (the calibrated parameters keep the
  distributions entered); (2) targets other than the share in one state:
  sums of states, the cumulative incidence of entering a state, life
  expectancy, costs; (3) scaling each parameter by its size by default
  ([`optim()`](https://rdrr.io/r/stats/optim.html)‘s `parscale`), which
  helps when parameters differ by orders of magnitude but no longer
  follows heemod’s search; (4) checks of identifiability
  (Alarid-Escudero et al. 2018), such as several starts by default or a
  profile of the sum around the best values; (5) the app’s method as an
  analysis setting saved with the model, which waits for the test of the
  settings’ names (progress.md 5.1 item 13); (6) random starts within
  the bounds, left out because the starts would hide in a seed.
- References: Vanni T, Karnon J, Madan J, et al. Calibrating models in
  economic evaluation: a seven-step approach. Pharmacoeconomics.
  2011;29(1):35-49. <doi:10.2165/11584600-000000000-00000>.
  Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.
  Nonidentifiability in model calibration and implications for medical
  decision making. Med Decis Making. 2018;38(7):810-821.
  <doi:10.1177/0272989X18792283>. Menzies NA, Soeteman DI, Pandya A, Kim
  JJ. Bayesian methods for calibrating health policy models: a tutorial.
  Pharmacoeconomics. 2017;35(6):613-624.
  <doi:10.1007/s40273-017-0494-4>.
- **Answered (D143):** postponed.

### D102. hesim’s multinomial logistic model and cost-effectiveness analysis, with no new function — Adopted **\[discuss\]**

- **What:** the cross-check runs hesim’s vignette “Multinomial logistic
  regression” with a seed before it draws its 100 patients, the
  coefficients fixed and the state values at their means, and compares
  PEx Easy’s version of its model exactly: the first patient’s shares at
  each cycle boundary, each patient’s costs and QALYs and their mean;
  then a PSA of the first patient, 5,000 samples each, within three
  standard errors. It also gives a PSA of PEx Easy’s Sick-Sicker example
  to hesim’s `cea()` and `cea_pw()` (vignette “Cost-effectiveness
  analysis”), whose probabilities, acceptability frontier, EVPI, means
  and intervals, ICERs and incremental net benefits equal those of
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) and
  [`summary()`](https://rdrr.io/r/base/summary.html). The package does
  not change.
- **Why:** each piece maps onto what PEx Easy has. The probabilities of
  a multinomial logit are formulas of linear predictors, which are
  calculations of coefficient parameters; the strategy’s coefficient
  joins one strategy’s transitions and the period’s comes from `time`.
  The patients are subgroups (D87) that change the sex and the values of
  the spline basis at their age, which are numbers because in neither
  tool does a patient’s age move along the spline during the model. The
  PSA’s multivariate normal coefficients are normal parameters with
  [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
  (the Gaussian copula with normal margins, D53). hesim’s trapezoid over
  continuously discounted cycle boundaries is the mean of PEx Easy’s
  runs with the correction and the discount both at the start or both at
  the end, at an annual rate of exp(dr) - 1.
- **How:** the coefficients, their covariance matrix and the basis
  values are read from the fits
  ([`coef()`](https://rdrr.io/r/stats/coef.html),
  [`vcov()`](https://rdrr.io/r/stats/vcov.html) and the terms’
  `predvars`), so the cross-check builds the model by code; in the app
  they would be pasted. The cea check uses PEx Easy’s own samples, as
  the dampack and BCEA checks do, because PEx Easy’s functions take its
  PSA object. hesim’s last remaining vignette, “Time inhomogeneous
  Markov individual-level models” (the hip replacement model as a
  continuous-time simulation), needs mortality by age group and a fixed
  time in a state in a patient-level simulation: a batch of its own
  (progress.md 10.12).
- **\[discuss\]:** (1) the expected value of individualized care that
  ends the cea vignette needs a PSA of each subgroup, while PEx Easy’s
  PSA is of the base case or of one scenario (D92); a PSA by subgroup
  would also give each subgroup’s acceptability curves; (2) a spline
  function in formulas (`ns()` with a fit’s knots), so that a patient’s
  age could move along the spline over time, which neither vignette
  needs; (3) reading a multinomial fit
  ([`nnet::multinom()`](https://rdrr.io/pkg/nnet/man/multinom.html))
  into parameters, correlations and formulas, as
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  does for flexsurv (D74), instead of building the model by code.
- **Answered (D143):** the PSA by subgroup is postponed (B3); the rest
  is kept.

### D103. WARDEN’s seeds give each patient dependent random numbers — Adopted **\[discuss\]**

- **What:** PEx Easy’s version of hesim’s individual-level hip
  replacement model (vignette “Time inhomogeneous Markov
  individual-level models”) gives 6.7% (Standard) and 11% (NP1) more
  revisions than hesim and than an independent simulation in plain R,
  about five standard errors with 100,000 patients, and medical costs
  about four standard errors higher. 10.12’s cross-check is held back.
- **Why:** WARDEN’s engine seeds each patient with
  `set.seed(seed * (simulation * 1007 + i * 349))` before the events
  (with `i * 53` before the patient’s and each arm’s items), under the
  L’Ecuyer-CMRG generator that
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) sets.
  The seeds of consecutive patients differ by a constant, and this
  generator’s first numbers then step by nearly a constant from one
  patient to the next: in the first 12 uniforms, the same draw of
  consecutive patients is correlated (up to 0.33 in absolute value), and
  some draws are biased (with seed 1, the 5th uniform has mean 0.4942,
  6.4 standard errors below 0.5, and a patient’s 3rd `rexp(1)` has mean
  1.0146, 6.5 standard errors above 1). A replay of the model in plain R
  with the engine’s seeds gives PEx Easy’s results exactly; with one
  stream, or with a stream per patient from
  [`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html),
  it agrees with hesim. The earlier statistical checks of simulations
  used 20,000 patients or fewer, at which this model’s bias is about two
  standard errors. PEx Easy draws a PSA’s parameter values itself, but
  patient profiles drawn in each run (D86) follow WARDEN’s seed of the
  simulation, which has the same form.
- **How:** nothing changes for now: WARDEN’s code stays as it is (D81,
  D82), and so do the regression tests that hold its numbers.
- **\[discuss\]:** (1) give the included engine a stream per patient
  from
  [`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html)
  (base R, which would join Imports), restored for each arm so that the
  arms keep common random numbers; WARDEN’s regression tests and PEx
  Easy’s exact WARDEN tests would get new numbers, while PEx Easy and
  WARDEN’s article code would still agree exactly, running the same
  engine; (2) or work around it in PEx Easy’s translation alone, which
  loses the exact agreement with WARDEN’s own code; (3) tell WARDEN’s
  author, as WARDEN 2.0.6 itself seeds this way.
- **Answered (D143):** corrected in PEx Easy’s copy, with a stream per
  patient from
  [`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html)
  restored for each arm, and reported to WARDEN’s author (A2); 10.12
  follows.
- **Done (11.7):** the included engine gives each simulation’s own draws
  a substream of the state that `set.seed(seed)` gives, and patient i of
  simulation k the ((k - 1) \* npats + i)-th stream (`rng_states()`):
  the patient’s inputs draw from its stream, its events from the
  stream’s first substream, restored for every arm, and its inputs in
  the a-th arm from substream 1 + a. The constrained engine keeps each
  patient’s state between its events. `parallel` joins Imports. No seed
  overflows now, so the checks of the seeds’ products
  ([`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md),
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md),
  [`validate_model()`](https://pexeasy.ipen.page/reference/validate_model.md))
  and PEx Easy’s refusals (`.pex_des_seed_max()`) went: a simulation’s
  seed is a whole number from 1 to 2,147,483,647. The warning about
  draws in a constrained model’s reactions now says that waits can
  change which of a patient’s numbers each event gets. The tests that
  held the old seeds’ numbers have the new ones, each checked
  (progress.md 11.7), and the script of a simulation says that WARDEN
  from CRAN draws other numbers. With 100,000 patients, hesim’s hip
  replacement example now gives 0.0623 and 0.0166 revisions per patient
  (plain R, a million patients: 0.0627 and 0.0167; before: 0.0669 and
  0.0186), and costs and Standard’s QALYs within a standard error of
  plain R’s.
- **Done (11.8):** 10.12’s cross-check, against hesim (D149).

### D104. dampack’s deterministic sensitivity analysis vignette, with no new function — Adopted **\[discuss\]**

- **What:** the cross-check runs dampack’s vignette “Deterministic
  Sensitivity Analysis: Generation” unchanged and compares PEx Easy’s
  version of its Sick-Sicker model exactly: the base case; the costs,
  QALYs, life years and net benefits of each strategy at both ends of
  the four one-way ranges
  ([`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md));
  the incremental net monetary benefits at dampack’s 100 values of each
  parameter
  ([`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  with `n = 100`, whose values are the same doubles) and the best
  strategy at each; and the costs, QALYs, net benefits and best strategy
  at all 2,500 points of the two-way grid
  ([`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  with `n = 50`). Where the best strategy changes,
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)’s
  value falls between the two of dampack’s values that
  `owsa_opt_strat()` shows on either side. 188 numbers; the package does
  not change.
- **Why:** these are the deterministic analyses PEx Easy already has,
  and dampack’s functions evaluate the model function at each value, so
  only the model’s conventions had to be matched: the cohort counted and
  discounted at the end of each cycle (`correction` and
  `discount_timing` “end”), and life years plus 1, as dampack’s code
  also counts the cohort at time 0.
- **How:** the vignette’s code runs in a child environment of dampack’s
  namespace with its [`library()`](https://rdrr.io/r/base/library.html),
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) and
  `owsa_opt_strat()` calls skipped, so the check attaches nothing. The
  vignette’s `simulate_strategies()` gives the Sick state the Sicker
  state’s cost and utility and the other way round
  (`c_S1 = c_S2, c_S2 = c_S1`, and the same for the utilities), unless a
  strategy sets them; the PEx Easy model copies this so that the numbers
  can be compared, and the article says so.
- **\[discuss\]:** (1) tell dampack’s authors about the swap, which
  looks unintended (without treatment, Sicker costs less and has the
  higher utility); (2) a plot of the best strategy over each parameter’s
  range (dampack’s `owsa_opt_strat()`) and of every strategy’s net
  benefit over one range, as PEx Easy plots one strategy against one
  comparator
  ([`pex_plot_threshold()`](https://pexeasy.ipen.page/reference/pex_plots.md)); (3)
  dampack’s vignette “Probabilistic Sensitivity Analysis: Generation”
  draws parameters its model never reads (`hr_S1`, `hr_S2`, `u_TrtA`)
  and uses a truncated normal distribution, which PEx Easy does not
  have; a check of it would need that distribution, a change to the
  package (since 10.58 the check runs on dampack’s own draws, without
  it: D138).
- **Answered (D143):** dampack’s swap is reported (A3); the rest is
  postponed.

### D105. dampack’s basic cost-effectiveness and PSA analysis vignettes, with no new function — Adopted

- **What:** the cross-check runs `calculate_icers()` as dampack’s
  vignettes “Basic Cost Effectiveness Analysis” and “Probabilistic
  Sensitivity Analysis: Analysis” do (five HIV screening strategies read
  from the vignette’s code, and the mean costs and effects of the PSAs
  `psa_cdiff` and `example_psa`) and compares
  [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)
  exactly: each strategy’s status, and the incremental cost, incremental
  effect and ICER of each strategy on the frontier. 30 numbers; the
  package does not change.
- **Why:** with dampack’s 100 strategies (D45), these complete the
  vignettes’ incremental analyses: a dominated strategy on its own, an
  extendedly dominated one among three, and a frontier of six of 11. The
  vignettes’ acceptability and expected loss curves are already compared
  on the same samples (D45, D66).
- **How:** only the vignette’s assignments of `v_hiv_*` are evaluated,
  so that its [`library()`](https://rdrr.io/r/base/library.html) calls
  (kableExtra, dplyr) are not needed. The vignettes’ other parts are not
  in PEx Easy: standard deviations of a PSA’s costs and effects (PEx
  Easy gives 95% intervals), one-way and two-way analyses from a PSA by
  regression (`owsa()`, `twsa()`, `metamodel()`), and, in the vignette
  “Value of Information”, `calc_evppi()` with dampack’s own regression
  and `calc_evsi()`.

### D106. The expected value of sample information by regression — Adopted **\[discuss\]**

- **What:**
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  estimates the expected value of sample information (EVSI) of a study
  of one or two of a model’s parameters, for several numbers of people,
  from the PSA alone, by the regression of Strong, Oakley, Brennan and
  Breeze (2015), the default of voi’s `evsi()`: voi’s three built-in
  designs (“binary”, “trial_binary” and “normal_known”), their
  statistics simulated for each PSA sample, and the incremental net
  benefits regressed on them with the EVPPI’s regressions
  (`.pex_smooth_fit()`, `.pex_tensor_fit()`). The result carries the
  EVPI and the EVPPI of the study’s parameters, and
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the EVSI against the number of people, on a log axis, under the
  EVPPI. 44 numbers in the cross-check: 35 against mgcv, 9 against
  closed forms.
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take the results with their PSA (`evsi`), and the app’s PSA tab has a
  card *Value of a study* (expert view), which flags estimates that fall
  as the study grows or exceed the EVPPI (10.15b).
- **Why:** the EVPPI is the value of perfect information; a study of a
  given size learns less, and its EVSI times the population is the most
  that study could be worth, the first step towards choosing its size.
  D50 left it out. The regression needs no new runs of the model and its
  fits are the EVPPI’s, already checked; dampack’s Gaussian
  approximation needs a prior “sample size” for each parameter, which
  users seldom know, and voi’s moment matching and importance sampling
  need new runs of the model or a likelihood.
- **How:** the statistics come from uniforms by inverse CDF, the same
  for every size, which follow the PSA’s own in its seeded stream (after
  `set.seed(seed)`, as many as the PSA’s samples times parameters are
  skipped); the session’s random numbers are restored. For a trial, when
  one count takes fewer than five values, the net benefit is regressed
  on the other count for each of its values, where voi’s default
  regression stops with mgcv’s error. The cross-check fits mgcv with PEx
  Easy’s specification to statistics made by the documented rule. mgcv’s
  own search can stop at a local minimum of the GCV score (the straight
  line, for a strategy whose net benefit does not depend on the
  parameter: an EVSI of 174.29 instead of 159.87), so the reference is
  mgcv’s fit with the lowest score over a grid of penalties. A result
  does not hold its PSA; the report and the methods accept it with a PSA
  whose EVPI at its threshold is the same (to 1e-9), a function of all
  the PSA’s costs and QALYs, rather than estimate it again, which would
  cost the regressions and fail for a PSA without a seed.
- **\[discuss\]:** (1) the estimates are imprecise where few samples
  change the decision and for small studies of rare events: with 5,000
  samples of the hip replacement model at 2,200 per QALY, a study of 25
  people of `omrPTHR` gives 1.12 per person, three PSAs of 50,000 give
  0.03 to 0.21, and voi’s default gives 0.03 to 0.96 on the same 5,000
  samples (seeds 1 to 3). The app and the report flag an EVSI that falls
  as the study grows or exceeds the EVPPI (10.15b); standard errors of
  the estimates (Strong et al. 2014; voi’s `se = TRUE` for the EVPPI)
  would show the imprecision directly. (2) GCV’s lowest score can follow
  noise (strategy B above); REML has one minimum but departs from voi’s
  GCV. (3) The expected net benefit of sampling and the best sample size
  need the study’s costs. (4) Designs for times to event, costs or
  several outcomes (voi’s `datagen_fn`). (5) The card’s choices are kept
  for the session only, and the R script has no EVSI: saving them needs
  the analysis settings test to allow new names (5.1 item 13).

### D107. The expected net benefit of sampling — Adopted **\[discuss\]**

- **What:**
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)
  subtracts a study’s cost (a setup cost plus a cost per person in the
  study) from its population EVSI, from
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), for
  each size estimated, and gives the size with the highest expected net
  benefit of sampling (ENBS) and the smallest and largest sizes within
  5% of it, as voi’s `enbs()` does without smoothing;
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the population EVSI, the cost and the ENBS against the size
  (10.16a). The app’s card *Net benefit of a study* (expert view),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take it (10.16b).
- **Why:** a study is worth running when its value to the population
  exceeds its cost, and the best size balances the two; the EVSI alone
  (D106) cannot say which size, or whether any, is worth its cost.
- **How:** the population comes from the EVSI or is given (a value per
  person needs it); a trial’s people are its two groups, 2n, where voi
  multiplies its cost per participant by n, the size of one group, so
  the cross-check gives voi twice the cost per person. A size counts as
  near the best at the 5% bound too, so the best size is always in the
  range; voi’s range is empty when the highest ENBS is 0. Checked
  against voi’s `enbs()` with no discounting of its population
  (`dis = 0`, `time = 1`), exact; with `dis = 0` voi takes `pop`
  whatever `time` is, not `pop * time`, the limit of its discounted
  formula. Rows or columns taken from the result are a plain data frame,
  so that its best size is always among its rows. The report and the
  methods refuse a result for another population than theirs, so that
  all their values of information are for one population, for a
  population of 1 (a value per person, which cannot be weighed against
  the cost of a whole study), or one whose EVSI came from another PSA
  (its EVPI, kept with the result, as for the EVSI); the app weighs the
  study against its costs once the population under *Value of
  information* is given, and does not save the costs with the model (5.1
  item 13).
- **\[discuss\]:** (1) the best size is the best of the sizes given;
  voi’s smoothing (mgcv’s thin plate splines over every whole size)
  would need a new smoother. (2) Uncertain costs: voi’s ranges of costs,
  with the EVSI’s standard error, give a probability that the study is
  worth its cost; PEx Easy’s EVSI has no standard error yet (D106
  \[discuss\] 1). (3) voi discounts the population continuously over its
  time horizon,
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  yearly with the first year undiscounted: at 3.5% over 10 years, 8.44
  and 8.61 times the yearly population.

### D108. Standard errors of the EVPPI and the EVSI — Adopted **\[discuss\]**

- **What:**
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) give,
  with `se = TRUE`, the standard error of each estimate, as voi’s
  `evppi(se = TRUE)` and `evsi(se = TRUE)` do for their regressions by
  mgcv: 1,000 draws of each strategy’s regression coefficients from
  their posterior (mgcv’s [`vcov()`](https://rdrr.io/r/stats/vcov.html)
  for the fit’s penalties), independent between strategies, each giving
  fitted net benefits and their value of information; the standard error
  is the standard deviation of the 1,000 values.
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) keeps
  it, for its population, as the standard error of the population EVSI
  and of the ENBS (10.17a). The app, the report and the methods show
  them (10.17b, below).
- **Why:** the estimates vary with the PSA samples (D106 \[discuss\] 1),
  and without a measure of their precision an EVPPI or an EVSI cannot be
  told from noise: with 2,000 samples of the hip replacement model at
  2,200 per QALY, the EVPPI of `omrPTHR` is 0.06 per person with a
  standard error of 0.37. Strong, Oakley and Brennan (2014) give the
  method; voi computes it.
- **How:** each fit gives the posterior of its fitted values as a design
  matrix and a factor of its coefficients’ covariance (the spline, the
  straight line, the means at each value, the tensor product, and a
  trial’s fits for each value of a count, which share one residual
  variance, as one model would, so that a value seen in a few samples
  still has one), so that a draw costs one product of matrices, worked
  in chunks. With a seed (the PSA’s by default), each estimate’s draws
  start from one state, past the PSA’s uniforms (and the study’s), so
  that a standard error does not depend on the other estimates; the
  session’s random numbers are restored. The seed is checked only when
  given or used, as
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  takes any seed [`set.seed()`](https://rdrr.io/r/base/Random.html)
  does. As in voi, the value of a draw is not floored at 0, which only
  rounding could take it below. The cross-check compares the posterior
  standard deviations of the fitted values with mgcv’s
  `predict(se.fit = TRUE)` (exactly for the line and the means; for the
  splines, to the precision of their penalties) and the standard errors,
  from 20,000 draws and from the default 1,000, with those of 20,000
  draws by voi’s `fitted_rep_gam()` and `calc_evppi()` on mgcv’s fits,
  within three Monte Carlo standard errors.
- **\[discuss\]:** (1) The standard errors show how far the samples
  determine the regressions, not the estimates’ bias, nor any doubt
  about the regression’s form (as voi says): in D106’s example, a study
  of 25 people gives 1.12 per person with a standard error of 0.46,
  where large PSAs give 0.03 to 0.21. (2) A group of five or more
  parameters (Gaussian process) has no standard error: voi documents
  none for its “gp” method, and drawing the fitted values of 5,000
  samples from their 5,000 x 5,000 posterior covariance would cost more
  than the fit. (3) The draws are fixed at 1,000 (voi’s default for the
  EVPPI; 500 for the EVSI), so a standard error has a Monte Carlo error
  of about 2%, more when the values are skewed. (4) A study’s uncertain
  costs (D107 \[discuss\] 2) could now use the EVSI’s standard error.
- **10.17b:** the app’s cards of the EVPPI and of a study each have a
  box *Standard errors (slower)*, off by default as they take up to ten
  times as long; the EVPPI card gains the report’s table. Tables give a
  column *Standard error*; plots draw lines across the EVPPI bars and
  bands around the EVSI and the ENBS, 1.96 standard errors either side
  (not below 0 for values of information), as the convergence plot draws
  its interval.
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take `evppi_se` (a study’s standard errors come with its result), and
  the methods give the method and what the standard errors show. The
  boxes are not saved with the model, as a test pins the analysis
  settings’ names (5.1 item 13).

### D109. A study’s uncertain costs — Adopted **\[discuss\]**

- **What:**
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) takes
  each of a study’s costs as a 95% interval (`setup_cost_range`,
  `cost_per_person_range`) around the cost given, and then gives, for
  each size, the standard deviation of the cost and of the ENBS and the
  probability that the study is worth its cost, that its ENBS is above 0
  (10.18). The print, the plot, the app’s card *Net benefit of a study*,
  the report and the methods show them.
- **Why:** a study’s costs are seldom known before it is planned, and a
  size with a positive ENBS may still have a fair chance of not being
  worth its cost; voi’s `enbs()` gives this probability (D107
  \[discuss\] 2, D108 \[discuss\] 4).
- **How:** a cost’s standard deviation is its interval’s width over 2 x
  1.96, that of a normal distribution’s 95% interval; the cost’s
  standard deviation at a size adds the setup cost’s and that of the
  cost per person times the people in the study (2n for a trial) as
  independent; the ENBS’s adds the population EVSI’s standard error,
  when it has one; the probability is that of a normal distribution
  above 0. The interval comes apart from the cost, which must lie within
  it, as a test refuses two numbers for a cost (5.1 rule). A result with
  known costs is unchanged. A probability is never shown as 100% or 0%
  unless it is (“\>99%”, “\<1%”). Checked against voi’s `enbs()`, exact,
  with each interval widened by 4 / 3.92 for voi’s divisor. voi reads
  the EVSI’s standard error from a column `sd` where its `evsi()` names
  it `se`, so that its own EVSI’s standard errors are left out, and
  multiplies it by the square of the population multiplier, which makes
  its standard deviation of the ENBS too large by that multiplier (1,000
  times for 1,000 people); with a population of one both agree.
- **\[discuss\]:** (1) The divisor: 3.92 makes the stated interval that
  of the normal distribution used for the probability; voi’s 4 gives
  standard deviations 2% smaller. (2) Costs are taken as normal,
  centered on the estimate, even when the interval is not symmetric
  about it; a gamma or log-normal distribution would suit skewed costs
  (voi works out log-normal moments but does not use them). (3) The
  probability mixes the costs’ uncertainty with the EVSI’s standard
  error, which measures how precisely the samples determine the
  regressions, not the EVSI’s uncertainty (D108 \[discuss\] 1), as voi
  does; without a standard error the EVSI is taken as known. (4) The two
  costs are taken as independent of each other and of the EVSI.

### D110. Cure models fitted with flexsurvcure — Adopted **\[discuss\]**

- **What:**
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  reads the mixture and non-mixture cure models of flexsurvcure’s
  `flexsurvcure()`, with any of its four links and with covariates on
  the cure fraction and on the other parameters, and writes the cure
  fraction’s parameter, the formulas of the survival and of the
  probability in a cycle, and the cure fraction’s formula of each
  covariate pattern (10.19). The cohort models’ formulas gain
  [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html). A fit with
  background hazards, a relative survival model, gets a warning.
- **Why:** cure models are a common choice for treatments that can cure
  (NICE DSU TSD 21). By formula (D55, D70) the cure fraction’s scale,
  its covariates and its correlations had to be copied by hand, which
  D74 removed for the other curves.
- **How:** a flexsurvcure fit is a flexsurvreg fit whose first
  parameter, theta, is the cure fraction, the location parameter,
  estimated on the scale of the link. The helper checks the link’s
  transform at a few values and keeps theta normal on that scale, under
  a name that says so (`os_logit_theta`), so that the PSA draws exactly
  the multivariate normal of `normboot.flexsurvreg()`; the formulas turn
  it into the cure fraction with the link’s inverse
  ([`plogis()`](https://rdrr.io/r/stats/Logistic.html), `exp(-exp())`,
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html), or as it is).
  Mixture: theta + (1 - theta) S(t); non-mixture: theta^(1 - S(t)); the
  probability in a cycle, 1 - S(t + h) / S(t), from two `surv_*()`
  values. [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) take a single value,
  so that they stay elementwise over the runs; a parameter inside them
  may be negative without the warning of D67. Checked against
  flexsurvcure 1.3.3: survival and cure fractions exactly, the PSA
  within 3 SE.
- **\[discuss\]:** (1) Theta’s name carries its link (`os_logit_theta`)
  where flexsurv calls it `theta`, as its value is a logit and not a
  share; a logit-normal distribution would let the parameter hold the
  cure fraction itself, but only for the logit link, and it would add a
  distribution to every part of PEx Easy. (2)
  [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) take one value and
  none of their location, scale or tail arguments, which a formula can
  write out (`pnorm((x - m) / s)`). (3) Background hazards give a
  warning, not a refusal: a relative survival curve is what a model with
  a life table needs, but taken as overall survival it overstates
  survival. (4) The identity link is read, although the PSA can draw its
  cure fraction outside 0 to 1: a value above 1, or below 0 in a
  non-mixture model, stops the model, but a mixture model runs with a
  value a little below 0 until its survival falls below 0, which can be
  after the time horizon;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns when more than 0.1% of the samples are below 0 (D67). (5) Cure
  models fitted in base R, for the app and the web version, are a later
  batch. flexsurvcure is not a dependency: the tests build its fits with
  flexsurv, and only the cross-check uses it.
- References: Amdahl J. flexsurvcure: Flexible Parametric Cure Models. R
  package version 1.3.3; 2025. Rutherford MJ, Lambert PC, Sweeting MJ,
  et al. NICE DSU Technical Support Document 21: flexible methods for
  survival analysis. 2020.
- **Answered (D143):** kept.

### D111. Cure models fitted in base R — Adopted **\[discuss\]**

- **What:** `pex_fit_survival(cure = "mixture")` or `"non_mixture"` fits
  the seven distributions as cure models with the logistic link, the
  group acting on the cure fraction and on the curve’s location (10.20);
  the app’s page *6a. Fit survival curves* offers them, so the web
  version fits them too. Each cure curve, fitted or read with
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  gains `cure_fraction`, the cure fraction of each covariate pattern
  with its 95% interval; a fit whose best values have a cure fraction
  below 0.0001 is listed as not converged, and
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  warns of a flexsurvcure fit at that limit (with the logistic,
  log(-log) or probit link: with the identity link, 0 is an ordinary
  value of the estimate; D122 warns of its draws). A group column or
  covariate named “survival”, “probability” or “cure_fraction”, the
  columns of the formulas, is refused in every fit, and one named
  “estimate”, “lower” or “upper”, the columns of `cure_fraction`, in a
  cure model.
- **Why:** D110 \[discuss\] 5. Without it, cure models needed R and
  flexsurvcure, which the app and the web version lack (D75, D77).
- **How:** each distribution gives its log density at the events and its
  log survival where needed, one source for standard and cure
  likelihoods; mixture S = theta + (1 - theta) S_u and non-mixture S =
  theta^(1 - S_u), theta = plogis(eta), in logs without overflow. Cure
  fits start from cure fits, as the standard ones (D75), the cure
  fraction from each group’s Kaplan-Meier tail, so that a cure curve
  fits at least as well as those it contains. The parameters and
  formulas are those of
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  for the same flexsurvcure fit
  (`flexsurvcure(Surv(t, e) ~ group, anc = list(<location> = ~ group))`).
  Checked against flexsurvcure 1.3.3 on four datasets: estimates within
  1e-5, standard errors within 1e-4 relative, log-likelihoods within
  1e-6 (41 fits); the standard errors against the Hessian of
  flexsurvcure’s log-likelihood by numDeriv’s Richardson extrapolation,
  since its own, from optim’s steps of 0.001, put a Gompertz shape per
  day’s up to 43% too low. Each of the 15 fits stopped ends in
  flexsurvcure with a cure fraction within 0.001 of 0.
- **\[discuss\]:** (1) The logistic link only, flexsurvcure’s default,
  whose estimate is unbounded; the others are read (D110). (2) The group
  acts on the cure fraction and on the location, so that groups differ
  as in the standard fits plus a cure fraction of their own;
  flexsurvcure’s default `~ group` acts on the cure fraction alone,
  which would make the groups share the curve of those not cured. (3) A
  fit whose best values have a cure fraction below 0.0001 is not
  converged: where the likelihood keeps rising towards 0 there is no
  maximum, flexsurvcure reports estimates far out (a logit of -14.7 with
  a standard error of 579), and a PSA would draw cure fractions anywhere
  between 0 and 1. The best values decide, not the first to pass below
  0.0001, so that a maximum just above it is kept; the fit stops early
  once its best values have a cure fraction below 1e-8 (on seven
  datasets, no fit that converges has best values below a cure fraction
  of 2.2e-4 on its way, nor more than 2.7 logits below its maximum). The
  crawl to 1e-8 costs time: veteran’s seven mixture curves take 1.4
  seconds rather than 0.06 with a stop at 0.0001. A fit with a cure
  fraction above it but an interval from near 0 to near 1 is kept, and
  its interval shows it. (4) One kind of curve per call: standard and
  cure curves are compared by fitting twice. (5) The report and the
  methods describe the model’s formulas, not the fit, so they have
  nothing new.
- References: Amdahl J. flexsurvcure: Flexible Parametric Cure Models. R
  package version 1.3.3; 2025. Rutherford MJ, Lambert PC, Sweeting MJ,
  et al. NICE DSU Technical Support Document 21: flexible methods for
  survival analysis. 2020. Lambert PC, Thompson JR, Weston CL, Dickman
  PW. Estimating and modeling the cure fraction in population-based
  cancer survival analysis. Biostatistics. 2007;8(3):576-594.
  <doi:10.1093/biostatistics/kxl030>.
- **Answered (D143):** kept.

### D112. Spline curves fitted in base R — Adopted **\[discuss\]**

- **What:**
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  also fits Royston-Parmar spline curves: `distributions` takes
  “spline\_”, “spline_odds\_” and “spline_normal\_”, k = 1 to 5 internal
  knots, on the hazard, odds or normal scale (10.21); the app’s page
  *6a. Fit survival curves* offers them (*Spline curves*, *Internal
  knots*), so the web version fits them too. A spline curve, fitted or
  read with
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  is labeled with its number of internal knots (“spline, hazard scale, 2
  internal knots”) and keeps its knots in `curve$knots`; a fit whose
  curve rises between events, or whose knots coincide, is listed as not
  converged, and
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  warns of a flexsurvspline fit whose curve rises.
- **Why:** NICE DSU TSD 21 recommends flexible curves where the standard
  ones do not follow the data’s hazard; without this, they needed R and
  flexsurv, which the app and the web version lack (D75, D77).
- **How:** the knots are flexsurvspline’s (the smallest and largest log
  event time and the log event times’ quantiles between them). The
  log-likelihood is a sum of terms concave in s and s’, which are linear
  in the estimates, so it has at most one maximum; BFGS with its exact
  gradient, then Newton steps with its exact Hessian, whose inverse is
  the covariance. Each scale starts from its spline with no knot, the
  Weibull, log-logistic or lognormal fit, so a spline fits at least as
  well. Between knots s’ is quadratic, so whether a curve rises is exact
  from three values per interval. The parameters and formulas are those
  of
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  for the same flexsurvspline fit. Checked against flexsurv 2.4.0 on
  four datasets, 1 to 3 knots on each scale (36 fits): knots identical,
  estimates within 7.4e-8, log-likelihoods within 2.3e-13, standard
  errors within 1.4e-8 relative, against flexsurv’s analytic Hessian
  inverted as it is (the standard errors flexsurv reports pass through
  Matrix’s `nearPD()`, which moves them by 1.1e-5 in one fit) and, on
  the normal scale, where flexsurv has none, against numDeriv in
  coordinates scaled by flexsurv’s covariance; the hazards equal
  `hsurvspline()`’s.
- **\[discuss\]:** (1) The names: one call fits several splines of a
  scale, so the number of knots is in the name; five knots at most keep
  the app’s choice short, and more crowd the event times. No knot is
  left out, as the spline is then the Weibull, log-logistic or lognormal
  curve. (2)
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)’s
  label of a flexsurvspline fit gains its knots, so that the same curve
  gets the same descriptions whether fitted here or with flexsurv. (3) A
  curve that rises between events at its best values is listed as not
  converged rather than kept with a warning: it is not a survival curve,
  and its probability of the event in a cycle where it rises is below 0,
  which stops a Markov model (ovarian, 5 knots on the hazard scale). (4)
  A group changes gamma0 only, as flexsurvspline’s `~ group`:
  proportional hazards on the hazard scale, proportional odds on the
  odds scale; groups whose curves differ in shape are fitted apart. (5)
  The knots are flexsurvspline’s defaults, not chosen by the user. (6)
  Each curve keeps its color by its place among the 22 names, so the
  palette’s eight colors repeat with a dashed and then a dotted line,
  and the Weibull and the spline with 3 knots on the hazard scale share
  orange.
- References: Royston P, Parmar MKB. Flexible parametric
  proportional-hazards and proportional-odds models for censored
  survival data, with application to prognostic modelling and estimation
  of treatment effects. Statistics in Medicine. 2002;21(15):2175-2197.
  <doi:10.1002/sim.1203>. Rutherford MJ, Lambert PC, Sweeting MJ, et al.
  NICE DSU Technical Support Document 21: flexible methods for survival
  analysis. 2020.
- **Answered (D143):** kept.

### D113. The web build names only the web version’s packages — Adopted

- **What:** the web build works again (10.22). It had stopped since 9.1
  (2026-12-12): `.pex_warden()` named WARDEN in code that renv scans,
  and the build refuses any mention of WARDEN or PExEasy (D44). Now
  `.pex_warden()` stops in the web version with the message of a
  simulation file (D86) and names no package; future’s functions (the
  *Cores* box, runs on several cores) are looked up by name with
  [`getExportedValue()`](https://rdrr.io/r/base/ns-reflect.html); the
  translation of `mvrnorm()` builds
  [`MASS::mvrnorm`](https://rdrr.io/pkg/MASS/man/mvrnorm.html) with
  [`call()`](https://rdrr.io/r/base/call.html). The build also refuses
  any package other than shiny, bslib, jsonlite and base R’s, and a test
  reads the PEx Easy files’ tokens for the same names.
- **Why:** the build bundles each package the code names. Past the
  WARDEN check it bundled future (with globals, listenv, parallelly and
  codetools) and MASS, which the web version never loads; MASS has no
  WebAssembly build, so every start logged a preload error. The tests
  sourced the files without the package but did not scan them as the
  build does, so nothing failed until a build.
- **How:** the desktop calls the same functions, looked up by name;
  future and MASS stay in Imports for WARDEN’s code. A browser
  walkthrough of the web version (start in 22 to 25 s; no console error)
  ran the base case, the one-way analysis, scenarios with their budget
  impact, a PSA with its budget impact, a PSA of a scenario, the EVPPI
  and EVSI with standard errors, the ENBS with uncertain costs,
  calibration, subgroups from a pasted table, standard, cure and spline
  fits placed in a model, the report, the methods, the results and R
  script downloads, a file saved and opened, a link opened and a damaged
  one refused, and the refusal of a simulation file. Each analysis took
  1.3 to 5 s in webR.

### D114. Problems in WARDEN’s distribution helpers — Open **\[discuss\]**

- **What:** WARDEN’s helpers that draw random numbers
  (`R/calculator_f.R`, with
  [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md)
  of its compiled code) have a test file (10.25), against base R,
  flexsurv and closed forms. Most are right; these are not:
  1.  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
      with “norm” or “mvnorm” draws around `coef1 - beta_tx`, and
      `beta_tx` is 1 unless given: `draw_tte(n, "norm", 10, 1)` draws
      around 9. WARDEN’s tests call `draw_tte(1, 'norm', 0, 0.1)` for
      values around 0, comparing the function with itself.
  2.  `beta_tx` acts in opposite directions: 0.5 doubles the median time
      with “exp”, “lnorm” and “gamma” (and lengthens it with “weibullPH”
      and “gompertz”, a hazard ratio) but halves it with “weibull”,
      “llogis” and “gengamma”. Its page says “e.g., a HR if used in an
      exponential”.
  3.  With a negative shape (a share never has the event),
      [`rcond_gompertz()`](https://pexeasy.ipen.page/reference/rcond_gompertz.md)
      and
      [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md)
      give NaN for that share, where flexsurv gives Inf, and
      [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md)
      draws only among those who have the event, never Inf (82% should
      be, in the test’s curve). With shape 0, the conditional Gompertz
      functions give NaN, where flexsurv gives the exponential.
  4.  [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md)
      and
      [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md)
      with a standard error of 0 give 0.5 whatever the mean;
      [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
      gives the mean, with the warning “NaNs produced”.
  5.  [`rdirichlet_prob()`](https://pexeasy.ipen.page/reference/rdirichlet_prob.md)
      keeps the means of each row, but its draws do not have the
      standard errors given (0.021 for 0.07 in its own example, whose
      rows sum to 0.9, 1.2 and 0.9: its columns sum to 1). A Dirichlet
      distribution cannot match a standard error for every cell, so the
      argument is an approximation that its page does not state.
  6.  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md):
      with `theta`, the same seed gives other draws (the gamma rates are
      drawn before the seed is set); without `theta`,
      `return_ind_rate = TRUE` fails (“object ‘rate_par’ not found”).
      The skipped test expects each patient’s rate, the one given, as
      `ind_rate` without `theta`: the fix could choose another.
  7.  Help pages:
      [`pcond_gompertz()`](https://pexeasy.ipen.page/reference/pcond_gompertz.md)
      returns the probability of the event by the time, not the survival
      probability its page names;
      [`cond_dirichlet()`](https://pexeasy.ipen.page/reference/cond_dirichlet.md)
      returns the conditional means as one vector, not the “List of
      length 2” its page names.
- **Why:** PEx Easy’s PSA uses
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md),
  with standard errors above 0
  ([`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses others), which the tests find right. Simulation formulas can
  call the others. Problems 1 and 2 bias results silently in a formula a
  user would write; 3 (NaN) and 6 stop the simulation or give an error,
  but
  [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md)
  in 3 is silent; 4 and 5 need inputs that are rare.
- **How:** WARDEN’s code stays as it is (D81, D82). The tests of
  problems 1, 3, 4 and 6 hold what is right and are skipped with the
  reason “D114 \[discuss\]”, so that a fix is checked by removing the
  skips. PEx Easy protects its users from 1 and 2:
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about the items and reactions of a simulation that draw from a
  normal distribution with
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
  without `beta_tx`, and the help of simulation formulas says what
  `beta_tx` does for each distribution, with an example of a hazard
  ratio given to “weibullPH”.
- **\[discuss\]:** (1) fix them in the included WARDEN code (1, 3, 4 and
  6 change results; WARDEN’s own tests call
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)’s
  normal on both sides of their comparisons, and Gompertz functions only
  with positive shapes), which loses the exact agreement with WARDEN on
  CRAN for models that use these functions; (2) keep WARDEN’s code and
  PEx Easy’s safeguards as they are; (3) tell WARDEN’s author, as WARDEN
  2.0.6 itself behaves so (with D103). For 2, a fix would change what
  `beta_tx` means for some distributions: a decision for WARDEN’s author
  rather than for PEx Easy.
- **Answered (D143):** corrected in PEx Easy’s copy, each change listed
  in `inst/COPYRIGHTS`, and reported to WARDEN’s author (A2).
- **Done (11.28, D170):** problems 3, 4, 6 and 7 corrected, 2 and 5
  described in the help; problem 1 waits for the user’s leave to remove
  the test of
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  warning (D170 point 1).

### D115. Problems in WARDEN’s changing curves — Open **\[discuss\]**

- **What:** WARDEN’s compiled helpers for curves that change over time
  (the conditional quantiles `qcond_*()`,
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md),
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)) have
  a test file (10.26), against stats, flexsurv and closed forms. The
  conditional quantiles and
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)’s
  formulas are right (to 1e-15); these are not:
  1.  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      moves the luck to the current time, then takes the time left from
      the previous step’s time (`src/condq.cpp`:
      `residual_tte = qcond_s(luck, a_curr, b_curr, time - dt, surv_prev_dt)`).
      Only “exp” is exact (its hazard does not depend on the time). For
      the others the time is off, even with parameters that never
      change: later where the hazard rises at the event, earlier where
      it falls. With constant parameters and dt = 1 (48 quantiles from
      0.01 to 0.95), the mean error is 0.6% to 1.3% of the mean time
      (Weibull shape 1.5: +0.064 years; shape 0.7: -0.088; normal mean
      10, SD 3: +0.128), one time up to 0.68 years; with dt = 0.5, about
      a quarter; with dt = 0.1, the default, 20 to 100 times less than
      with dt = 1. With parameters that change at the steps of dt, the
      time differs in the same way from that of the curve with those
      steps. The same line with the current time, and the survival there
      under the new parameters, gives the exact time (an R version of
      the loop with that change passes the skipped tests).
  2.  A time later than `max_time` (default 100) comes back as
      `max_time`, as WARDEN’s help says, but not within the first step:
      with `max_time` less than dt after `start_time`, a later time
      comes back as it is. A `max_time` below `start_time` gives a time
      before `start_time`, and one of 0 or below gives events at that
      time.
  3.  WARDEN changes a curve at an event with two calls, the first
      stopped at `max_time`. When the steps of dt do not land on
      `max_time` exactly (ten steps of 0.1 make 0.99999999999999989),
      the first call returns the luck of a later time than its time, and
      the second call’s time is early by up to dt (3.4667 for 3.5667
      with dt = 0.1 and `max_time = 1`).
  4.  A dt of 0 or below (or not a number) makes
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      loop for ever: R hangs. So can a `max_time` of Inf, where the
      hazard falls to 0. A million steps take about half a second for
      each call (dt = 0.0001 over 100 years).
  5.  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)
      reads past the end of `prevsurv` or `cursurv` when they are longer
      than 1 but shorter than `luck` (Rcpp warns “subscript out of
      bounds”; the values are wrong), and gives one value per luck
      whatever their length; the conditional quantiles refuse such
      lengths.
  6.  WARDEN’s tests of
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      use dt = 0.001 to 0.01, where the error of 1 is tiny, with a
      tolerance of 1%; the block “30x faster” compares
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      with itself.
  7.  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      takes any luck and any values of `a` and `b` (10.36’s probes).
      Some give, without a word, a time the curve does not give: a rate
      of Inf of “exp” gives the start time; a shape of 0 of “gamma” the
      start time and a rate of 0 `max_time`; a standard deviation of 0
      of “lnorm” or “norm” about the median plus dt; a shape of -1 of
      “weibull”, “weibullPH” or “llogis” the start time; a negative
      scale of “weibullPH” a time after the start, with its luck at the
      bound. Others give a time before the start or NaN, on which the
      engine stops in its own words. A Gompertz shape of 0, which R and
      flexsurv take, gives NaN for every luck, and a negative one NaN
      for the luck of the patients whom the curve never reaches. Text or
      a list gives “Not compatible with requested type”, and aborts R
      where the package is built with `-UNDEBUG`, as
      `devtools::load_all()` builds it; a logical or a factor is taken
      as a number. A luck below 0 gives a time before the start, and one
      of 1 or above `max_time`, but a finite time for “gompertz”.
  8.  The times of the steps are sums of dt (`time += dt`, as in 3):
      with dt = 0.1 they fall below whole years 1, 5 to 18 and 76 to
      100, reach 19 exactly and fall above 2 to 4 and 20 to 75, so a
      formula that changes at a whole year can change a step late or
      early, and even “exp” is off (`floor(at)` changes at 5.1: 7.654
      for 7.554, with a rate of 0 before year 5 and 0.2 after it and
      luck 0.4); a dt of 1, 0.5 or 0.25 adds up exactly. With a normal
      curve,
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      takes the luck as conditional on survival to `start_time` (0): its
      time is that of the normal truncated at 0, not the plain quantile;
      the skipped test expects it.
- **Why:** PEx Easy’s simulation formulas can call all of these; its
  example `warden_no_cycles` calls
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) with
  “exp”, which is exact. A user’s formula with another distribution and
  a yearly dt (as the help’s example of “exp” suggests) would bias the
  times silently (1); a dt of 0 would freeze the app (4); a value
  outside a curve’s range would give a wrong time without a word, and
  text a crash in development (7). PEx Easy keeps only the time of
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md), so
  its formulas cannot chain two calls (3).
- **How:** WARDEN’s code stays as it is (D81, D82). The tests of
  problems 1, 3, 4 and 5 hold what is right and are skipped with the
  reason “D115 \[discuss\]”. PEx Easy’s checks refuse a
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) whose
  `dt` is 0 or below, whose `max_time` is 0 or below or Inf, whose
  `start_time` is below 0 or not before `max_time`, or with more than a
  million steps from `start_time` to `max_time`: numbers written in the
  formula before the run, other formulas as they run (the translated
  code evaluates them once, checks them with the same code, then calls
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)).
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about a
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) with a
  distribution other than “exp” and a `dt` above 0.1, or a `dt` that is
  not a number. The help says that a later time comes back as `max_time`
  if `max_time` is at least dt after `start_time`, and that only “exp”
  is exact, where `a` and `b` change at the steps (8). PEx Easy also
  checks
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)’s luck
  (0 or more and below 1) and its `a` and `b`: one finite number each;
  the means of “lnorm” and “norm” any; the rates of “exp” and “gompertz”
  and the scale of “weibullPH” 0 or more (a hazard of 0 until the
  formula changes it); the others above 0, a Gompertz shape too (7).
  Numbers are checked before the run, other formulas as they run: the
  luck, and `a` or `b` given by a name, at each call, other formulas of
  `a` and `b` at each step, in the functions WARDEN calls (10.36). The
  check of a step calls only
  [`is.finite()`](https://rdrr.io/r/base/is.finite.html) and compares,
  as each function it calls is looked up through WARDEN’s environments;
  it adds about 1 µs to the step (7% to the run of `warden_no_cycles`,
  39% with dt = 0.1), and several values stop the run with R’s message.
  Text that reaches WARDEN’s other compiled functions (a time scheduled
  as text,
  [`qcond_exp()`](https://pexeasy.ipen.page/reference/qcond_exp.md),
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)) is
  refused in PEx Easy’s words since 10.38 (D125).
- **\[discuss\]:** (1) fix them in the included WARDEN code (1: one
  line; 3: a last step that ends at `max_time`; 4: refuse a dt of 0 or
  below; 5: check the lengths as the conditional quantiles do; 7: check
  the values, and take a Gompertz shape of 0 or below; 8: steps of
  `start_time` + k × dt), which changes
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)’s
  times for distributions other than “exp”, so models that use them no
  longer agree exactly with WARDEN on CRAN; (2) keep WARDEN’s code and
  PEx Easy’s safeguards as they are; (3) tell WARDEN’s author, with D103
  and D114; (4) for 8 without changing WARDEN, PEx Easy rounds the time
  it passes to the formulas of `a` and `b` (to 1e-9 years).
- **Answered (D143):** corrected in PEx Easy’s copy, each change listed
  in `inst/COPYRIGHTS`, and reported to WARDEN’s author (A2).
- **Done (11.29, D171):** problems 1 to 5, 7 and 8 corrected in
  PExEasy’s copy; the Gompertz shape of 0 or below is refused rather
  than taken, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  warning of problem 1 stays until the user agrees to remove it and its
  test (D171 points 1 and 2).

### D116. Problems in WARDEN’s results summaries — Open **\[discuss\]**

- **What:** WARDEN’s summaries of the results of
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)
  (`R/results_summary_f.R`) have a test file (10.27), with results built
  by hand. The summaries of one simulation, the means and intervals of
  costs and effects over simulations, the long format of the analyses,
  the EVPI and the print method are right; these are not:
  1.  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
      counts a sample only where its largest net benefit is above 0
      (`ifelse(max(nmb) > 0, ..., NA)`), and one sample whose net
      benefits are all 0 or below gives every arm a probability of 0 at
      that threshold (noted in D86, 9.10). At a threshold of 0 every arm
      gets 0, where the arm that costs least in every sample should get
      1: the curve is the probability that each arm has the largest net
      benefit, whatever its sign. WARDEN’s uncertainty article draws its
      curves from 0, where they start at 0 for both arms, and calls the
      same curves drawn as steps a frontier, which is one line: the
      probability of the arm with the largest expected net benefit.
  2.  [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
      and
      [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
      give as the ICER and ICUR the mean of each simulation’s ratio
      (5,833 for 5,375 in the test; 18,083 for 9,873 in a probe whose
      incremental QALYs cross 0), and as their intervals the percentiles
      of the ratios. The ratio of the mean incremental costs to the mean
      incremental effects is the estimate that follows from the theory,
      and ratios whose denominator can be 0 or change sign have no
      meaningful mean or percentiles, which is why net benefit is used.
      The INMB, a mean of differences, is right.
  3.  An arm that is not in the results stops
      [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md),
      [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
      and
      [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
      with “missing value where TRUE/FALSE needed”, which does not name
      it.
  4.  With `continue_on_error = TRUE`,
      [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)
      leaves a failed simulation as NULL:
      [`extract_psa_result()`](https://pexeasy.ipen.page/reference/extract_psa_result.md)
      numbers the simulations after it one lower, and if the first
      simulation failed,
      [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
      and
      [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
      stop with “cannot detect results structure”, and
      [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
      and
      [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
      without `interventions` with an error of dplyr. And
      [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
      takes the number of simulations of the first analysis for every
      analysis (`for (sim in 1:length(out[[1]]))`): an analysis with
      more (the first’s last simulation failed) has its increments,
      ICERs and INMB summarized over that number only, silently (dcosts
      -1,750 for -3,825 in a probe); one with fewer, or whose first
      simulation failed, stops with “subscript out of bounds”.
  5.  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
      and
      [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
      with a single threshold stop with “Names repair functions can’t
      return `NA` values.” (the matrix of net benefits keeps its
      transposed shape when it has one column).
  6.  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
      gives each threshold’s EVPI once for each sample and arm (24 rows
      for 3 thresholds, 4 samples and 2 arms).
  7.  [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
      and
      [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
      show “NaN (NA; NA)” in the reference arm’s column for the ICER,
      ICUR and INMB (the mean of no values), where
      [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md)
      shows NA. The increments are the reference arm’s over each arm
      (`arm`, the first arm unless given), and the INMB in an arm’s
      column is the reference’s against that arm: a convention, the same
      in the three summaries, that the tests pin.
- **Why:** PEx Easy does not call these functions: not its app, not its
  analyses ([`summary()`](https://rdrr.io/r/base/summary.html) of a PSA
  gives the ratio of the mean increments and no interval for it;
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) counts
  the largest net benefit, above 0 or not;
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) gives
  one value per threshold), and not its scripts for WARDEN, which print
  the totals. Users who call them in R, as WARDEN’s articles do, get 1,
  2, 6 and 7 silently, and so the renumbering and the shorter summaries
  of 4; the other cases stop with an unclear error.
- **How:** WARDEN’s code stays as it is (D81, D82). The tests of
  problems 1 to 6 hold what is right and are skipped with the reason
  “D116 \[discuss\]”; the test of 2 checks only the point estimate.
  Tests of 7 and of
  [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)’s
  analyses of other lengths, from the code review, wait for permission
  (`progress.md` 5.1, item 39). The cross-check compares
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) with
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) only
  where every sample’s largest net benefit is above 0 (9.10).
  References, according to PubMed: Stinnett and Paltiel 1997
  (<https://doi.org/10.1177/0272989X9701700414>) on the ratio of means;
  Briggs and Fenn 1998
  (<https://doi.org/10.1002/(sici)1099-1050(199812)7:8>\<723::aid-hec392\>3.0.co;2-o)
  and O’Brien and Briggs 2002
  (<https://doi.org/10.1191/0962280202sm304ra>) on ratio statistics and
  net benefit; Fenwick, Claxton and Sculpher 2001
  (<https://doi.org/10.1002/hec.635>) on the curves and the frontier of
  several arms.
- **\[discuss\]:** (1) fix them in the included WARDEN code (1: count
  the largest net benefit whatever its sign; 2: the ratio of the mean
  increments, with no interval or that of the INMB; 3: name the arm; 4:
  keep the simulations’ numbers, start from the first that ran, and
  summarize each analysis over its own simulations; 5: keep the matrix’s
  shape; 6: one row per threshold; 7: NA), which changes what WARDEN’s
  articles show (the curves at low thresholds, the ICERs of PSAs); a fix
  of 1 also changes a running test of PEx Easy that states it (WARDEN’s
  uncertainty article in `test-pex_des_f.R`:
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) gives
  0 where a sample’s net benefits are all 0 or below), which would then
  compare the curves at every threshold (5.1, item 39); (2) keep
  WARDEN’s code as it is, PEx Easy’s analyses being unaffected;
  3.  tell WARDEN’s author, with D103, D114 and D115.
- **Answered (D143):** corrected in PEx Easy’s copy, each change listed
  in `inst/COPYRIGHTS`, and reported to WARDEN’s author (A2).
- **Done (11.30, D172):** problems 1 to 7 corrected in PExEasy’s copy
  (the ratio with no interval, “7,167 (NA; NA)”); the seven skipped
  tests run, and `test-pex_des_f.R` compares
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) with
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) at
  every threshold (5.1, item 39).

### D117. An automated check of the web version — Adopted **\[discuss\]**

- **What:** `Rscript tools/check_pexeasy_web.R [appdir]` (10.28) builds
  the web version (or takes one already built, such as `docs/app`),
  computes with the package what the app should show, and runs
  `tools/check_pexeasy_web.js`, which serves the app on this computer
  only and drives it in headless Chromium (Playwright), as a visitor
  would: the start and the welcome dialog; HIV’s and THR’s ICERs; the
  one-way analysis with its tornado diagram; a PSA of 200 samples with
  the example’s seed, whose summary must be R’s, with the plane and the
  curves; the report, the methods and a model saved; another model
  opened, then the saved one again, each with its PSA samples and
  without the app asking first, as the changes were saved; a simulation
  file refused; a link opened in a new page. A console error, a page
  error or a request to another host fails it as soon as it happens;
  each step ends with a quiet second, so that one that comes just after
  a step fails that step. The first failure stops it, with the step,
  what was expected and what was found, and exit status 1. On the
  current build every step passes in about 70 s (23 s of them for webR
  to start), after a build of 25 s.
- **Why:** the web version stopped building in 9.1 and no check failed
  until 10.22 (D113): the tests run the R code, not the page. Comparing
  with R, not with fixed numbers, keeps the check true as the code
  changes and makes D44’s “same results” repeatable: webR computes what
  R computes (the check compares the values as shown, so differences in
  the last binary digit, D44, do not count). The rule on hosts checks
  D44’s bundling (no package repository at run time) and D43’s promise
  that models never leave the visitor’s computer.
- **How:** Node 18 or later and its Playwright package with Chromium are
  dev tools outside the R package (`tools/` is not built), as for the
  walkthrough of 10.22; no R package is added (pkgload, which loads the
  package for the expected values, comes with devtools and testthat).
  One view is checked, as the views differ only in what the page shows
  (D85). Broken copies of the build fail at their step, with their
  message: every number shown 1% larger at HIV’s ICERs (“6,339” for R’s
  “6,276”, after the two minutes the check waits for R’s value); an R
  error at the start within 15 s, with R’s message; an image from
  another host at once; a changed refusal at the refusal, after the
  wait, with the text shown; saving that leaves the model marked unsaved
  at the next model opened; an error 0.3 s after the last step’s table
  at the end of the quiet second (without it, the check passed). A run
  without the quiet second also found a race in the app: a default
  choice stored as the user’s (10.29). A missing Playwright, a folder
  without the app and an incomplete file of expected values give their
  messages. Neither script has a testthat test: they are not in the
  package, and the check is its own test, verified as above (as
  `tools/pex_crossvalidate.R` is by its agreements). The code review
  (10.28) added the quiet second, the PSA samples and the failure when
  the app asks before replacing a model whose changes were saved.
- **\[discuss\]:** (a) The tools: the check needs Node 18 or later, its
  Playwright package with Chromium, and pkgload (which comes with
  devtools), none of them a dependency of the package; a browser driver
  in R (chromote, a new Suggests) would replace Node and Playwright but
  still need Chromium. (1) Keep Node and Playwright, as now; (2) move
  the check to chromote. (b) Running the check in the pkgdown workflow,
  between the web build and the deployment, so that a broken web version
  is never published. It adds a few minutes to each run of the workflow,
  which would also install Playwright and Chromium
  (`npm install -g playwright`,
  `npx playwright install --with-deps chromium`) and load the package
  (compiling WARDEN’s C++). (1) Add it; (2) keep it a step to run by
  hand before merging into `main`, as now.
- **Answered (D143):** the website’s workflow runs the check before each
  publication (a merge into `main`), not on everyday work (later).
- **Done (`progress.md` 11.3):** with Node and Playwright, as now (a),
  the website’s workflow runs the check on `docs/app` after the web
  build and before the deployment, for pushes to `main`, releases and
  runs by hand, not for pull requests; a failing check stops the job, so
  the website keeps its last checked version.
- **Extended (`progress.md` 11.6, D147’s E5, E6 and E8):** the check
  takes a browser engine (`chromium`, the default, `firefox` or
  `webkit`, Safari’s), and `check_pexeasy_web.R` takes `--browsers=`,
  runs the check in each engine in turn, even after a failure, and
  passes only if every engine passes. The website’s workflow installs
  the three engines and runs the check in each, on pull requests too;
  only the deployment skips pull requests. Playwright does not report
  the requests of Shinylive’s service worker in Firefox and WebKit, so
  there the rule on other hosts does not see them; the run in Chromium
  does. The first run in Firefox and WebKit is on GitHub, at the trial
  pull request (11.9): this container has only Chromium.
- **Changed (`progress.md` 11.16, item 13):** an error of a document
  that the page has since left is reported but not counted. Shinylive
  reloads a new visitor’s first document once its service worker is
  ready, and Firefox and WebKit report the download of the app’s files
  that the reload cuts off as an error of that document (the trial pull
  request’s checks). Each error keeps the number of the page’s
  navigations, and a later navigation that opens a document leaves it;
  the check waits up to 15 s for that before it fails. An error of the
  document on show still fails the check, as does any request to another
  host. The user’s answer of 22 December 2026: “Do all the things for
  release except big checks”, to the question that asked for this rule.

### D118. The app’s own values coming back are not edits — Adopted

- **What:** (10.29) Each input whose observer changes the model or its
  analysis settings keeps the values the app put there while the
  browser’s reports of them may still come, oldest first, with the
  number of the flush that sent them (`expect_echo()`). A report of one
  of them is the app’s own: it is forgotten with the older ones and
  changes nothing (`is_echo()`, first in each of those observers). Any
  other report is the user’s edit, after which all are forgotten, so
  that the model follows what the input shows. After each flush that
  kept a value, R sends its number (“pex-sync”); `pex-app.js` answers it
  in the input `pex_sync`, and the values of the flushes up to the
  number answered are forgotten. `.pex_input_key()` gives the text
  compared, the same for the value put and the value reported (numbers
  to 10 significant digits, as shown; several values sorted). The inputs
  are the name, description, type and settings, the comparator, and the
  12 number boxes, 4 selects, grid size and cost categories of the
  analysis settings, where the kept values replace 8.2’s `shown_choice`;
  the grids report only the user’s edits, and the selects that only
  choose what is shown change nothing that stays.
- **Why:** each time the app shows a model (opened, undo, redo, the fit
  page), it puts the model’s values in these inputs, the browser reports
  each new value back, and the observers took a report that differed
  from the model for an edit. A report comes late when the app shows
  another model before the browser has reported the previous one’s
  values: a model opened just after the app starts, or while the app is
  busy, as webR often is. 10.28’s check found it in webR, as default
  analysis choices saved as the user’s; a probe of the desktop app that
  opened HIV as soon as the app connected found HIV marked as changed 3
  times in 3, with 8 Undo steps through broken versions of it (named
  “New model”, a horizon of 60 years, no comparator), which undoing a
  later edit would reach. `shown_choice` compared a report with the last
  value shown only.
- **How:** the browser cannot say which reports are the app’s, and the
  app cannot know which will come: Shiny’s client sends a value only
  when it differs from the last one sent, and only the last of the
  values it applies together, so reports are skipped; hence the older
  values forgotten with the one reported, and the numbers, which forget
  values whose reports never come. A custom message leaves at once and
  input values at the end of the flush, so the number is sent from
  `session$onFlushed()`. The client handles messages in order and an
  input reports a value while the client applies it, so the answer
  follows those reports, and priority “event” sends it with the reports
  still waiting; the observer of the answer runs last (priority -100),
  after those of the reports that came with it. A box updated while the
  user types in it reports when the user leaves it
  (`updateOn = "blur"`), after its value is forgotten: the report is the
  user’s edit, or the model’s own value, which changes nothing. The
  cycle length and its unit have an observer each, so that each drops
  its own reports. Telling the user’s actions apart in the browser
  (focus, clicks) would depend on selectize’s internals and would not
  run in `testServer()`. Four new tests: `.pex_input_key()`; the late
  reports of THR’s and then HIV’s values after HIV is opened change
  nothing; an edit makes the later reports edits; the answer forgets the
  flushes up to its number. The desktop probe then found HIV clean 3
  times in 3 (nothing to undo or save, no analysis choice stored), and
  edits, Undo and Redo work as before. The web check (D117) now fails
  when a model opened leaves, after a quiet second, a step to undo or a
  change to save, or when the model saved has other analysis settings
  than R’s. It passes on the new build, as does a copy that runs its
  steps back to back, which fails on the build of 10.28 at once
  (“opening the model left a step to undo”, at HIV). The code review
  (10.29) found two more ways to it. The weight box, sent only when it
  does not show the model’s weight, compared that weight with the input,
  which lags behind the box while values are kept: a Redo 5 to 50 ms
  after an Undo left the box on “Equal weights” for a model weighted by
  AGE (a browser probe, 3 delays of 3); the box is now also sent while
  values are kept for it. A text box drops line breaks and a text area
  writes them as “”, so a model with a line break in its name or “” in
  its description was marked as changed when opened (older than 10.29):
  each now gets the text the browser will report. What stays: an edit to
  exactly a value still kept for the input, made before the browser
  answers the flush, is taken for the app’s own; the browser answers a
  flush as soon as it applies it, and a user acts on a value once it is
  shown, so this needs an action within that instant.

### D119. Decision trees — Adopted **\[discuss\]**

- **What:** `type = "decision_tree"` (10.30a in R, 10.30b in the app;
  two tests written before trees use `"tree"` as a type that does not
  exist, and the whole name says what the model is): one tree for all
  the strategies, in `nodes` (name, description, parent), with each
  node’s probability and values in `node_values` (strategy, node, value,
  formula; a row without a strategy is for every strategy). Everyone in
  a strategy starts at the root; each other node has the probability of
  its branch from its parent (`C` for one minus its siblings’, a missing
  one 0, with a warning); costs, QALYs and life years count for everyone
  who reaches their node. No cycles, no discounting. The results add
  `paths`: each pathway’s probability and its cost, QALYs and life years
  per person. Every analysis that varies parameters works, and the
  budget impact counts a tree’s costs in the year people start; what
  needs time or states is refused.
- **Why:** the roadmap’s item 2 (section 6 of progress.md); trees are
  how acute episodes, tests and screening are modelled, and they are
  often what happens before a Markov model (D97, D98).
- **How:** an evaluator of its own behind `.pex_engine()`: the
  probability of reaching each node, parents first, for all runs at
  once, and expected values as sums over the nodes. Validated against
  rdecision 1.3.1 (installed for the cross-check only, as heemod, hesim
  and dampack): its vignettes DT00, DT01 (Briggs et al.’s Box 2.3, after
  Evans et al. 1997; `pex_example("migraine_tree")`) and DT02 (Jenks et
  al. 2016), with their one-way analyses and thresholds.
- **App (10.30b):** three build steps in the places of the other types’
  steps: 3. Tree (the nodes and the diagram) for the states, 6.
  Probabilities (each strategy’s branches, beside its diagram) for the
  transitions, and the page of costs and utilities, titled 7. Costs and
  effects for a tree, whose cost categories grid serves every type. A
  node’s parent is chosen from the saved nodes. Renaming or deleting a
  node, strategy, cost category or parameter carries the node values as
  D27 and D61 carry the values of states. The steps, settings and cards
  that need time or states are hidden (the settings’ values are kept for
  a switch back); the results add a card Paths. The new-model dialog
  builds a tree’s outline, the last branch with `C`. The web version
  opens trees, which run in base R, and its check (D117) opens the
  migraine tree. One grid for the probabilities and the values, as the
  report lays them out, was rejected: probabilities are best entered
  beside the diagram, as transitions are. The grid follows a renamed
  node in the column Branches from itself, and the server’s answer to
  the edit (`echo`, the edit’s number) sends only the columns, so the
  grid is not drawn again while the user types in it. Every push of a
  grid’s rows is numbered and the grid sends the number with its edits:
  the server refuses an edit of rows that a later push has replaced, as
  it refused an edit of a transition matrix whose structure had changed,
  rather than put it in the wrong rows.
- **\[discuss\]:** (1) One tree shared by the strategies, rather than a
  tree each (TreeAge, Amua, rdecision): strategies that meet different
  events take a probability of 0 for the branches they lack. (2) QALYs
  are entered per node, as numbers of QALYs (a day of utility 0.9 is
  `0.9 / 365.25`), not as a utility and a duration as rdecision’s end
  nodes take them; life years likewise. (3) No discounting or time in a
  tree: a long-term value is entered as it should count; rdecision can
  discount an end node’s QALYs over its duration. (4) Decisions after
  chance events (rdecision’s DT03) are not drawn: each combination of
  choices would be a strategy. (5) A node without a probability in a
  strategy has 0 there, with a warning, as a missing transition is 0.
  6.  rdecision (GPL-3) is a dev tool for the cross-check, not a
      dependency.
- References: Briggs A, Claxton K, Sculpher M. Decision Modelling for
  Health Economic Evaluation. Oxford University Press; 2006 (chapter 2).
  Evans KW, Boan JA, Evans JL, Shuaib A. Economic evaluation of oral
  sumatriptan compared with oral caffeine/ergotamine for migraine.
  PharmacoEconomics. 1997;12(5):565-577.
  <doi:10.2165/00019053-199712050-00007>. Jenks M, Craig J, Green W,
  Hewitt N, Arber M, Sims AJ. Tegaderm CHG IV securement dressing for
  central venous and arterial catheter insertion sites: a NICE medical
  technology guidance. Appl Health Econ Health Policy.
  2016;14(2):135-149. <doi:10.1007/s40258-015-0202-5>. Sims A, Fairbairn
  K, Cognigni P. rdecision: decision analytic modelling in health
  economics. R package version 1.3.1.
- **Answered (D143):** kept.

### D120. Small values with enough decimals — Adopted **\[discuss\]**

- **What:** (10.31) Each set of values that are not money (a column of
  QALYs or life years, an outcome of a simulation across strategies, the
  increments of the summary’s sentences) is shown with its usual
  decimals (3, or 4 for standard errors and each cycle’s values), or
  with more when its smallest value needs them to show two significant
  digits. Only the values of at least a hundredth of the largest of the
  set, and of at least 1e-9, count. Money, probabilities and events per
  patient keep their decimals.
- **Why:** a decision tree’s QALYs per event are small: the migraine
  tree’s 0.00114 and 0.00055 both showed as 0.001, beside an increment
  of 0.001 (0.00059) and an ICER of 29,383 from the exact values, and
  its PSA showed “0.001 (0.001 to 0.001)” for both strategies.
- **How:** `.pex_small_digits()` gives the decimals of a set,
  `.pex_fmt_small()` formats a column with them, `.pex_fmt_rows()` a
  column whose rows hold different outcomes and `.pex_fmt_interval()` a
  PSA’s means with their intervals; the tables of the app, the report,
  the methods file and the print methods use them. A value that rounds
  to zero shows as 0, not as -0.000 (`.pex_fmt()`). The threshold keeps
  a value near 0 beside larger ones (a PSA interval that crosses 0, the
  last cycles of a lifetime) from giving its whole column 6 decimals;
  values below 1e-9 are rounding errors. The examples’ base-case tables
  keep 3 decimals, but the tree’s; THR’s column of differences by state
  takes 4 (-0.0097 rather than -0.010). Significant digits for each
  value were rejected (a column would mix decimals), and so was a rule
  on the largest value of a set (two significant digits show the tree’s
  QALYs as 0.0011 and 0.0006; three change every increment below 0.1).
- **\[discuss\]:** (1) Costs keep whole units, so the tree’s costs per
  attack, 22.06 and 4.71, show as 22 and 5, its increment as 17 beside
  the ICER from 17.34, and its PSA’s costs as “22 (22 to 22)”: costs
  whose largest value is below 100 could show cents. (2) The paths table
  keeps 4 decimals until its frozen test changes (5.1 item 47).
- **Answered (D143):** costs get two decimals when a column’s largest
  cost is below 100, and the paths table follows (test change 47, A1)
  (later).
- **Built (11.40):** `.pex_cost_digits()` and `.pex_fmt_cost()`: a set
  of costs whose largest is above 0 and below 100 shows cents, in the
  tables of costs and increments, costs by category and by state (one
  set for the table), a PSA’s means and intervals, subgroups and
  scenarios, and the summary’s cost difference. **\[discuss\]** ICERs,
  net benefits, thresholds, budgets and a simulation’s outcomes keep
  whole units.

### D121. Curves from published parameters — Adopted **\[discuss\]**

- **What:** (10.32)
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  builds a survival curve from a distribution and its parameters, named
  and parametrized as in flexsurv, with their time unit, the clock of
  the formulas and optionally the covariance matrix of the estimates;
  also spline curves and cure models. It is the same kind of curve as a
  fit’s
  ([`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)):
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds its parameters and correlations to a model, and its formulas are
  ready for a partitioned survival model or a Markov model. (10.32b)
  Page 6a’s card *A curve from its parameters* makes it in the app: the
  parameters in boxes beside the distribution’s S(t), their unit, a cure
  model, the clock and a covariance matrix pasted with its names; the
  curve joins the fitted curves under *Add to the model*, with its
  median and its survival at the end of the time horizon to compare with
  the publication. This answers D55’s question about a form that writes
  a survival curve’s formula.
- **Why:** typing a published curve by hand needs the helper’s name, its
  parametrization, the conversion to the model’s years and, for a PSA,
  the distributions and correlations; mistakes there (the scale of
  `survreg()` taken for flexsurv’s shape, months taken for years) give
  plausible but wrong curves.
- **How:** the parameters are taken to flexsurv’s scale (the log of a
  positive one, a cure fraction on its link’s scale) and given to the
  code that builds fitted curves, so a curve made from a fit’s estimates
  and covariance is that fit’s curve, which the cross-check confirms.
  Without a covariance, the parameters are fixed; with one, a cure
  fraction of exactly 0 or 1 is refused, as its normal distribution
  would draw half the samples beyond it. A spline whose gamma1 is 0 or
  below is refused, as its survival would not start at 1 and
  [`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  refuses it. The card (10.32b) reads each box as one number, or as
  numbers separated by spaces, refuses a decimal comma rather than
  guess, and refuses a curve whose survival is not a number before the
  end of the time horizon; the web check (D117) makes a curve in it and
  compares its note, parameters and formula with R’s.
- **Rejected:** standard errors without a covariance (a curve’s
  parameters are usually strongly correlated, so independent draws
  exaggerate its uncertainty); a covariance of only some parameters (a
  row left out by mistake would leave a parameter fixed unnoticed);
  covariates and hazard ratios (formulas of the user’s own with the
  curve’s parameters, such as
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md));
  in the card (10.32b), conversions from other software’s
  parametrizations (the S(t) beside the boxes shows the one it takes)
  and a covariance matrix without names (the order of its rows would be
  a trap that nothing shows).
- **\[discuss\]:** (1) Should parameters without a covariance get
  independent distributions from standard errors after all? (2) Should
  the app’s form also offer a hazard ratio for another strategy’s curve?
  3.  Should the card also take the parameters as other software gives
      them, such as `survreg()`’s or Stata’s?
- **Answered (D143):** (1) independent draws are allowed, with a warning
  (later); (2) and (3) are postponed.
- **Built (11.44):** `pex_survival_curve(se = )`, not with `cov`:
  standard errors on `cov`’s scale, named or in order, make a covariance
  matrix without correlations, with a warning; the card’s *Or standard
  errors* box takes names and numbers (`.pex_read_named_numbers()`).

### D122. Cure fractions outside 0 to 1 with the identity link — Adopted

- **What:** (10.33) a cure curve with the identity link warns when a
  row’s cure fraction is below 0 or above 1 (its curve is not a survival
  curve), when it is exactly 0 or 1 with a standard error (the fit has
  stopped on a bound, and the PSA would draw beyond it in half its
  samples), and when its normal distribution gives values outside 0 to 1
  in more than 0.1% of PSA samples. The curve is not changed.
- **Why:** flexsurvcure bounds the identity link’s cure fraction between
  0 and 1, so a fit whose likelihood rises beyond a bound stops on it,
  with a standard error that the PSA would draw from; and, as
  [`optim()`](https://rdrr.io/r/stats/optim.html) repeats the bounds
  over all the parameters, it bounds some coefficients of a covariate on
  the cure fraction and leaves others free, so that a group’s cure
  fraction can fall outside 0 to 1 (bc’s exponential mixture model with
  `~ group`: -0.949 for the Poor group).
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  cannot see either: it does not know which parameters are cure
  fractions.
- **How:** from each row’s cure fraction and its standard deviation in
  the PSA, those of its 95% interval, in the code that builds every
  curve
  ([`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)).
- **Rejected:** refusing the fit, fixing its cure fraction or truncating
  its draws (the user’s fit, as flexsurvcure gives it, with a warning
  that says what to do); warnings of coefficients on flexsurvcure’s
  repeated bounds (they can leave every group’s cure fraction inside 0
  to 1; flexsurvcure’s own to fix).

### D123. Values read off the plots at the pointer — Adopted **\[discuss\]**

- **What:** (10.34) a line under the app’s plots reads the plot at the
  pointer: the point on the horizontal axis nearest to it among those
  the curves were computed at, and each curve’s value there (“At 10
  years: CD4 200-500 5.4%; CD4 below 200 6.6%; AIDS 27.1%; Death 60.9%”
  on the HIV example’s trace); away from the plot, it says how to read
  it. 10.34a covers the plots of curves; 10.34b those of points and
  bars, which read the item nearest the pointer (“Combination: QALYs
  8.937; cost 50,602; on the frontier, ICER 6,276 against Monotherapy”
  on the HIV example’s frontier); the cost-effectiveness plane’s line
  waits for a test to change (5.1 item 53).
- **Why:** the plots are images drawn by R (D25), whose values are read
  only roughly, against their gridlines; the roadmap’s item 5 asks for
  interactive plots, and D25 was to be revisited when they were wanted.
- **How:** Shiny’s own reports of the pointer’s position
  (`hoverOpts()`), so that no package is added and the web version works
  the same. While the app draws a plot, the plot functions record each
  panel they draw (its region on the image, its axes and its curves’
  values), and the app then draws an empty plot over the whole image
  with axes from 0 to 1, so that Shiny reports the position on the
  image, which the records turn into a panel and a point on its axes:
  Shiny alone maps the pointer to the last plot region drawn, which is
  wrong for plots of several panels. A resized plot is drawn again, so
  that its records match the image. R users’ plots are unchanged. The
  values are those computed at the nearest point, not read at the
  pointer itself; a curve computed at other points is read on the line
  between its points (as a step for steps), as it is drawn. Plots of
  points and bars (10.34b) record their items, each with a position on
  one axis or both and a text written when it is read: a bar is read
  anywhere in its row, and a point nearest the pointer on the image (on
  the cost-effectiveness plane, only within 0.15 inch of a sample, or
  0.12 inch of the mean drawn over them); a panel recorded later lies on
  top.
- **Rejected:** plotly, ggiraph or another package (D06; and each plot
  drawn twice, for R and for the app); a JavaScript tooltip of values
  sent with each plot (two drawings of each plot to keep in step); a
  marker drawn on the image at each move of the pointer (a round trip to
  R per move, slow in the web version).
- **\[discuss\]:** (1) Should a JavaScript line mark the point read on
  the image? (2) Should a click keep a reading in place? (3) Should
  keyboard users be able to move the reading along the axis (the tables
  give exact values for most plots)? (4) Should the cost-effectiveness
  plane read the shares of the samples in each quadrant and under the
  threshold, rather than single samples?
- **Answered (D143):** the plane’s line comes with test change 53 (A1);
  the other extras are postponed.
- **Done (5.1 item 53, A1):** the cost-effectiveness plane has its line,
  which reads the sample nearest the pointer, or the mean of the
  samples.

### D124. Models built from plain questions — Adopted **\[discuss\]**

- **What:** *Build a model step by step* on the Start page opens a
  dialog of eight steps for researchers without training in health
  economics (tier 2, roadmap 6.1): the question and strategies; the
  health states, from a common shape; the people’s age, death from other
  causes, the time horizon and the cycle; the moves between states as
  numbers of 100 people a year; what each strategy changes, as hazard
  ratios; the yearly costs; the quality of life; and a review, *Is this
  sensible?*, which runs the model and shows what it implies (years
  lived, when half have died, the share alive at the end, years in each
  state, costs) above prompts on unusual answers. *Create* opens a
  Markov model whose parameters hold the questions and answers, and
  whose formulas convert them.
- **Why:** tier-2 users know their decision, the course of the disease
  and numbers from studies, but not the vocabulary of models; D64’s
  dialog gave them an outline without values. Asking for numbers in the
  form studies report them (per year, out of 100, hazard ratios) and
  showing what they imply lets them build and check a model they can
  read and an expert can review.
- **How:** conventions get defaults and evidence does not: names, a
  yearly cycle, a lifetime horizon and the app’s discounting, threshold
  and currency are filled in, while moves, effects, costs and qualities
  of life start blank. The yearly numbers are converted to the cycle in
  the formulas (`rescale_prob(p, 1, cycle_length)`), so that a later
  change of the cycle length keeps them right; a hazard ratio multiplies
  its move’s rate
  ([`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md));
  death from other causes comes first and doubles every 8 years of age
  (Finch, Pike and Witten 1990, <doi:10.1126/science.2392680>), and step
  4’s deaths are then those of the disease. Next refuses answers that
  cannot make a model (moves above 100 of 100, also after an effect; a
  quality of life above 1; negative numbers); the review only asks about
  the rest. Number boxes are named by their states and strategies, so
  that a number never moves to another state when the list changes.
  Parameter names keep the lower-case letters and digits of the names,
  after a table of the code’s own takes the accents off (the same in
  every locale). Costs a year are counted per cycle
  (`c_<state> * cycle_length`). Shiny’s number boxes report text that is
  not a number as a blank box, which would count as 0: a binding of
  `pex-app.js` reports the text, and Next refuses it. *Create* opens the
  model as D64’s dialog does: the app asks first if the current model
  has unsaved changes, and the model starts its own history, so Undo
  does not bring back the one before.
- **Rejected:** illustrative numbers in the boxes (they would be left in
  models without a word); a wizard for every model type at once; country
  presets (D64’s open question).
- **\[discuss\]:** (1) partitioned survival models, trees and
  simulations from questions; (2) presets of the currency, discount
  rates and threshold by country; (3) life tables by age and sex (for
  example the United Nations’ World Population Prospects, CC BY 3.0 IGO)
  in place of the doubling of the risk every 8 years; (4) a range for
  each number, so that the probabilistic analysis can run at once; (5)
  answers changed in place in the review rather than through Back.
- **Answered (D143):** the builder’s other model types, presets, life
  tables and ranges are postponed (B4).
- **Done (5.1 item 56, A1):** the age at the start is a parameter only
  with death from other causes, the one formula that uses it, and the
  model’s description names it; step 8’s prompt about a lifetime horizon
  takes the age from the answers.

### D125. Values checked before WARDEN’s compiled code — Adopted

- **What:** (10.38) a simulation’s event times must be one number (Inf
  for an event that does not happen); the arguments of WARDEN’s
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and
  conditional quantiles
  ([`qcond_exp()`](https://pexeasy.ipen.page/reference/qcond_exp.md) and
  the others) numbers, with `condq` TRUE or FALSE and no argument
  missing or unknown, and
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)’s
  `prevsurv` and `cursurv` one value or as many as `luck` (the
  conditional quantiles check their lengths, but
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) reads
  past the end of a shorter vector); each outcome one finite value, a
  number or TRUE or FALSE. Values written in a formula are refused
  before the run, others as the run goes, in words that name the event,
  function and argument, or outcomes, and the value. A reaction’s time
  is passed without its name.
- **Why:** text that reaches WARDEN’s compiled code gives Rcpp’s “Not
  compatible with requested type”, or aborts R where the package is
  built for debugging (D115, 7); two values of a time become the events
  death1 and death2, which a change of time ignores without a word, and
  a time with a name the same; TRUE is time 1; `condq = NA` is TRUE; and
  PEx Easy’s own check of the outcomes stopped on text and several
  values in R’s words.
- **How:** base-R checks in the translated code, which the script for
  WARDEN keeps. A value given by a formula other than a name is
  evaluated once, in the order the code evaluated it, and bound by
  `evalq(check, list(...))`, not assigned, so WARDEN’s reading of the
  rows
  ([`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md))
  lists the same rows. WARDEN’s time plus or minus a number (`time + 1`,
  the cycles of most models) is one number and is not checked; the
  outcomes are checked at the start and after the rows of an event that
  set one, as formulas cannot assign. With 1,000 or 2,000 patients,
  `warden_ssd`, `warden_ssd_stream` and `warden_ebc` use 6% to 7% more
  time, and `warden_cycles`, which checks
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)’s
  values and a change of time every year, 17%.
- **Rejected:** keeping the value in a variable of the patient or of
  [`local()`](https://rdrr.io/r/base/eval.html) (WARDEN’s reading lists
  it as an item the model does not have); a function applied to the
  value (WARDEN’s reading stops on its argument);
  [`with()`](https://rdrr.io/r/base/with.html), which takes 3.2 µs where
  [`evalq()`](https://rdrr.io/r/base/eval.html) takes 1.9 µs; turning
  text into numbers (a time written as text would be taken); checks in
  WARDEN’s code (D81, D82).

### D126. Values checked before WARDEN’s helpers — Adopted **\[discuss\]**

- **What:** (10.39) the number the action `set_random_n` sets must be
  one number from 0 to 1; `random_n(s)` stops the run when no number has
  been drawn from or set for the stream; the amount `shared_add(s, x)`
  adds must be one finite number, or TRUE or FALSE (a count); and
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)‘s `from`
  and `to` one finite number each, `by` one finite number above 0 and
  `discount` one number of 0 or more and below 1, the settings’ rule.
  Values written in a formula are refused before the run at their row,
  others stop the run with the value; for a `to` given by
  `next_event_time()`, the message adds that it gives no time at a
  patient’s last event (WARDEN’s `numeric(0)`) and Inf when the events
  left never happen.
- **Why:** probes with 20 patients: text as
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)’s
  discount reaches WARDEN’s compiled
  [`disc_ongoing_v()`](https://pexeasy.ipen.page/reference/disc_ongoing_v.md)
  and aborts R where the package is built for debugging; a step below 0
  goes past `to` and gives other numbers without a word (QALYs 7.058 and
  7.074 for 7.068); two values, TRUE or no value as a stream’s number go
  on without a word, with other results; two values, NA, Inf or no value
  added to a shared value spoil it for every later patient; the other
  mistakes stopped in R’s or seq()’s words, such as “argument is of
  length zero” at a patient’s last event.
- **How:** as D125, base-R checks in the translated code, which the
  script for WARDEN keeps; a formula other than a name is bound by
  [`evalq()`](https://rdrr.io/r/base/eval.html), not assigned, so
  WARDEN’s reading of the rows is the same.
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)‘s
  arguments become their checked values, which
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)
  evaluates where it evaluated the formulas, so its order (to, from,
  discount, by) and the values it leaves alone (by and discount when
  `to` is `from`) stay as they were. WARDEN’s time and previous time,
  the time plus or minus a number, the settings’ discount rates and
  values written in the formula are not checked as the run goes. One
  list holds the rules and their words, used before the run and as it
  runs. Time (CPU, median of 5 runs): 0.56 s and 0.55 s for
  `warden_ssd_stream`, 0.456 s and 0.470 s (+3%) for `warden_no_cycles`,
  and 0.60 s and 0.63 s (+5%) for `warden_scotcvd`, which checks `to`
  and its step, 1/12, in four calls of
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) at each
  event.
- **Rejected:** checking
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)’s value
  (WARDEN’s [`vapply()`](https://rdrr.io/r/base/lapply.html) holds it to
  one number at each time, in its words); `to` before `from` (WARDEN’s
  “negative duration”; the check of `to` would have to evaluate `from`
  out of WARDEN’s order); writing `numeric(0)` as NULL in the message;
  checks in WARDEN’s code (D81, D82).
- **draw_tte() (10.47):** a call of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) is
  matched to WARDEN’s arguments and refused at its row, before the run,
  where WARDEN ignores, drops or misreads what it is given: a
  distribution in quotes that is not one of the twelve; a coefficient
  the distribution needs and is not given (NA times, or R’s “argument”Q”
  is missing”) or one it does not use, and `beta_tx` for “beta” and
  “poisgamma”, which do not use it (ignored); a name after `...` other
  than those the draw takes, `tol` and `empirical` for “mvnorm”,
  `obs_time` and `t_reps` for “poisgamma” (`beta = 0.8` was dropped by
  eight distributions, and stopped “lnorm” and “norm” in R’s words),
  `return_ind_rate` and `return_df` (they make “poisgamma” return more
  than times) and values without names there; and the values written in
  the formula, each by the numbers its argument takes (`n_chosen` 0 gave
  no time, text stopped R’s draws, TRUE was taken as 1, an SD below 0
  gave NaN). One table, `.pex_draw_tte_dists`, says what each
  distribution’s coefficients are and take, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  list of the arguments that can be negative comes from it. A
  distribution given by a formula is WARDEN’s to check as the run goes,
  and the arguments that depend on it are then not checked; values given
  by formulas are not checked (the \[discuss\] below). Rejected: the
  distribution only in quotes, as
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  it (its checks of `a` and `b` run at each step and need it;
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)’s draw
  once, and WARDEN names the twelve); checking `beta_tx` against the
  direction each distribution gives it (D114). After the code review: a
  name after `...` given twice is refused (R stopped the run); a written
  seed must be one that
  [`set.seed()`](https://rdrr.io/r/base/Random.html) takes;
  `empirical = TRUE` with one time written, which gives NaN, is refused;
  a shortened `beta_tx` for “beta” and “poisgamma” is told to go; and
  `...` is an unknown name before any call is matched, as it was before
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) was
  matched.
- **\[discuss\]:** R’s draws
  ([`rexp()`](https://rdrr.io/r/stats/Exponential.html) and the others)
  and WARDEN’s
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) and
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  take several values of a parameter for one draw and use the first
  without a word (`rexp(1, c(0.1, 0.2))`), and TRUE as 1. Checking the
  parameters of every draw would cost about 1 µs a draw in every model.
  Keep R’s behaviour, or check the parameters of draws of one number?
- **Answered (D143):** each draw’s parameters are checked for the first
  patient of a run (later).
- **Built (11.34):** for the first patient of each run, a parameter
  given to [`rexp()`](https://rdrr.io/r/stats/Exponential.html),
  [`rweibull()`](https://rdrr.io/r/stats/Weibull.html),
  [`rgamma()`](https://rdrr.io/r/stats/GammaDist.html),
  [`rlnorm()`](https://rdrr.io/r/stats/Lognormal.html),
  [`rnorm()`](https://rdrr.io/r/stats/Normal.html),
  [`runif()`](https://rdrr.io/r/stats/Uniform.html),
  [`rbeta()`](https://rdrr.io/r/stats/Beta.html),
  [`rbinom()`](https://rdrr.io/r/stats/Binomial.html),
  [`rpois()`](https://rdrr.io/r/stats/Poisson.html),
  [`rlogis()`](https://rdrr.io/r/stats/Logistic.html),
  [`rnbinom()`](https://rdrr.io/r/stats/NegBinomial.html) or
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) must
  be a number, one or one for each draw (R recycles them over several
  draws), and the rate and theta of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  and of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)‘s
  “poisgamma” one number each (with one for each patient, the times it
  draws mix the patients’ rates); the run stops with the draw, the
  parameter and its value. Items of the run, which come before the
  patients, are checked once in each run. The draw is called through a
  function with its arguments, evaluated once in its order, so the
  random numbers are the same (`thr_sim`’s results are identical); the
  other patients pay one comparison a draw. Not checked:
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)’s
  “mvnorm” (vectors), [`sample()`](https://rdrr.io/r/base/sample.html)
  and `mvrnorm()` (R stops on wrong lengths) and flexsurv’s draws (its
  argument names are only known where it is installed).

### D127. Sets of samples for the PSA — Adopted **\[discuss\]**

- **What:** (10.41a) a model holds sets of samples in a new section
  `samples` (`set`, `sample`, `parameter`, `value`), long like the
  patient data, and a parameter with the new distribution “samples” is
  drawn from the one set that has it. In each sample of the PSA, the
  parameters of a set take the values of one of its samples together;
  sets are drawn independently of each other and of the other
  parameters. Which samples, as hesim’s `custom()` takes them: a set
  with as many samples as the PSA gives each sample of the PSA the
  sample with the same number, a larger one samples drawn without
  replacement and a smaller one samples drawn with replacement, which
  the PSA’s `checks` say.
  [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  puts a table with a column per parameter into the model. The base
  case, the one-way analyses and the scenarios use the parameter’s value
  and DSA range, and
  [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  takes the quantiles of its samples. The checks: each row’s set,
  sample, parameter and value; a parameter in one set only, with a value
  for each sample; no correlations of a set’s parameters; and warnings
  of samples that the PSA does not use and of a value outside the range
  of its samples. (10.41b) The app’s 5. Parameters has a panel *Samples
  for the PSA*, hidden in the guided view with the correlations (it
  takes their option, so the list of options stays as it is): it adds a
  set from a CSV or text file whose columns are named after parameters,
  other columns left out and a value that is not a number named by its
  line (in a file of one column, a blank line between values too), and
  removes a set; each is one change that Undo takes back. A set that
  replaces one names the parameters it no longer has, which become
  fixed. The correlations’ grid no longer offers the parameters of sets,
  a parameter deleted in the parameters’ grid takes its samples with it,
  and the PSA tab lists the sets smaller than the PSA, apart from a
  scenario’s warnings. A set can have a million rows: the model’s
  reading and checks look at the names of its sets and parameters first,
  and the panel follows the samples only when they change.
- **Why:** evidence often comes as samples: the posterior samples of a
  network meta-analysis, bootstrap samples of a regression. Summarized
  by means, standard errors and a Gaussian copula (D53, D65), they lose
  the skewness of each parameter and any dependence that is not linear.
  hesim takes samples with `custom()`, and BCEA and voi work from
  samples.
- **How:** the sets draw after the other parameters’ uniform numbers and
  copula, so the other parameters take the values they take without the
  sets. The rows come from
  [`runif()`](https://rdrr.io/r/stats/Uniform.html) (the first N of
  `order(runif(n))`, `ceiling(n * runif(N))`), not from
  [`sample.int()`](https://rdrr.io/r/base/sample.html) as in hesim,
  whose rejection sampling draws a number of random numbers that cannot
  be known beforehand: the EVPPI’s standard errors and the EVSI skip the
  PSA’s random numbers (D106, D108), the sets’ n or N included. A set of
  another size than the PSA therefore takes the same kind of samples as
  hesim, but not the same ones at the same seed. Cross-check: hesim’s
  hip replacement PSA on the same 2,000 samples gives the same costs and
  QALYs in every sample (differences below 1e-12).
- **Rejected:** a wide table per set (files, links, scripts and the list
  of changes treat a long section as any other); a distribution fitted
  to the samples (it loses their joint shape); the sets in the copula;
  [`sample.int()`](https://rdrr.io/r/base/sample.html) (above).
- **\[discuss\]:** (1) the base case keeps the parameter’s value, as
  `pex_set_samples(value = "keep")` does by default; `"mean"` or
  `"median"` sets it from the samples. Should the mean be the default?
  2.  In the PSA of a scenario, a scenario’s value of a set’s parameter
      does not move its samples, and the PSA says so, as for a uniform
      parameter (D92). Should the samples be shifted so that their mean
      is the scenario’s value instead?
- **Answered (D143):** kept: the typed value, with no warning; a
  scenario’s PSA does not shift the samples.

### D128. Kaplan-Meier curves read off figures — Adopted **\[discuss\]**

- **What:** (10.42a) page 6a’s card *Data*, for a published curve, has a
  section *Read the curve off its figure*, in both views. The figure’s
  image is chosen, dropped on the page or pasted as a screenshot. Four
  clicks set the axes, on the time axis at two times and on the survival
  axis at two survivals typed in four boxes, after which *Click points*
  is chosen; clicks at both ends of each drop make the points, which
  *Remove points*, *Undo* and *Clear the points* take back. *Put the
  points in the box* writes them, in order of time and then of survival
  from high to low, into the box of points that the rebuild reads (D76),
  and ticks *Percentages* when the survival axis goes to 100. The line
  under the figure gives the time and survival at the pointer once the
  axes are set, as under the app’s plots (D123), and the figure zooms
  from 25% to 800%. A new figure starts afresh, with *Set the axes*
  chosen. (10.42b) In *Trace a curve*, a click on a curve follows it by
  its color across the figure, both ways, and adds both ends of each of
  its drops, as one change that *Undo* takes back; the part of the
  figure a trace looks at shows as a dashed box. The note gives the
  times traced and the drops and points added, and, where the trace lost
  the curve, what to do.
- **Why:** reading the points with another program, such as
  WebPlotDigitizer, was the one step of fitting survival curves that
  left PEx Easy, and the slowest for occasional users: setting the axes,
  then clicking both ends of each of dozens of drops.
- **How:** the figure never leaves the browser: `pex-digitize.js`, which
  both versions load, shows it and sends R only the positions clicked,
  in the image’s pixels; its file input is made when asked and never put
  in the page, so Shiny does not bind it and send the image. R keeps the
  axes and the points, works out times and survival and tells the
  browser what to draw (`R/pex_app_digitize_f.R`), so the rules are
  tested like the rest of the app and the same in both versions. As in
  WebPlotDigitizer, the map from pixels to values is affine: the clicks
  on each axis give its direction and scale, and the axes meet where the
  figure’s axes meet, so a figure scanned at a slant reads right. Values
  are rounded to one decimal more than a pixel’s size on each axis. A
  point outside the axes by less than 2% of their range is moved onto
  them and a point at time 0 takes survival 1 (or 100); a point further
  out, or at time 0 more than 2% below the top, is refused and shown in
  red; the note counts the points moved by more than half a pixel. The
  axes are refused, with what to do, when a click is missing, a value is
  not a number, the two values of an axis are the same, a survival is
  outside 0 to 100, the clicks on an axis are under 10 pixels apart or
  the axes are at less than 80 degrees. (10.42b) The browser reads the
  pixels of the dashed box, from the axes to 10% past the second time
  and 3% above the top of survival, and sends R the runs of rows of the
  curve’s color in each of its columns: the color within 3 pixels of the
  click farthest from the box’s most common one, and the pixels within
  half the distance between the two. R follows the runs column by
  column. A run up to 2 pixels longer than the line’s width gives the
  curve’s level; a longer one is a drop when the curve goes on at its
  bottom and a mark of censoring when it goes on at the same level. Gaps
  of a few columns, as where another curve crosses on top, are crossed,
  and so are the parts of a drop that another curve’s line crosses. The
  levels are made to go down only (isotonic regression), each run of
  equal levels is a step, and a step ends at its drop. A trace starts at
  the level of the run clicked or, on a long one, at the nearest short
  run beside it, as a mark may stand on one side of the line (Stata’s
  ticks). A last drop out of the bottom of the box ends at survival 0
  where the time axis lies at survival 0, within 2 pixels. A figure
  turned by more than half a degree, as the time axis is set, is
  refused, with what to do: a turned flat crosses rows of pixels, which
  read as drops of a pixel (from 0.2 degrees on; the levels stay within
  half a pixel, but at 2 degrees the trace stops). A trace is sent only
  in *Trace a curve*, as the browser’s choice says, and R takes none in
  another mode. A point traced within a pixel of another is left out, so
  that a second trace adds nothing. On R’s figures of two arms of 81 and
  95 events, in R’s look, with a transparent background and in ggplot2’s
  (gray panel, white grid), the rebuilt data’s curves were within 0.006
  of the true ones on average, with the true numbers of events (D76’s
  rebuild, from one click per arm).
- **Rejected:** the image sent to R (the desktop version would send it
  to the server, and R would need a package to decode it, which the
  browser does already); a map that takes the axes as horizontal and
  vertical (a slanted scan reads wrong); reading the axes’ labels by
  themselves (it needs text recognition). (10.42b) Finding a curve by
  its color alone, over the whole figure (its legend, marks and labels
  join it); following the pixels that touch (another curve on top cuts
  it in two). Curves in dashes, or of one color, are not traced well: a
  dashed drop stops the trace, and a trace may follow another curve of
  its color where they meet; their points are clicked. A tighter
  tolerance for black beside gray: an anti-aliased black line’s edges
  are gray, so thin black lines would be lost, and on R’s figure of a
  black arm beside a gray40, gray50 or gray60 one, both traced as well
  as colored arms; the case is named in the help instead.
- **\[discuss\]:** (1) the 2% margins of points moved onto the axes; (2)
  the figure, the axes and the points are not saved with the model, as
  page 6a’s data and fits are not (D77): should the points be saved, so
  that a reading can be checked later? (3) After the axes, *Click
  points* is chosen, as in 10.42a: choosing *Trace a curve* would change
  what a 10.42a test block expects. (4) The note counts as “already
  there” the points within a pixel of another point of the same trace,
  as at a drop of less than a pixel: “within a pixel of another” would
  be clearer, and would change what a 10.42b block expects. (5) The
  color’s tolerance, half the distance between the curve’s color and the
  background’s, and the contrast needed, 48 of 441. (6) Turned figures,
  as scanned pages often are, could be traced by taking out the turn the
  axes give before the levels are made to go down, with a rule that
  merges steps of less than a pixel; (7) the half a degree allowed,
  which a time axis clicked 4 pixels off over 500 exceeds.
- **Answered (D143):** the figure and the points are saved in files
  (D77); the rest is kept.
- **Built (11.41):** the digitizer’s readings are saved as the points it
  puts in the rebuild box, which files keep (D77). The figure and its
  clicks in pixels are not: the image never leaves the browser, and the
  clicks mean nothing without it. **\[discuss\]:** whether to keep the
  figure in the file too, as an image the browser adds when saving.

### D129. Waning effects, curves built per cycle — Adopted **\[discuss\]**

- **What:** (10.43)
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) in
  the formulas of Markov and partitioned survival models: WARDEN’s
  hazard ratio that wanes, `base_hr` until `start`, then to 1 at
  `start + duration`, linearly, linearly on the log scale
  (“exponential”) or at once (“instant”), with WARDEN’s arguments and
  values, for all runs and cycles at once. `surv_from_tp(p)` in the
  curves of a partitioned survival model: the survival built cycle by
  cycle from p, the probability of leaving the curve in a cycle,
  evaluated as transitions are (`time` at the start of the cycle), and
  combined with the rest of the curve’s formula.
- **Why:** survival models in technology appraisals, above all in
  oncology, keep the hazard of death at or above that of the general
  population and test effects that wane after some years. A curve given
  as S(t) can do neither: both need the product of the cycles’
  conditional survivals. Markov models could write both, but no function
  gave the waning.
- **How:** the engine replaces each `surv_from_tp()` of a curve by a
  name bound to the running products of its argument, which is evaluated
  in each cycle of a block with the calculations at the cycle’s start;
  the rest of the formula is evaluated at the boundaries, as before. A
  probability outside 0 to 1 stops the run, naming the curve, the run
  and the cycle. Built from a curve’s own probabilities, the product
  telescopes back to the curve, so a floor or a waning changes a curve
  only where it applies. The waning repeats WARDEN’s arithmetic, so each
  value is WARDEN’s, and checks its arguments in plain words; WARDEN’s
  function takes one time (`if`), which formulas cannot use. `type` is
  the one text formulas take, checked when the model is.
- **Rejected:** a column of the curves table marking a curve as given
  per cycle (a change of the sections, files and grids, and no way to
  combine a part built per cycle with S(t)); a hazard ratio that changes
  over time applied to S(t) by integrating the hazard (no closed form
  for most curves, and a numerical integral at every boundary is slow);
  `S(t)^hr(t)`, which is wrong when the ratio changes, as it reweights
  the past; a built-in life table (a data license; D124’s (3)).
- **\[discuss\]:** (1) the documentation advises reading the waning at
  the middle of a cycle (`time + cycle_length / 2`), so that an effect
  that stops at year 3 stops in the cycle that starts there; read at
  `time`, it lasts a cycle longer. (2) WARDEN’s own
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)
  could become the vectorized one, a change of WARDEN’s code that needs
  your approval. (3)
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) in
  the formulas of simulations (WARDEN’s own, with D126’s checks of its
  values). (4) The name `surv_from_tp()`.
  5.  A built-in life table (D124’s (3)).
- **Answered (D143):** kept; a built-in life table is postponed (B4).

### D130. The times of “poisgamma” in formulas — Adopted **\[discuss\]**

- **What:** (10.48) the formulas of a simulation’s items, reactions and
  conditions can use [`unlist()`](https://rdrr.io/r/base/unlist.html),
  so an item can hold the times of a patient’s recurring events:
  `unlist(draw_tte(1, "poisgamma", 0.5, obs_time = 20))` (or
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md))
  gives the times of the events up to `obs_time`, a vector of numbers,
  none when no event happens before it. The names of resources and
  random streams stay refused in it, and cohort models, trees and
  calculations keep refusing it. An outcome that a reaction sets to a
  list stops the run in PEx Easy’s words (“an outcome is missing or not
  one number”), and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns of a “poisgamma” draw and of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  without `obs_time`. After the code review:
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)’s
  `return_ind_rate` and `return_df`, which make it return the rates or a
  table with the times, are refused before the run, as in
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
  (10.47), with a call that R cannot match; and an item kept for each
  patient must be one number, TRUE, FALSE or NA at the start and after
  the rows that set it, or the run stops at that patient with its value.
- **Why:** WARDEN’s “poisgamma” gives a list with one vector of times
  per draw. Before 10.48 an item could hold the list, and no formula
  could read it (`[[` and
  [`unlist()`](https://rdrr.io/r/base/unlist.html) were refused,
  [`sum()`](https://rdrr.io/r/base/sum.html) and
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html) stop on a list);
  the list as an outcome stopped the run in R’s words (“default method
  not implemented for type ‘list’”); and `obs_time` is 1 when it is not
  given, so a draw in a model of a lifetime gave the first year’s events
  without a word. [`unlist()`](https://rdrr.io/r/base/unlist.html) would
  have joined the rates or a table’s columns to the times without a
  word, and an item of times kept for each patient stopped the run at
  its end in data.table’s words (“Some items of .SDcols are not column
  names”).
- **How:** [`unlist()`](https://rdrr.io/r/base/unlist.html) joins the
  list of `.pex_des_funs`, which `.pex_check_des_ast()` checks as any
  function. The check of the outcomes after each event tests
  [`is.atomic()`](https://rdrr.io/r/base/is.recursive.html) before
  [`is.finite()`](https://rdrr.io/r/base/is.finite.html) (about 0.2 µs
  an outcome, for the outcomes the event’s rows set);
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)’s
  check of `a` and `b`, which runs at every step, keeps
  [`is.finite()`](https://rdrr.io/r/base/is.finite.html) alone, as the
  same test would add about 0.2 µs a step. The warnings are D114’s and
  D115’s kind: a default of WARDEN that a formula can avoid. The time of
  an event given a list keeps its message, whose value shows the list.
  WARDEN checks the outcomes of the first patient at the start and stops
  on several values in its words first. The kept items are checked with
  the outcomes, one test of each at the start and after the rows that
  set it.
- **Rejected:** a function of PEx Easy’s own for the times (one more
  name to learn); taking the first vector of the list in the translation
  (the script would no longer be the formula written); a hint in the
  message of an event’s time (code in every check of the script).
- **\[discuss\]:** (1) `[[`, as WARDEN’s users write
  `draw_tte(1, "poisgamma", 0.5, obs_time = 20)[[1]]`: D86 left `[[` out
  of phase 1 with `$`, and its test refuses `c(1, 2)[[1]]` (progress.md
  5.1 item 66). A formula names only the model’s values and the built-in
  names, all data, and the names that hold environments (resources and
  streams) are refused outside their functions, so `[[` would reach
  nothing that `[` does not.
  [`unlist()`](https://rdrr.io/r/base/unlist.html) joins the times of
  several draws (more than one at once), where `[[` picks one. Allow
  `[[` in simulation formulas?
- **Answered (D143):** `[[` is allowed in simulation formulas, with test
  change 66 (A1).
- **Done (5.1 item 66, A1):** `[[` is in `.pex_des_funs`, and the help
  names it.

### D131. An example of recurring events — Adopted

- **What:** (10.49) `pex_example("exacerbations")`: an illustrative
  simulation, with made-up inputs, of a chronic disease with
  exacerbations over 10 years. Each patient’s exacerbations come at the
  patient’s own rate, from a gamma distribution (mean 0.8 a year, shape
  1.5), drawn at the start with `unlist(draw_tte(1, "poisgamma", ...))`;
  the new treatment multiplies the rate by 0.75; each exacerbation costs
  1,500, loses 0.02 QALYs and is fatal with probability 0.02, and
  patients die of other causes at 0.04 a year. The strategies share each
  patient’s draws. Three scenarios, one without fatal exacerbations. The
  tests and the cross-check compare its results with their exact
  expected values: 15 numbers with 20,000 patients, each within three
  standard errors (the largest 0.96).
- **Why:** recurring events are where a patient-level simulation is most
  natural, and 10.48 made the times of “poisgamma” readable, which no
  example used. As exacerbations can be fatal, patients who have many
  die sooner, so the differences between patients change the means,
  which a cohort model with the mean rate misses. The exact values check
  the draws, the counts, the values counted at events and over time, and
  the discounting.
- **How:** run items draw, for all patients from the run’s stream, the
  time of death from other causes, the number of the first fatal
  exacerbation (1 plus `rnbinom(size = 1)`, or `Inf` when the
  probability is 0, for which
  [`rnbinom()`](https://rdrr.io/r/stats/NegBinomial.html) gives NA) and
  the seed of each patient’s draw
  ([`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) sets
  it before the rate and the times are drawn), without replacement from
  1 to R’s largest integer, so that each of any number of patients has
  its own. Patient items take WARDEN’s per-patient seeds, whose first
  numbers are dependent (D103), and so would a
  [`runif()`](https://rdrr.io/r/stats/Uniform.html) in a reaction, which
  would also differ between the strategies. The new treatment’s times
  are those of usual care stretched by 1/0.75, up to the 47 that WARDEN
  draws at most with it, so no patient has more exacerbations or a
  shorter life with it, and the differences are precise: the standard
  error of the incremental QALYs is about an eighth of each strategy’s.
  The probability of a fatal exacerbation is fixed, with a one-way range
  of 0.01 to 0.03, as a scenario’s value of 0 must fit the parameter’s
  distribution. WARDEN draws at most the 99.99% quantile of the count
  without deaths (61 times with usual care, 47 with the new treatment),
  which leaves out fewer than 0.001 exacerbations a patient. If D103
  gives the engine a stream per patient, these draws can become patient
  items.
- **Rejected:** a published model’s inputs (the example shows recurring
  events, and the exact values check all of them); exacerbations that
  are never fatal (the gamma distribution would then change no mean); a
  cohort version with tunnel states for the counts;
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)’s
  own `seed`, which is set after the rate is drawn (D114); seeds from 1
  to a million, with which a run of more than a million patients would
  stop.

### D132. rdecision’s Markov models — Adopted **\[discuss\]**

- **What:** (10.50) the cross-check runs rdecision’s three vignettes of
  Markov cohort models (SM00, SM01, SM02) and builds the same models in
  PEx Easy: Sonnenberg and Beck’s (1993) prosthetic heart valve, the HIV
  model of Chancellor et al. (1997) as Briggs et al. (2006) give it, and
  Dong and Buxton’s (2006) total knee replacement. 83 numbers: 29 exact
  against rdecision’s runs, 18 PSA moments within 3 standard errors of
  the difference (against rdecision’s PSAs and the 1,000 runs of Briggs
  et al.’s workbook), and 36 published numbers, 10 to the published
  digits and 26 within the tolerances of the vignettes’ tests.
- **Why:** the validation compared rdecision’s decision trees only
  (D119); its Markov vignettes add three published models, transition
  costs, a half-cycle correction with discounting at the middle of the
  cycle and Dirichlet rows in a PSA, each counted differently from the
  other packages compared.
- **How:** `rdecision_vignette()` runs each vignette’s code from
  rdecision’s doc folder, can replace a named line, and keeps the first
  value of variables the code later reuses. rdecision counts at the end
  of each cycle and discounts at the end: PEx Easy’s “end” and “end”.
  Where it corrects half cycles (on by default for the cohort, the costs
  and the QALYs), it averages the start and the end of the cycle and
  discounts at the middle: two PEx Easy runs when it corrects some
  values only, and the QALYs of SM02 times (1 + r)^(h/2). Briggs et
  al.’s workbook corrects half cycles for the costs too, unlike the
  vignette, so its runs are compared with PEx Easy’s “trapezoid” run for
  both the costs and the life years. Transition costs are
  `entry_values`. Dirichlet rows are gamma counts divided by their row’s
  total, as in the HIV example (D17). The PSAs run without a seed in the
  vignettes: the block sets one, and SM02 runs 2,000 times instead of
  250. 
- **To discuss:** (1) SM01 computes the combination’s probability from A
  to AIDS with the transitions from AIDS (`RR * nAC / nC`, ICER 6,264)
  where its PSA and Briggs et al. use those from A (6,276.9, Briggs et
  al.’s 6,276); the cross-check runs it with `nA`. Whether to tell
  rdecision’s authors is yours to decide; nothing was sent. (2) The
  published numbers of Sonnenberg and Beck’s cycles 23 and 24 (the
  cumulative utility 23,752, against 23,749.2 and 23,749.5 from both
  packages) and of Dong and Buxton’s Table 4 are compared within the
  vignettes’ tolerances, as no rounding or discounting convention tried
  reproduces them. (3) PEx Easy has no discounting at the middle of a
  cycle, which rdecision’s half-cycle correction uses; a
  `discount_timing = "middle"` would give it without the factor. (4) A
  Dirichlet type (D17) would spare the gamma counts and their totals.
- **Rejected:** SM01 as it stands (its ICER is not the published one,
  and its own PSA does otherwise); 250 runs of SM02 (standard errors
  three times as wide); comparing SM01’s published numbers again (the
  HIV example is compared with Briggs et al.’s already).
- **Answered (D143):** rdecision’s SM01 is reported (A3); the Dirichlet
  type is postponed (B3).

### D133. Numbers only in decimal notation — Adopted **\[discuss\]**

- **What:** (10.52) text is read as a number only in decimal notation:
  an optional sign, digits with an optional point (or a point and
  digits), and an optional e or E with a whole number, as the app’s
  grid, the fit card and the digitizer already required. R’s names of
  infinite and undefined values (“Inf”, “NaN”) are still read as such,
  and refused where they were. This holds for a model’s tables (from the
  app, files, links or R), the values of scenarios and subgroups, the
  files of patient data and of samples, and the text pasted into the
  app.
- **Why:** R’s [`as.numeric()`](https://rdrr.io/r/base/numeric.html)
  also reads “1e”, “1e+” and “1e-” as 1 and hexadecimal text such as
  “0x1A” (26) as numbers. The grid marked such a cell “Not a number”,
  yet the model ran with the number, so a cost typed as “1e” on the way
  to “1e5” counted as 1. D37 says a red cell is a missing value that
  keeps the model from running.
- **How:** `.pex_as_number()` reads text as
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html) does when the
  text matches `.pex_number_pattern`, keeps the values that are not
  finite, and gives NA for other text; `.pex_number()` and the readers
  of files and pasted text use it. A column of a file that
  [`read.table()`](https://rdrr.io/r/utils/read.table.html) would make
  numbers but that holds such text stays text, as one with “abc” does,
  and is refused by what reads it. The grid’s pattern is the same text
  as R’s (a test compares them), and it also marks a number too large to
  be finite, which the server refuses. The grid trims a number cell as
  [`trimws()`](https://rdrr.io/r/base/trimws.html) does (spaces, tabs
  and line ends) when it marks, shows or pastes it, not as JavaScript’s
  `trim()`, which also drops no-break spaces that R refuses. Pasted
  points keep their rule for a header, a first line in which R reads no
  number, so “1e 1e” there is refused, not dropped. Text that R reads as
  infinite is so only in decimal notation (“1e999”) or as R’s names
  (“Inf”, “-infinity”, “NaN”): “0x1p9999” is not a number.
- **Not changed:** formulas are R code (D21): “0x1A” is R’s hexadecimal
  constant there and “1e” a syntax error.
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  takes numbers only. A decision tree’s diagram greys a branch whose
  probability is written as the number 0, now in decimal notation:
  “0x0”, like “1 - 1” before, is computed as 0 but not greyed.
- **To discuss:** (1) The minus sign and the no-break spaces of PDFs,
  which the boxes of the fit card and the digitizer read, are refused in
  the grid, files and other pasted text: reading them everywhere would
  be more comfortable, but would turn text copied from a PDF into
  numbers without a word.
- **Rejected:** marking hexadecimal text and “1e” as numbers in the grid
  (a typing slip would count as 1); a message of its own for such text
  (it is rare, and “not a number” says what to do); reading the columns
  of a file as text only (the fit page and the tests rely on whole
  numbers and TRUE and FALSE as
  [`read.table()`](https://rdrr.io/r/utils/read.table.html) makes them).
- **Answered (D143):** strict, as now (C1).

### D134. Plain messages for malformed models — Adopted **\[discuss\]**

- **What:** (10.53) a model file, link or model given in R that cannot
  be read is refused in PEx Easy’s words, and nothing in it is lost or
  changed without a word:
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  says when its path is not one text, is a folder, holds no file or an
  empty one, or cannot be read; a byte order mark at the start of JSON
  text is dropped; the format’s version must be one number; a column of
  text holding only the strings “NA”, “NaN”, “Inf” or “-Inf” is read as
  written, as are budget categories so named; text that is not a number
  in a column of numbers whose blank means “not given” is refused, as
  the app’s grids refuse it; a section, type, name, description,
  comparator or patient weight that is not data (a function,
  environment, formula or symbol) is refused; the settings’ messages say
  “The model’s settings” rather than name a function the user did not
  call.
- **Why:** damaged copies of the examples’ files and links (24,321) and
  models given in R (11,278; 18,494 from all eight examples after the
  change), opened, checked and run, were refused in PEx Easy’s words
  except in these places, where R’s messages (“cannot open the
  connection”, “cannot coerce type ‘closure’ to vector of type
  ‘character’”, “missing value where TRUE/FALSE needed”) or jsonlite’s
  warning were shown. Two changed models silently: jsonlite reads the
  strings “NA” as missing values, so a model whose state values were all
  “NA” (18 errors) had none once saved and opened again; and text such
  as “three” for the most cycles in a state was read as no limit, which
  changed the results of sick_sicker_time (A’s ICER 130,503 with a limit
  of 3, 131,104 without), where the grid refuses it. After the change,
  the harness found a model that was saved but did not open again: its
  budget counted a cost category named “NA”, a name the checks allow,
  and jsonlite read the one setting written as an array as a missing
  value, which
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  refuses.
- **How:**
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  checks its path and reads the file in a
  [`tryCatch()`](https://rdrr.io/r/base/conditions.html).
  `.pex_drop_bom()` finds and drops the mark as bytes, in any locale and
  whatever bytes follow, before
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  looks for an empty file and again in `.pex_model_from_json()`, whose
  message for broken JSON shows bytes that are not UTF-8 as .
  `.pex_json_text()` parses the text again without simplification only
  when a text column of a section written as an object of columns came
  back from jsonlite as other than text with a missing or undefined
  value, and takes that column’s values as their text; budget categories
  that came back as other than text, written each as text or null, are
  read again likewise (numbers are left for
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  to refuse). `.pex_df()` refuses values that are neither lists nor
  vectors, and text in the columns of `.pex_optional_numbers` that is
  neither blank, “NA” nor a number, naming the column, section, row and
  the row’s name. `.pex_as_model()` checks the version, type, name and
  description, gives the settings to
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  and
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  as values and starts their messages “The model’s settings:”. The app’s
  message for a file drops “pex_read_json():”.
- **Not changed:** JSON’s messages for broken syntax and deep nesting;
  true and false in a column of numbers (1 and 0); a number written as
  the text “Inf” in a file (infinite, as jsonlite reads it); sections
  written as arrays of rows (read as tables by jsonlite, and not read
  again); a subgroup’s weight that is not a number, still marked for the
  checks (9.16a).
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  no longer takes a connection, which its help never offered.
- **To discuss:** (1) A file or link that opened before with text such
  as “n/a” or “1,5” in an SE, a bound, a DSA range, the most cycles in a
  state or the budget table, read as a blank, is now refused with the
  column, row and value to fix. Opening it with a warning that names
  each such cell would be more comfortable, but would leave the values
  out without the user’s word, as before.
- **Rejected:** reading every file twice, or without jsonlite’s
  simplification (slower for files with large sets of samples, for the
  rare columns of “NA”); a message of its own for each damaged place
  (the fuzz found the existing ones plain).
- **Answered (D143):** strict, as now (C1).

### D135. Text as UTF-8 in any locale — Adopted **\[discuss\]**

- **What:** (10.54) a model’s text, given in R, in a file, in a link or
  in the app, is UTF-8 whatever the session’s encoding. Text that R
  marks as Latin-1 is converted as R converts it (Windows-1252). Text of
  unknown encoding is read as UTF-8 when it is valid UTF-8, else in the
  session’s encoding when that is not UTF-8 and holds it (R’s rule),
  else as Windows-1252, the code page of spreadsheets saved on Windows.
  The app’s CSV downloads (results, PSA samples, patient data) are UTF-8
  in any session, byte for byte as before in a UTF-8 session. The app’s
  data files and the group labels of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  are read by the same rule, and a run whose strategies’ names have
  accents no longer warns in the C locale.
- **Why:** models with accented text (é, ’, €, 中) were saved, opened,
  shared, given as JSON and written as reports, methods, R scripts and
  CSV files in sessions whose locale is UTF-8, C (R run with no locale
  set, as in many containers and scheduled jobs), ISO Latin-1 and
  Windows-1252. In the C locale, text typed in a UTF-8 script lost its
  accents (“Café” became “Caf”) wherever it went, JSON text marked as
  Latin-1 too, and the app wrote “\<U+00E9\>” in its CSV files; in a
  Windows-1252 session those files were in Windows-1252 and 中 was
  written “\<U+4E2D\>”. In a UTF-8 session, text that is not UTF-8, such
  as a Windows spreadsheet read by
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) with no
  encoding, stopped every function given the model (“input string 1 is
  invalid UTF-8”), and a survival fit with such group labels failed. The
  app read a data file’s line that is not UTF-8 as ISO Latin-1, so a
  Windows spreadsheet’s quotes, dashes and euro sign became invisible
  control characters. While implementing:
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  joined its lines with [`paste()`](https://rdrr.io/r/base/paste.html),
  which in the C locale writes text marked as Latin-1 as “”; and each
  run warned “unable to translate ‘Caf\<U+00E9\>’ to native encoding” in
  the C locale, as [`do.call()`](https://rdrr.io/r/base/do.call.html)
  made the strategies’ names symbols.
- **How:** `.pex_utf8()` applies the rule; with `guess = FALSE` text
  that is neither UTF-8 nor in the session’s encoding is left as it is.
  `.pex_text()` passes the distinct values of every text column through
  it, and keeps the column only when neither text nor marks changed;
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  its currency, comparator and patient weight, and
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  its names and budget categories.
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  makes its lines UTF-8 before joining them, and
  `.pex_model_from_json()` the JSON text of all three readers, without
  guessing. `.pex_write_csv()` writes the names itself and the rows with
  [`utils::write.table()`](https://rdrr.io/r/utils/write.table.html),
  given text as UTF-8 marked unknown, which R writes byte for byte in
  any session: the file is the one
  [`write.csv()`](https://rdrr.io/r/utils/write.table.html) writes in a
  UTF-8 session, as fast. `.pex_file_lines()` reads without a declared
  encoding and drops the byte order mark as bytes. The engine joins the
  results by state of unnamed strategies.
- **Not changed:** model files and JSON text that are not UTF-8 are
  refused, also files in a Latin-1 or Windows-1252 session’s encoding
  ([`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  reads files as UTF-8); JSON text in R in such a session’s encoding is
  read. Plots and console messages show what the session’s devices and
  console can (the C locale has no accents). An accented text literal in
  a formula in the C locale: R’s parser writes it “Caf\<U+00E9\>”. Text
  given to the plot functions, and the names of the columns given to
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).
  A value that mixes UTF-8 with bytes of another encoding is read wholly
  as Windows-1252, so its UTF-8 accents become two characters each: such
  text is damaged, and mending it byte by byte would be one more guess.
- **To discuss:** (1) Model files and links that are not UTF-8 are
  refused, though they could be read as Windows-1252, as data files are:
  JSON is UTF-8 by its standard, and a guess could change text without a
  word. (2) Text of unknown encoding that is valid UTF-8 is read as
  UTF-8 also in a Latin-1 or Windows-1252 session, where R reads it in
  the session’s encoding: “Ã©” typed there is read as “é”. Such pairs
  are rare in real text, and R’s rule would read a UTF-8 file read
  without its encoding as “Ã©”. (3) Data files that are not UTF-8 are
  read as Windows-1252 rather than ISO Latin-1: the two differ only in
  bytes 0x80 to 0x9F, control characters in Latin-1 and quotes, dashes
  and the euro sign in Windows-1252. (4) In the C locale a simulation
  formula that compares the strategy with a name that has an accent is
  refused with a message that shows both names alike (“strategy is
  compared with ‘Caf\<U+00E9\>’, which is not a strategy
  (‘Caf\<U+00E9\>’, …)”); parsing formulas as UTF-8 there would let it
  run.
- **Rejected:** `iconv(x, "latin1", "UTF-8")` (ISO Latin-1, so control
  characters for Windows quotes); `write.csv(fileEncoding = "UTF-8")`,
  which translates text to the session’s encoding first; joining the
  columns of the CSV file with
  [`sprintf()`](https://rdrr.io/r/base/sprintf.html)
  ([`as.character()`](https://rdrr.io/r/base/character.html) of numbers
  made it twice as slow as
  [`write.csv()`](https://rdrr.io/r/utils/write.table.html) for 2
  million numbers); switching the session’s locale while writing (it is
  global, and a UTF-8 locale may not exist).
- **Answered (D143):** strict, as now (C1).
- **Added (11.16):** text in the code with bytes above 127 is written
  with `\u` escapes, which mark it UTF-8 in every locale, or, in a
  pattern, with PCRE’s `\\x` escapes, which keep it ASCII: R converts
  the code’s other text when PEx Easy is installed in one locale and
  runs in another, and from ASCII it cannot, which warned at the first
  use of the function. A test walks the namespace for such text.

### D136. dampack’s EVPPI and EVSI vignette — Adopted **\[discuss\]**

- **What:** the cross-check runs dampack’s vignette “Value of
  Information” on its example PSA (three strategies, 10,000 samples):
  the EVPPI of `pFailSurg` and `pFailChemo` at four thresholds by
  `calc_evppi()` against
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md), and
  the EVSI of a study of both at 50,000 per QALY by `calc_evsi()`’s
  Gaussian approximation against
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)’s
  design “trial_binary”, each within two standard errors of PEx Easy’s
  estimate. 24 numbers; the package does not change.
- **Why:** with it, every dampack vignette is in the cross-check but
  “Probabilistic Sensitivity Analysis: Generation” (D104 (3)); the
  vignette’s EVPI is compared already (D45). The two packages estimate
  the EVPPI with different regressions and the EVSI by different
  methods, so their agreement within the uncertainty of PEx Easy’s
  regression checks both on another package’s solved example.
- **How:** dampack’s samples are made into a PEx Easy PSA in the script,
  with the seed 1 for the study’s data and the standard errors’ draws.
  dampack’s approximation shrinks the EVPPI’s regression toward its mean
  by sqrt(n / (n + n0)); for a beta prior and binomial data this is the
  exact shrinking of the posterior mean’s variance when n0 is a + b, so
  n0 is each parameter’s a + b by the samples’ moments (99.6 and 101.0).
  In the check the differences are at most 0.14 (EVPPI) and 0.43 (EVSI)
  of PEx Easy’s standard errors, and the vignette’s n0 of 50 lies 3.8 to
  6.6 of them away, so the test sees a prior sample size off by half.
- **Not compared:** the vignette’s own EVSI (n0 = 50), which is that of
  parameters with about twice the variance of its samples (the script
  stops if it lies within two standard errors of PEx Easy’s); its
  metamodel (`metamodel()`,
  [`predict()`](https://rdrr.io/r/stats/predict.html)), which PEx Easy
  does not have (D105).
- **To discuss:** (1) the Gaussian approximation as a design of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) for
  any parameter, given its prior sample size: it needs no model of the
  study’s data, but n0 is hard to justify for costs and utilities, and
  the design “normal_known” already covers a mean measured with a known
  spread (where n0 is that spread’s variance over the parameter’s).
- **Answered (D143):** postponed.

### D137. A PSA made elsewhere — Adopted **\[discuss\]**

- **What:**
  `pex_psa(cost, effect, parameters, strategies, wtp, comparator, currency, seed)`
  makes a PSA from its samples: tables of each sample’s costs and
  effects of each strategy and of its parameters’ values, as a
  spreadsheet, TreeAge or another R package gives them. The PSA is a
  `pex_psa`, so every function that analyzes a PSA takes it: the
  summary, the CE plane, the acceptability curves, the expected loss,
  the EVPI, the EVPPI (of parameters and of groups, with standard
  errors), the EVSI and the ENBS, and the convergence. In the app
  (10.56b), the panel “A PSA made elsewhere” of the PSA’s page reads the
  tables from files and shows the PSA in the PSA’s cards.
- **Why:** SAVI and BCEAweb post-process a PSA made elsewhere, for the
  EVPI and EVPPI; their EVSI needs the study’s data simulated by the
  user (Tuffaha et al. 2021, <doi:10.1007/s40258-021-00662-4>). PEx Easy
  estimates the EVSI of voi’s designs (D106) and the ENBS (D107, D109)
  from the samples alone, so a PSA made elsewhere gets all of them.
- **How:** the columns are taken in order, as dampack, BCEA, voi and
  SAVI take them; the strategies are named by `strategies`, else by the
  columns of the costs (or of the effects), else “Strategy 1”, …. Costs
  and effects whose columns are named differently are refused unless
  `strategies` is given, and a table whose columns are the strategies of
  `strategies` in another order is refused. In place of a model the PSA
  holds its strategies, settings and parameters (a column with one value
  is fixed, so the EVPPI’s default estimates the others); this `model`
  is not a `pex_model`, so the report, the methods and the budget impact
  refuse the PSA plainly. The seed (12345) seeds the EVPPI’s standard
  errors and the EVSI’s data, as a model’s PSA’s does. Both start past
  one uniform per sample and parameter; samples drawn in R may have
  taken more (two per [`rnorm()`](https://rdrr.io/r/stats/Normal.html)
  draw), which those draws would then reuse, so the documentation, the
  guide and the app’s panel ask for a seed other than the samples’
  (10.60): no seed of PEx Easy’s can avoid numbers it does not know were
  used. The cross-check made PSAs of dampack’s and BCEA’s samples with
  helpers of its own;
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) replaces
  them, giving the same rows. The app leaves out a first column that
  names or numbers the rows (without a name, as
  [`write.csv()`](https://rdrr.io/r/utils/write.table.html) and pandas
  write row names, or with the values 1 to n or 0 to n - 1), calls
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) with the
  panel’s inputs and the card’s seed, and shows its messages in the
  panel’s words. The PSA takes the model’s PSA’s place until Run PSA or
  another model; it is of no version of the model, so it is never stale
  and the report and the methods leave it out; its EVPPI’s targets are
  its own parameters; a blank discount rate of its population is 0%; and
  the CE plane’s select lists the strategies of the PSA shown.
- **Not done:** life years (the summary gives NA), a report of such a
  PSA, effects named other than QALYs, and in the app groups of
  parameters for such a PSA and the PSA kept in the saved file.
- **To discuss:** (1) the effects are called QALYs in the results, as
  everywhere in PEx Easy: SAVI asks for the effects’ measure and unit,
  which every plot and table would have to carry; (2) the columns taken
  in order, with the two contradictions refused, rather than matched by
  name, which only named columns allow; (3) the parameters’ names as
  given, spaces and all (a model’s are names R can read), so that a
  file’s headers survive, with
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  refusing a name that another column has; (4) at least two samples and
  two strategies; (5) a report of the value of information of such a
  PSA, as SAVI and BCEAweb make, perhaps with 10.56b; (6) in the app, a
  first column without a name or numbering the samples left out, which
  would drop a real first column of such values (the note says so); (7)
  a blank discount rate of the population of 0% for a PSA made
  elsewhere, as the open model’s rate is another model’s; (8) the PSA
  shown in the model’s PSA cards, in the model’s PSA’s place, rather
  than on a page of its own beside it.
- **Answered (D143):** kept; a report of its value of information is
  postponed.

### D138. dampack’s PSA generation vignette — Adopted **\[discuss\]**

- **What:** the cross-check runs dampack’s vignette “Probabilistic
  Sensitivity Analysis: Generation” unchanged after `set.seed(2026)`.
  Its 100 samples of 15 parameters (`gen_psa_samp()`) go into PEx Easy’s
  version of its Sick-Sicker model (D104) as a set of samples (D127),
  and each sample’s costs, QALYs, life years and net benefits, their
  means and the acceptability at 100,000 agree exactly with
  `run_psa()`’s and `ceac()`’s. The 2.5% and 97.5% quantiles that
  [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  gives for its 11 beta, gamma and log-normal distributions, written in
  PEx Easy’s terms, agree exactly with base R’s quantiles of dampack’s.
  49 numbers; the package does not change.
- **Why:** it was the last of dampack’s vignettes outside the
  cross-check (D104 (3), D136). Its utilities are truncated normal,
  which PEx Easy does not have, but a set of samples takes draws made
  elsewhere, so PEx Easy’s PSA runs on dampack’s own draws, whatever
  their distribution.
- **How:** `run_psa()` replaces only the parameters its base case names,
  so the vignette’s draws of `hr_S1`, `hr_S2` and `u_TrtA`, which its
  model reads as `hr_S1D`, `hr_S2D` and `u_trtA`, change nothing; the
  set holds the other 12, and the article says so. dampack’s beta “a, b”
  is PEx Easy’s beta with the mean a / (a + b) and the standard error
  sqrt(a b / ((a + b)^2 (a + b + 1))); its gamma “shape, scale” has the
  mean shape x scale and the standard error sqrt(shape) x scale; its
  log-normal “mean, sd” has the value (the median) mean / sqrt(1 + cv^2)
  and the standard error sqrt(log(1 + cv^2)), cv = sd / mean, as in
  `lnorm_params()`. The block restores the session’s random numbers
  after the vignette’s code, dampack’s `ceac()` (which breaks near-ties
  at random) and PEx Easy’s PSA, so the later blocks give the same rows.
  The guide says how dampack’s distributions are written in PEx Easy.
- **\[discuss\]:** (1) a truncated normal distribution type: not added,
  as D99 added no binomial for heemod, since the usual distribution of a
  utility is the beta, which stays below 1 without cutting a normal, and
  a normal cut at 1 has a mean below the value it is given (the
  vignette’s `u_H`: 1 and 0.01 give a mean of 0.992); (2) tell dampack’s
  authors that the vignette’s draws of `hr_S1`, `hr_S2` and `u_TrtA` are
  never read (with D104 (1)).
- **Answered (D143):** dampack’s unread draws are reported (A3); the
  truncated normal is postponed.

### D139. voi’s overview vignette — Adopted **\[discuss\]**

- **What:** the cross-check runs the examples of voi’s vignette “voi for
  Value of Information calculation: package overview”. Its 10,000
  samples of p1 and p2, drawn by its code after `set.seed(1)` and made a
  PSA by [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md),
  give voi’s EVPI exactly, as do the samples of its chemotherapy
  example; the EVPI is within 3 standard errors of the exact EVPI (the
  vignette’s at k = 1); the EVPPIs and EVSIs of the vignette’s calls are
  within 1% of voi’s, voi being given PEx Easy’s study statistics; and
  the means of 100 PSAs of its design are within 3 standard errors of
  the closed forms of the EVPPI and the EVSI. 41 numbers; the package
  does not change.
- **Why:** voi implements the regression methods that PEx Easy uses, and
  its overview vignette’s model has closed forms of the EVPPI and the
  EVSI: the first check of an EVPPI against its exact value.
- **How:** voi’s default regression of one parameter,
  `te(p1, bs = "cr")`, has five knots rather than PEx Easy’s 10 and GCV
  without the factor of 1.4, so the estimates differ slightly: p1’s
  EVPPI by 0.11% and the EVSIs by at most 0.35%, within the 1% allowed
  against mgcv. voi draws a study’s data at random; given PEx Easy’s
  statistics through a data-generating function, as the vignette’s
  `datagen_normal()` is one, only the regressions differ. The PSA’s
  seed, from which
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) draws
  those statistics, is 1,000 more than the samples’ seed: after
  [`set.seed()`](https://rdrr.io/r/base/Random.html) it skips one
  uniform per sample and parameter, as PEx Easy’s own PSAs draw them,
  but [`rnorm()`](https://rdrr.io/r/stats/Normal.html) takes two, so
  with the samples’ seed the study’s data reuse the random numbers that
  drew p2. The first version did so, until the code review found it; its
  EVSIs differed from voi’s by up to 1.4%, and the allowance had been
  widened to two of PEx Easy’s standard errors, as for dampack (10.55),
  which is no longer needed. Since 10.60,
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)‘s
  documentation, the guide and the app’s panel warn of this (D137). The
  closed forms use 100 PSAs, not the 12 planned: the means of the first
  12 were all above the exact values, by up to 2 standard errors, as
  were the same PSAs’ EVPIs, and over 100 they are within 0.69 standard
  errors and 0.65%. Not compared: the vignette’s methods that PEx Easy
  lacks (voi’s other EVPPI methods, importance sampling and moment
  matching for the EVSI, the value of information for estimation), its
  standard error from 100 draws of voi’s own regression, and the EVPPI
  of the chemotherapy example’s 14 parameters by BART, for which voi’s
  Gaussian process, PEx Easy’s method, takes six minutes on 1,000
  samples (the two agree for 5 and 9 parameters, D93).
- **\[discuss\]:** (1) the allowance of 1% against voi’s regression,
  which differs from PEx Easy’s: the differences are at most 0.35% here,
  but nothing bounds them in general; the comparisons with dampack,
  whose regression also differs, allow two standard errors (10.55).
- **Answered (D143):** kept.

### D140. voi’s plots vignette — Adopted **\[discuss\]**

- **What:** the cross-check runs the examples of voi’s vignette “Plots
  of Value of Information measures”, on its chemotherapy example. The
  code of the book of Heath, Kunst and Jackson (2024), which voi
  installs, remakes the 5,000 samples of `chemo_cea_501` with their
  parameters; made a PSA by
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md), they
  give voi’s EVPI exactly at the 51 thresholds of 0 to 50,000 by 1,000,
  and the EVPPI of the log odds ratio of side effects within two of PEx
  Easy’s standard errors (at most 0.63 of one); and
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md), given
  voi’s EVSI of `chemo_evsi_or` as that of a trial, gives the vignette’s
  ENBS, its standard deviation, the probability that the study is worth
  its cost and the best sizes exactly. 396 numbers.
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)’s and
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)’s
  documentation and the guide say how to reproduce voi’s ENBS; no code
  of the package changes.
- **Why:** with the overview (D139) it completes voi’s vignettes, and it
  is the only one that values a study by its net benefit with uncertain
  costs over a population and a horizon. voi’s data do not hold the
  samples’ parameters, which the EVPPI needs; the book’s code gives
  them.
- **How:** the book’s files are sourced one by one into an environment
  of their own, with its parameters drawn after `set.seed(123)`, as its
  model run does, which cannot itself be sourced on a case-sensitive
  file system (it names `01_data_inputs.R`, whose file is
  `01_Data_Inputs.R`); the block stops unless the samples are voi’s
  within 1e-9 (they are within 6.8e-13), and restores the session’s
  random numbers and working folder. The EVPPI’s regressions differ: voi
  regresses the incremental costs and effects once each, by a spline of
  five knots with GCV’s penalty, and combines the fits at each
  threshold; PEx Easy regresses the incremental net benefit at each
  threshold, with 10 knots and the factor of 1.4. From 15,000 on they
  differ by at most 0.27%, but below, where the EVPPI is a small share
  of the EVPI, by up to 45% (8,000: PEx Easy’s 0.0198 against voi’s
  0.0137), so the 1% allowed against the overview (D139) fails, and the
  allowance is two of PEx Easy’s standard errors, as for dampack
  (10.55). PEx Easy cannot estimate `chemo_evsi_or`’s EVSI, by moment
  matching with JAGS, of a trial whose analysis updates the log odds
  ratio alone; given in the form
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  returns,
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) gives
  voi’s results once three conventions are matched. voi charges its cost
  per participant once for each n, the size of each group, which in a
  trial of two groups is the cost of two people, so PEx Easy is given
  half; voi’s standard deviation of a cost is its range over 4 and PEx
  Easy’s the width of the 95% interval over 2 x 1.96, so the intervals
  are narrowed about their midpoints to 98% of their width; and voi
  discounts the population continuously, 388,124 people for 46,000 a
  year over 10 years at 3.5%, where
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  discounts each year from its start, 395,954 (2% more), so PEx Easy is
  given voi’s population. Not compared: the EVSI itself; the best sizes
  smoothed by mgcv’s `gam()` (`enbs_opt()`, `enbs(smooth = TRUE)`); and
  the probability that a trial of 400 is worth its cost at 20,000 over a
  grid of populations and horizons, the same arithmetic with other
  populations, where a population or a horizon of 0 makes a population
  of 0, which
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)
  refuses. voi’s help gives the thresholds of `chemo_cea_501` as 10,000
  to 50,000 and its samples as 10,000, and the vignette gives those of
  `chemo_evsi_or` as 10,000 to 50,000: both run from 0, and
  `chemo_cea_501` holds 5,000 samples. voi’s `pop_voi()` with a discount
  rate of 0 returns the value per person times the population a year,
  ignoring the horizon; the vignette does not reach it.
- **\[discuss\]:** (1) a continuous discounting of the population in
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md),
  as in voi’s `pop_voi()` and `enbs()`, whose results now need the
  population computed by hand; (2)
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) taking
  an EVSI made elsewhere (voi’s moment matching or importance sampling),
  as [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) takes
  a PSA (D137), which would also make the cross-check’s hand-built EVSI
  unnecessary; (3) smoothing the ENBS over the sizes, in base R, as
  voi’s `enbs(smooth = TRUE)` does with mgcv, to find the best size
  between the sizes computed and through the noise of their estimates.
- **Answered (D143):** postponed. (1) and (3) were built by D213 and (2)
  by D221.

### D141. flexsurv’s vignettes — Adopted **\[discuss\]**

- **What:** the cross-check repeats what PEx Easy can compute of
  flexsurv 2.4.0’s vignettes, on their own data and fits: the user
  guide’s table of -2 log-likelihoods, numbers of parameters and AICs
  for the four models that
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits (fs1, fs2, sp1, sp3); the guide’s fs3, sp2 and sp4, whose group
  also changes an ancillary parameter, and sp1, read by
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  with their survival by group at 1, 2, 5 and 10 years; fs1’s medians;
  the supplementary examples’ medians and restricted means to 100 years;
  the multi-state vignette’s clock-forward (`cfwei`) and clock-reset
  (`crwei`) Weibull models and its competing risks from No BOS, in
  Markov cohorts; and the standardized survival vignette’s survival and
  restricted means of `model.weibull.sep`. 131 numbers, 7,306 in all.
  The guide gains a paragraph on two ways out of one state; no code of
  the package changes.
- **Why:** the earlier checks read flexsurv’s curves at given covariate
  values and compare PEx Easy’s fits, but not covariates on ancillary
  parameters, medians, restricted means or multi-state models, which the
  vignettes cover; and a multi-state model shows the error of a cohort
  that moves each person once a cycle at most.
- **How:** a number that depends on the cycles is PEx Easy’s with cycles
  of h / 2, allowed twice its change from cycles of h, plus the
  reference’s own error: 1e-5 for `pmatrix.fs()`, whose ODE solver
  (deSolve’s lsoda) runs at its default tolerances of 1e-6, and the
  error that [`integrate()`](https://rdrr.io/r/stats/integrate.html)
  reports for flexsurv’s restricted means. For an error of order p \>= 1
  the change is 2^p - 1 times the finer error, so the allowance is at
  least twice it; a median by straight lines between cycle boundaries
  likewise, wherever it falls in its cycle. The exits from No BOS share
  a cycle’s probability of leaving, 1 - (1 - p1)(1 - p2), in proportion
  to the cumulative hazards Hk = -log(1 - pk), exact for hazards
  constant within a cycle; those who reach BOS and die in the same cycle
  stay in BOS until the next, an error first order in the cycle length
  (0.0027 at 5 years with monthly cycles for cfwei, 3.3e-4 at a 96th of
  a year). `crwei`’s reference is exact, from flexsurv’s hazards and
  survival of each transition, the share in BOS by
  [`integrate()`](https://rdrr.io/r/stats/integrate.html) at a relative
  tolerance of 1e-10, rather than `pmatrix.simfs()`’s simulation. The
  exact rows have the check “flexsurv vignette”, as the article’s table
  of curves read from fitted models takes every row of the check
  “flexsurv”. The guide computes sp1’s 5-year survival of the baseline
  group as `1 - psurvspline(5, gamma = gamma, knots = sp1$knots)`,
  without sp1’s `scale = "odds"`, so on the hazard scale: 0.690, where
  [`summary()`](https://rdrr.io/r/base/summary.html) gives 0.729; the
  check adds the scale. Not compared: the guide’s own distributions,
  hazards and hazard ratios, intervals by simulation, the bootstrap or
  the delta method, the GBSG2 example (TH.data), right truncation,
  mixtures (`flexsurvmix()`), mstate, and survival standardized over the
  women’s simulated ages, expected and relative survival. Of the options
  for the package, (a) none, with the guide’s paragraph, is taken, and
  (b), a helper that writes the formulas of two or more ways out of a
  state, is the next batch (10.63).
- **\[discuss\]:** (1) probabilities that allow two moves in a cycle,
  such as the matrix exponential of a cycle’s transition intensities,
  which would make the error of models with successive transitions, such
  as illness-death, second order in the cycle length rather than
  first; (2) standardized curves in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md):
  the mean of the curves of the people of a data set, as `standsurv()`
  gives, for a varied population, where PEx Easy now gives the curve at
  given values of the covariates. (1) was built by D186 and (2) by D219.
- **Answered (D143):** flexsurv’s guide is reported (A3); two moves in a
  cycle and standardized curves are postponed (B3).

### D142. Two or more ways out of a state — Adopted **\[discuss\]**

- **What:** `competing_prob(prob, ...)` and
  `rescale_competing(prob, ..., from, to, alone = FALSE)`, exported with
  the conversion helpers
  ([`?pex_conversions`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
  allowed in formulas, listed in the app’s help on formulas and named in
  the guided note on transitions, and so in the web version, which
  builds from the same sources. The cross-check gains 39 numbers, 7,345
  in all: Gidwani and Russell’s tutorial (2020), Table 3, panel C,
  within 0.001 person; the study’s counts given back by
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  exactly; and hesim’s `expmat()` of a state with three ways out,
  exactly. The guide’s paragraph of 10.62 uses
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  and its conventions have a bullet on two or more ways out.
- **Why:** the data for a state with two or more ways out come in two
  kinds. Each way’s probability alone, as
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  writes it for a curve fitted with the other ways censored,
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  of a rate or a life table’s probability of death: used as they are,
  two such probabilities overstate leaving by p1 p2 a cycle and can add
  up to more than 1, and the guide of 10.62 wrote the share by hand,
  with [`ifelse()`](https://rdrr.io/r/base/ifelse.html) for its limits.
  The shares of a cohort that left by each way over a period, observed
  with the ways competing: converting each on its own, as
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  does (the formula for two states), ignores the competition, and the
  tutorial’s panel C projects 23.0 of 124 candidates for a heart
  transplant still waiting at 3 years, not the study’s 9; the tutorial
  names a model restructured into nodes of two branches, or
  eigendecomposition, as the solutions.
- **How:**
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  with Hk = -log1p(-pk) and H their sum, is -expm1(-H) H1 / H: 0 where H
  is 0, and where H is infinite, 1 / m for each of the m ways whose
  probability is 1 and 0 for the others. It is exact for the first move
  out of the state when the hazards keep a constant ratio within the
  cycle; a probe with two Weibull hazards (shapes 1.8 and 0.7) gave
  errors of a cycle’s probability that fell about 8-fold each time the
  cycle was halved, from 1.7e-3 at a year to 6.3e-7 at a sixteenth,
  against 4-fold for the probabilities used as they are (1.1e-2 to
  3.0e-5).
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  with Q the sum of the shares over `from`, is (q1 / Q)
  (-expm1(log1p(-Q) to / from)), exact for hazards constant over `from`,
  as
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  assumes for one way; with `alone = TRUE`, -expm1(log1p(-Q) (q1 / Q) to
  / from), the way’s probability alone, to apply a hazard ratio before
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
  `from` and `to` are matched only by name and have no defaults, so that
  periods given in place cannot be taken for shares; shares adding up to
  more than 1 + 1e-9 (`.pex_tol_cell`) are refused, with their sum to 15
  digits; in a PSA the guide draws the share that left and each way’s
  part of it, as shares drawn each on its own can add up to more than 1
  (in about 8% of samples of the tutorial’s study); values are recycled
  to the longest argument, those of full length keeping their names and
  dimensions, as in the other helpers; one way is refused, as
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  converts it. The checks of formulas refuse before the run fewer than
  two ways, an argument unknown, extra or given twice, `from` or `to`
  missing, an `alone` not written as TRUE or FALSE, and
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  given `from`, `to` or `alone`. The panel’s 15 numbers are reproduced
  from the counts within 6.4e-4 person (the tutorial does not give its
  rounding of each step; a correction, 2020;38(11):1277, concerns some
  of its equations). Not taken: a function that writes a row’s formulas
  from
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)’s
  curves, which would only put text around these two and which no page
  of the app would use, and a function of rates, more steps for the
  usual cases. The methods export is unchanged, as it explains no
  function of formulas but `surv_from_tp()`.
- **\[discuss\]:** (1) two or more ways certain on their own (pk = 1)
  share the cycle’s probability equally, its limit as their
  probabilities reach 1 together, rather than being refused; (2) the
  wizard (D124) makes each move’s yearly share of 100 people a cycle’s
  probability with
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  the formula for two states, so with cycles other than a year and two
  or more ways out of a state it does not reproduce the yearly shares;
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  would, and the wizard’s tests would change; (3)
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  could warn of a row whose
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  calls do not name the same ways.
- **Answered (D143):** the builder uses
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  (its tests may change), and the checks warn about rows whose
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  calls name different ways out (later); ways certain on their own keep
  sharing equally.
- **Built (11.39):** see D179.

------------------------------------------------------------------------

## O. The planning pause

### D143. Answers of the planning pause (21 December 2026) — Adopted

- **What:** at the user’s request, work paused after 10.63 to report
  what is done and planned and to settle the open questions, asked in
  rounds with simple pros and cons. The answers are recorded here, in
  the decisions they concern (“Answered (D143)”) and in `PLAN.md`, whose
  section 5 holds the full plan. Nothing is implemented until building
  resumes.
- **Blocked work (A):** (A1) the 67 test changes of `progress.md` 5.1
  may be made as written when building resumes (“Apply each changes but
  do not do the test runs now, we are now building”); the suite is not
  run while building, but at the testing step. (A2) WARDEN’s mistakes
  are corrected in PEx Easy’s copy, each change listed in
  `inst/COPYRIGHTS`, and a report is drafted for WARDEN’s author (“Fix
  copy, tell author”). Asked whether to call WARDEN rather than copy it:
  “If we can copy and changes packages with credit feel free to do so
  including correcting mistakes”: allowed where the license allows it
  (GPL 2 or later, GPL 3, MIT, BSD and the like; not “GPL 2 only” or
  non-commercial licenses). Base R’s `parallel` joins Imports for the
  patients’ random streams. (A3) reports to other packages are drafted
  for the user to send (“I draft, you send”): dampack, rdecision, voi,
  flexsurv, the book’s script, heemod’s vignettes and WARDEN.
- **Direction (B):** (B1) “Keep easiest now, and defer for later”,
  refined at the end: the web builds, checks and saves simulation models
  before the website’s launch, offering the model file and an R script
  at “Run”, and runs them in the browser after A2’s corrections, after a
  short timed trial run that gives the expected time. (B2) the website
  is planned now, CRAN later (“CRAN is not the endgoal, the endgoal is a
  web thing which doesn’t need CRAN”). (B2a) only those who run
  simulations should need the engine. (B2b) PEx Easy keeps its own code
  for other packages’ methods. (B2c) one source, two builds: the web app
  built from PEx Easy’s files, the corrected engine built for the
  browser by a GitHub workflow and fetched at the first simulation, the
  local package holding everything; the engine is made lighter
  (flexsurv’s uses replaced by PEx Easy’s own functions, about 35
  packages instead of 63) with that work. (B3, B4) the features for
  experts and beginners are postponed (“Postpone all not necessary now
  for later”).
- **Principles (C):** (C1) strict with unclear input, as now (“A, and
  don’t make changes now just keep planning”). (C2) the smaller points
  were gone through one by one (“B”).
- **Order:** the website goes public early: 10.64, the test changes,
  simulation models built on the web, the launch checks; then the user
  merges into `main`, turns on GitHub Pages and names the maintainer
  (D81). WARDEN’s corrections, the reports, simulations run in the
  browser and the planned improvements follow as updates.
- **Changed by D144:** 10.64 joins the testing step before the user
  approves the web version.
- **Terms:** “the desktop app” of earlier decisions is the local
  version: the PExEasy package installed in R and started with
  [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
  which opens in a browser but runs on the user’s own R, with the engine
  and every core.

### D144. Big tests only before the web approval — Adopted

- **What:** the user’s words: “don’t do big tests (until before we
  finally approve for the web version) so if we have more changes we do
  that before going online”. The big tests are the full test suite,
  `R CMD check`, the web check (D117) and the full cross-check
  (`tools/pex_crossvalidate.R`). They run once, at the testing step
  before the user approves the web version, after every change wanted
  before going online (PLAN.md 5.2, item 5); problems they find are
  fixed and checked again before the approval. 10.64, the `R CMD check`
  planned after 10.63, joins that step.
- **While building:** at its testing step a batch runs only the tests of
  the files it changes; the 67 test changes are applied without test
  runs (A1).
- **After the launch:** an update goes online when it is merged into
  `main`, so its big tests run once, before that merge (inferred from
  the same words).
- **Update (22 December 2026):** “can you postpone the validation checks
  to after I try the website (public but not announced per se)”. The
  website goes public, unannounced, after the trial pull request, whose
  checks GitHub runs anyway and whose web check guards each publication;
  the big tests and the review follow the user’s trial, before the
  announcement (PLAN.md 7.6).

### D145. Going online without contributors’ names, for now — Adopted

- **What:** the user’s words: “opine (later when going online) on what
  all info is needed, I plan to share it without specifying names of
  contributors (at the moment)”. The website may go public with PEx
  Easy’s maintainer unnamed. At the launch I give my view of the
  information the website needs (who to contact, where to report a
  problem, the license, the credits, how data is handled, what results
  may be used for), and the user decides.
- **What stays:** the credits to WARDEN’s author and contributors and to
  the methods PEx Easy reimplements (`inst/COPYRIGHTS`, `inst/CITATION`,
  [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md),
  the README): GPL 3 asks that copyright notices be kept, and these are
  not the names of PEx Easy’s contributors.
- **To weigh at the launch:** the website’s address carries the GitHub
  account’s name (`aaqibsh.github.io`), and the public repository shows
  its owner; the placeholder `maintainer@example.com` would appear on
  the site’s pages, where a project name with a contact route (such as
  the repository’s issues) may read better. CRAN still needs a named
  maintainer (D81).
- **Update (D152):** the user is named, at their request, in a note
  saying that Claude made PEx Easy from their ideas; they are not hiding
  their identity, and the account’s addresses stay. Their personal email
  address stays out of the repository.

### D146. Simulations on the web, run on the user’s computer — Adopted

- **What:** the user’s answer B1 (D143): before the launch, the web
  version builds, checks and saves simulation models, and *Run
  simulation* offers the model file and an R script with short
  instructions. It opens simulations from files, links, examples and
  *Start a new model*, with their pages, examples and help; the Cores
  boxes stay in the local version. When the model has no errors, *Run
  simulation* and every analysis of a simulation open the dialog *Run
  this simulation on your computer*, with two ways: the model file and
  the lines that install PEx Easy from GitHub and open it with
  [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
  for every result and analysis; or the R script and the lines that
  install WARDEN from CRAN and run it, for the base case only. Where a
  simulation’s results would be, the web version says where it runs and
  that *Run simulation* gives the files.
- **Why:** with D86’s refusal the web version could not hold a
  simulation at all; now one is built in the browser and run in the
  user’s own R until the engine runs in the browser (`PLAN.md` 5.3, item
  10). The two ways suit two needs: PEx Easy gives every result and
  analysis but is built from its source (Rtools on Windows, the Xcode
  command line tools on a Mac); the WARDEN script needs only CRAN’s
  packages.
- **Checked:** building, checking and saving a simulation needs no
  engine code (`progress.md` 11.2). CRAN has WARDEN 2.0.6, the version
  PEx Easy includes, so the script gives PEx Easy’s base case; after
  WARDEN’s corrections (A2) PEx Easy’s copy will differ from CRAN’s, and
  the script’s way is to be looked at again then. The repository’s name
  is in `.pex_github_repo`, which a test keeps equal to DESCRIPTION’s
  URL, as the launch may move it (D145).
- **Also:** the R script of a simulation with errors now says why it
  cannot be written, in the file and in a notification, as the report
  does; until now its download failed, in both versions.

### D147. Answers of 22 December 2026, before version 1 — Adopted

- **What:** the user’s answers to PLAN.md 6.5, E1 to E8:
  - E1: the launch is version 1.0 (1.0.0).
  - E2: WARDEN’s random numbers (D103) are corrected before the launch,
    with a stream for each patient, the same in each strategy (D143);
    D114 to D116 follow after it.
  - E3: links keep carrying a simulation’s table of patient data, with
    the note above *Copy link* (D73).
  - E4: problems are reported in GitHub’s Issues (public) and to a
    project email address (private), which the user creates and which
    names no one; it becomes the maintainer’s address in DESCRIPTION
    (D145). Issues’ form asks people never to post patient data or
    confidential models, and points to the address for those.
  - E5, E6: the rounding fix (10.63’s review) and the web check in the
    engines of Firefox and Safari come before the launch, the check in
    the three engines at each publication (“A is not for users but for
    us right then okay”: the time is spent on GitHub’s computers, and
    visitors never wait for it); the note on WARDEN’s Markov article
    (D45) and a unit for each cost (D10) come after the launch.
  - E7: once new tests show that the corrected draws are independent and
    unbiased, that hesim’s hip replacement example agrees with hesim
    (10.12) and that each old and new result differs by no more than
    chance allows, the expected numbers that the correction changes in
    existing tests are updated, each listed in progress.md.
  - E8: once the user has turned on Actions (GitHub keeps them off on
    forks, and PExEasy is a fork of WARDEN’s repository), I open a draft
    pull request from the work branch into PExEasy’s `main`:
    `R CMD check` on five systems, the website and the web check, which
    the website’s workflow then runs on pull requests too (the option
    chosen said so). Nothing is merged or published by it.
- **Order before the launch** (PLAN.md 5.2, steps 4 to 6): the rounding
  fix (11.5); Firefox and Safari, and the web check on pull requests
  (11.6); D103’s correction and 10.12 (11.7, 11.8); the testing step
  with a focused security review, then the trial pull request (11.9);
  the launch information (D145) with version 1.0.0 (11.10).
- **The user’s steps:** turn on Actions before the trial; create the
  project email address; approve; merge; turn on Pages and Issues.

### D148. A value a rounding step outside a limit is the limit — Adopted

- **What:** the helpers that formulas use (the conversions,
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) and
  the survival helpers) take a value within 1e-9 of a limit it may take
  as that limit: `1 - 0.32 - 0.68`, which a computer works out as
  -1.1e-16, is 0, and `0.34 + 0.56 + 0.1`, which it works out as
  1.0000000000000002, is 1. A limit a value may not take (1 in
  [`prob_to_odds()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  a time of 0 in
  [`prob_to_rate()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  a shape of 0) takes nothing beyond it. Values further out are refused
  as before, and the message shows them with 15 significant digits.
- **Why:** such values come only from rounding, and they were refused as
  wrong input, the sum above 1 with “but 1 was given”. The engine takes
  a transition cell within 1e-9 of 0 or 1 (`.pex_tol_cell`), and
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  the sum of its shares within 1e-9 of 1, so a model could run with a
  value that its helpers refused. In R, 6 of the 4,851 sums of three
  probabilities of two decimals that make 1 come out above 1, and 20 of
  the 99 differences `1 - a - b` where `a + b` makes 1 come out below 0.
  10.63’s review gave `0.2 + 0.7 + 0.1` as the example, wrongly: it
  gives 0.9999999999999999, which passes.
- **How:** `.pex_check_num()` returns the values with those within 1e-9
  of a closed limit set to it, and every caller takes what it returns,
  because the formulas would give NaN beyond a limit
  ([`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  raises 1 - p to a power, a Weibull curve the time). When no value is
  outside a limit, the check costs what it did. The same tolerance at a
  limit of 0 for rates and times is far below any rate or time a model
  uses, and a formula wrong by mistake goes further outside for other
  values (PSA, DSA), so no real mistake is hidden.

### D149. hesim’s individual-level hip replacement model, with no new function — Adopted **\[discuss\]**

- **What:** the cross-check runs PEx Easy’s version of hesim’s vignette
  “Time inhomogeneous Markov individual-level models” (the hip
  replacement model as a simulation in continuous time, for women aged
  60, with the parameters at their expected values) with 100,000
  patients, and hesim’s `IndivCtstm` with 400,000, and compares each
  strategy’s discounted costs, QALYs and life years and its revisions
  per patient within three standard errors of the difference: 8 numbers.
  The package does not change.
- **Why:** this is hesim’s last vignette, and the only one of a
  simulation; it found D103, so it guards the correction: with WARDEN
  2.0.6’s seeds, Standard’s costs and revisions per patient were 4.0 and
  3.7 standard errors of this difference above hesim’s.
- **How:** PEx Easy needs nothing new. Mortality by age band is an
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html) of `time` in the rate
  of [`rexp()`](https://rdrr.io/r/stats/Exponential.html), and an event
  at each change of band (5, 15 and 25 years) draws the time of death
  again, as each change of state does: exact for rates constant within
  bands, by the lack of memory of the exponential. The time to revision
  follows the Weibull curve in the time since the start, given no
  revision before
  ([`qcond_weibullPH()`](https://pexeasy.ipen.page/reference/qcond_weibullPH.md)),
  and a revision lasts a fixed year (`time + 1`), as hesim’s fixed times
  count from the time a patient enters the state, even with the forward
  clock. hesim’s continuous discount rates are annual rates of
  exp(dr) - 1. PEx Easy counts events over all patients, so the standard
  error of its revisions per patient comes from the spread of hesim’s
  patients’ counts. 10.12’s plain R simulation, which agreed with both,
  stays a prototype.
- **\[discuss\]:** (1) a function for the time to an event whose rate
  changes at given times (a piecewise exponential, as in a life table),
  which would replace the event at each change of band (exact either
  way, but simpler to write); (2) the model as an example
  ([`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)),
  a simulation with age bands; (3) the vignette’s PSA (500 samples of
  the parameters, 1,000 patients each) is not repeated, as in hesim’s
  other checks.

### D150. Limits on what a stranger’s file or link can make PEx Easy do — Adopted **\[discuss\]**

- **What:** four limits from 11.9’s security review, each with a plain
  message: (1) text that starts with `=`, `+`, `-`, `@`, a tab or a
  carriage return is written after an apostrophe in the app’s CSV
  files; (2) a link whose model would unpack to more than 5 MB, or to
  more than the link says, opens nothing, and reading stops there; (3)
  WARDEN’s two engines stop at a patient’s 100,001st event in a
  strategy; (4) a model file or link whose JSON nests more than 50
  levels outside its strings is refused before it is parsed.
- **Why:** the website opens files and links from anyone. A CSV cell
  that a spreadsheet takes for a formula can open links or run commands
  on the computer of the person who opens the file (a strategy named
  `=HYPERLINK(...)`); a link of 50,000 characters can unpack to
  gigabytes; a reaction that schedules its own event at its own time, or
  a model where no event ends the simulation, ran for ever, also in
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md);
  and JSON nested 100,000 levels deep (a link of under 1 KB) exhausts
  R’s stack, and maybe webR’s worker.
- **How:** the apostrophe is what spreadsheets show as text, as OWASP
  advises; numbers are written as before, so the files still add up. 5
  MB is the most Shiny lets a file be, and a model’s link unpacks to far
  less. 100,000 events are one a day for 270 years, and the check is one
  comparison per event. A model nests a handful of levels; the count
  drops the strings (a string ends at the first quote that no backslash
  escapes) and counts the brackets left, in one regular expression.
- **Deferred:** a link or file of a huge cohort model (hundreds of
  states, 10,000 cycles, long tunnels) runs its base case for minutes
  when it opens, and a formula can ask for a vector that memory cannot
  hold (R refuses it): what they stop is the tab or session that opens
  them, so the launch notes advise a time and memory limit per R process
  on a shared server.
- **\[discuss\]:** (1) a limit on the size of a cohort model (states x
  cycles), which would also refuse models that someone needs; (2) the
  event limit as a setting of simulation models, for models that need
  more.

### D151. One limit for the numbers that depend on chance: four standard errors — Adopted

- **What:** the cross-check’s 279 numbers that depend on chance (13
  checks: the simulations’ averages, the PSAs’ summaries, Monte Carlo
  estimates of the EVPI, EVPPI and EVSI and their standard errors) agree
  within four standard errors of their difference (`n_se` in
  `tools/pex_crossvalidate.R`), where they had three, and one
  microsimulation 1.96. The regressions of the same samples (dampack’s
  and voi’s EVPPI, 75 numbers) keep two of PEx Easy’s standard errors:
  they differ by method, not by chance. hesim’s individual-level hip
  replacement model is simulated with 200,000 patients in PEx Easy and
  1,000,000 in hesim (were 100,000 and 400,000).
- **Why:** the user’s decision (22 December 2026: “Is 4 se defendable,
  if yes say so and make this criteria now”). The numbers are judged
  together: at three, 0.75 of 279 correct numbers fall outside in an
  average run, and a correct program would fail about half its runs
  (were they independent); at four, the chance that any does is at most
  1.8% (Bonferroni, whatever their dependence), the usual correction for
  279 comparisons (3.75 for 5%, 4.13 for 1%). 11.9’s rerun met it: with
  D103’s streams, the discounted cost at death in year 5 of the
  exponential model was 3.07 standard errors below its exact value, by
  chance (the engine’s cost is the one of its times of death, which fit
  the exponential: Kolmogorov-Smirnov p = 0.17, deaths in each year
  chi-squared p = 0.26). The 279 differences fit chance: 5 beyond two
  standard errors (12.7 expected), 1 beyond three (0.75), standard
  deviation 0.9.
- **How:** a wider limit sees less: a bias of four standard errors
  passes half the time, where three catches it 84% of the time. The hip
  replacement check guards D103’s correction: WARDEN 2.0.6’s seeds put
  its standard prosthesis’s costs and revisions 4.01 and 3.68 standard
  errors above hesim’s, at the new limit. With 200,000 and 1,000,000
  patients, the costs and revisions of both prostheses would be 4.6 to
  5.3 standard errors above, for about 7 more minutes of the script’s
  50; the block then removes its objects (a million patients’ paths).
  11.7’s tests check the streams themselves against
  [`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html).

### D152. The launch information: an About page, a card in the app and version 1.0.0 — Adopted

- **What:** one page, *About PEx Easy* (`vignettes/articles/about.Rmd`,
  “About” in the site’s menu), says what a visitor needs before using
  PEx Easy: what it is; how finished it is, with its known limitations;
  how each version handles data; that results come with no warranty and
  should be checked by someone who knows the methods; how to report a
  problem; who makes it; the license and credits; how to cite it; and
  how to run it on a server (D150’s advice). The README gives each part
  in a sentence or two with a link to the page. The app’s Help page has
  a card *About PEx Easy* (`.pex_about_card()`) with the same parts in
  short and the license notice, and the web version’s welcome adds that
  models stay on the computer. Issue forms for problems and ideas
  (`.github/ISSUE_TEMPLATE/`) open with a warning that Issues are public
  and end with a required tick that the report holds no patient data,
  confidential prices or confidential models; blank issues are off. The
  version is 1.0.0 (E1) and the title “Point-and-Click Decision Models
  for Health Technology Assessment” (64 characters, under CRAN’s 65):
  the README, DESCRIPTION,
  [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md),
  the guide and the web app’s title described cohort models only.
- **Why:** D145: I give my view of the information the website needs,
  and the user decides. GPL 3 asks an interactive program to show a
  copyright notice, that there is no warranty, and how to read the
  license (its “Appropriate Legal Notices”); the app showed none.
  Visitors who open the app from a link may never see the site, so the
  card is in the app. Issues can be read by anyone, so the forms warn
  before anything is written.
- **How:** the project’s address lives only in DESCRIPTION’s maintainer:
  the About page shows it once it is not the placeholder
  (`@example.com`), and the README, the card and the forms link to the
  page’s section on reporting, so the address changes in one place. The
  site’s address is `.pex_site_url`, which a test keeps equal to
  DESCRIPTION’s URL. The texts on data rest on facts checked: the web
  build loads nothing from other hosts; a link keeps its model after the
  \# sign, which browsers do not send; the app keeps one cookie,
  `pexeasy_view`; GitHub Pages logs each visitor’s IP address for
  security. The copyright line is “the PEx Easy authors”, which names no
  one (D145); WARDEN’s notice and contributors are kept.
- **\[discuss\]:** (1) the texts: the page, the README’s sections, the
  card and the forms; (2) the title; (3) the copyright line; (4) the
  known limitations listed; (5) the website’s and repository’s addresses
  carry the account’s name (`aaqibsh.github.io`,
  `github.com/aaqibsh/PExEasy`): keep them, move the repository to an
  organization before the launch, or use a domain of the project’s own;
  6.  the project’s address, once created, goes into DESCRIPTION’s
      maintainer.
- **Decided:** the user’s answers of 22 December 2026. (1) to (4):
  “Approve as it and add a note like This website was made by Claude,
  under the ideas of Muhammad Aaqib Shamim”. The note reads “PEx Easy
  was made by Claude, Anthropic’s AI model, from the ideas of Muhammad
  Aaqib Shamim”: PEx Easy rather than the website, which also holds
  WARDEN’s articles, and the AI model named so that readers know what
  Claude is. It is on the About page (*Who made PEx Easy*), in the
  README, in the app’s card and in the website’s footer, which pkgdown
  filled from DESCRIPTION: “Developed by PEx Easy maintainer, Javier
  Sanchez Alvarez”, as if WARDEN’s author had made PEx Easy; the footer
  now names WARDEN’s author as its author (11.11). (5): the account’s
  addresses stay (“I am not hiding identity per se, no issues if
  deciphered”); where the website is hosted is discussed next. (6) waits
  for the address.
- **Update (11.12):** the user’s message of 22 December 2026. (6) The
  project’s address is <support@ipen.page> (“Add <support@ipen.page> as
  a contact point”): DESCRIPTION’s maintainer, which the About page
  shows, and the card, the README, the issue forms and
  `.github/SECURITY.md`; the maintainer’s name stays “PEx Easy
  maintainer” until the user decides (PLAN.md 7.5, F2). The note reads
  “PEx Easy was made by Claude, from the ideas of Muhammad Aaqib Shamim”
  (“remove anthropics ai model”) and is no longer in the footer (“Why do
  we need it in the footer everywhere it would look odd”), whose left
  part stays empty, as pkgdown’s default named WARDEN’s author as PEx
  Easy’s developer.
- **Update (11.14):** the user’s message of 22 December 2026 (“can use
  maintainers and I will add names later (remind before v1 after my
  personal test)”): the name stays “PEx Easy maintainer” for the trial;
  the user gives the names before the release, and I ask for them once
  the trial is over (PLAN.md 7.7, item 13).
- **Update (11.15):** G1 (PLAN.md 7.7), “All Q as recommended”: the
  card’s email address opens in a new tab, like its other links, so the
  app never leaves its page. Two of the card’s tests changed with that
  answer: 11.10’s no longer expects the About page’s report section, a
  link the card dropped in 11.12, and 11.12’s expects the email link’s
  `target` and `rel`.

### D153. Installing PEx Easy from R-universe — Adopted

- **What:** the README and the web version’s dialog for running a
  simulation install PEx Easy with one line of R from R-universe
  (`https://aaqibsh.r-universe.dev`), with shiny, bslib and jsonlite
  from CRAN; the line that installs it from GitHub stays beside it. The
  dialog takes the address from `.pex_universe_url`, made from the owner
  in `.pex_github_repo`, which a test keeps equal to DESCRIPTION’s URL.
- **Why:** WARDEN’s engine is C++, so installing from GitHub builds it,
  which needs Rtools on Windows or Apple’s command line tools on a Mac:
  often forbidden on work computers, slow, and confusing for beginners.
  R-universe, run by rOpenSci, builds ready-made copies of the
  repository’s default branch, which it checks for changes every hour. A
  web user who runs a simulation on the desktop then gets PEx Easy’s
  engine (D103) in one line, rather than CRAN’s WARDEN.
- **How:** R-universe’s documentation (docs.r-universe.dev) names
  ready-made copies for the current release of R and its development
  version, says nothing of older versions, and gives Linux’s copies only
  at an address of their own; elsewhere
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  takes the source, and R builds the package. The texts say so: where
  R-universe has no ready-made copy (an older version of R, or Linux), R
  builds PEx Easy.
- **Decided:** the user’s answer to F3 (PLAN.md 7.5) of 22 December
  2026: “if r-universe is good go ahead”. The user sets it up after the
  merge, since the default branch holds WARDEN until then: a public
  repository named `aaqibsh.r-universe.dev` holding a file
  `packages.json` that names the package and its repository, and
  R-universe’s GitHub app on that repository and PExEasy. The trial
  checks the line.

### D154. The project’s notes stay out of the website — Adopted

- **What:** `PLAN.md` and `progress.md` are in the folder `notes/`,
  which the website does not publish. `DECISIONS.md` stays in the top
  folder, where the website publishes it as a page, since the README and
  the About page point readers to it. All three stay public in the
  repository, and none is in the built package. The code’s comments name
  `notes/progress.md`; this file’s references to `PLAN.md` and
  `progress.md`, written before the move, mean the files in `notes/`.
- **Why:** pkgdown publishes every Markdown file of the top folder (and
  of `.github/`) as a page, with no setting to leave one out (pkgdown
  2.2.1’s `package_mds()`). The site’s build on the trial pull request
  wrote `PLAN.html` and `progress.html` (about 24,000 lines), pages that
  no menu links to but that the site’s map and search list.
- **Decided:** option B of the question asked during the trial pull
  request (11.16), answered on 22 December 2026 with “Do all the things
  for release except big checks”. Not chosen: A, leaving them as pages,
  and C, moving `DECISIONS.md` too, with the README and the About page
  pointing at the repository’s copy.

### D155. The website at the project’s own address — Adopted

- **What:** the website and the app are served at
  `https://pexeasy.ipen.page/` and `https://pexeasy.ipen.page/app/`, by
  GitHub Pages as before, from the public repository and the same
  workflow. `_pkgdown.yml`, DESCRIPTION’s URL, `.pex_site_url`, the
  README and the issue forms name this address; GitHub sends the
  github.io address to it. Addresses written in this file before D155
  are those of the time.
- **Why:** the user wants PEx Easy on their own website, whose domain is
  the project’s (that of <support@ipen.page>). A name of that domain
  keeps the address if the site ever moves host, and takes the GitHub
  account’s name out of it.
- **How:** for a site published from a branch, GitHub keeps the custom
  domain in a file `CNAME` at the branch’s root. The workflow replaces
  the branch `gh-pages` with `docs/` at each publication, so the file
  must be in `docs/`: pkgdown writes it when `_pkgdown.yml`‘s `url` is a
  domain’s root, which a test keeps, with the forms’ links. The domain’s
  DNS, at Cloudflare, needs a CNAME record from `pexeasy` to
  `aaqibsh.github.io`, “DNS only”: behind Cloudflare’s proxy GitHub
  cannot confirm the domain or issue its HTTPS certificate. A `.page`
  address works only over HTTPS, so it shows an error until GitHub has
  the certificate. The record comes before the merge, so that the
  github.io address works until the new one does.
- **Decided:** the user’s answer of 23 December 2026, after the merge of
  the trial pull request: “Keep it A and enable. Once ready, tell me I
  will shift to my website developer and ask him to link the website to
  this (he will work on my laptop) / It’s cloud flare”. Option A of
  three: the site at a name of the user’s domain, the code public. Not
  chosen: B, a folder of the main site; C, a private repository. The
  name `pexeasy` was the one proposed; another is a change of the same
  lines.
- **Update (24 December 2026, the developer):** the card on ipen.page
  reads “Open PExEasy” and opens the home page, not the app, through
  www.IPEN.Page/PExEasy (a temporary redirect, 302, to
  <https://pexeasy.ipen.page/>), so that first visits see what the tool
  is before the 65 MB app loads. That address goes on posters, papers
  and emails; the package and the site keep
  <https://pexeasy.ipen.page/>, the address of the pages themselves.

### D156. The website served by Cloudflare Pages — Adopted

- **What:** Cloudflare Pages serves the website and the app at
  `https://pexeasy.ipen.page/`, from the branch `gh-pages` of the public
  repository. This overrules D155’s hosting by GitHub Pages; the
  address, the workflow and what it publishes stay as D155 says. The
  Cloudflare Pages project `pexeasy` has `gh-pages` as its production
  branch, no build command and the branch’s root as its output, and
  publishes each push within about a minute; preview deployments are
  off. The DNS record is `CNAME pexeasy` to `pexeasy.pages.dev`,
  proxied, and no record points to GitHub. The address handed out,
  `www.IPEN.Page/PExEasy`, sends visitors to the site in any spelling,
  by a rule of the IPEN website.
- **Rules:** the workflow keeps publishing `docs/` to `gh-pages`, at the
  branch’s root. The file `CNAME` stays: pkgdown writes it from
  `_pkgdown.yml`’s `url`, which stays `https://pexeasy.ipen.page/`, and
  Cloudflare ignores it. GitHub Pages is never turned on for this
  repository with the custom domain, so that one host alone answers for
  the address. `https://aaqibsh.github.io/PExEasy/` answers “not found”
  and sends nobody on; it was never handed out.
- **What Cloudflare adds** (seen on 23 December 2026): its Web Analytics
  script on every page, from `static.cloudflareinsights.com`; email
  address obfuscation, which replaces `support@ipen.page` in the pages
  with a link that a script decodes; a browser cache of 4 hours for
  scripts and other static files, while pages are checked at each visit.
  The first visit to the app after the publication took about 75 s while
  Cloudflare filled its cache; later visits started it in 27 to 55 s in
  the checks of `tools/check_pexeasy_live.js`.
- **Why:** the developer linked the address with Cloudflare Pages, where
  the domain’s DNS is. Cloudflare serves the site with its own
  certificate, and nothing at GitHub has to know the domain.
- **Decided:** the developer’s notes, relayed by the user on 23 December
  2026 with “Please bring the repository in line”. Open with the user:
  Cloudflare’s analytics and email obfuscation, which the About page and
  the app’s card then describe (progress.md 11.18).

### D157. Checks by level: minimal for each publication — Adopted

- **What:** previews, work in progress, are not checked (D158). Each
  publication, of a small or a big change, gets one check: after the
  merge into `main`, the website’s workflow builds the site and the app,
  and `tools/check_pexeasy_live.js` serves the built files on the
  workflow’s machine and checks in Chromium that the app starts and
  shows the HIV example’s ICERs; then it publishes, and a failure
  publishes nothing, so the site stays as it was. No workflow runs on
  pull requests, and no check runs twice. Before a release, everything
  runs, started by hand: R CMD check on Windows and Linux
  (`R-CMD-check.yaml`) and on macOS (`R-CMD-check-macos.yaml`), the web
  check in three engines compared with R (the website’s workflow with
  `check: full`, which publishes only from `main`), the live site in
  three engines (`check-live.yaml`), the whole test suite, the
  cross-check with other packages and the reviews (D144). As it works,
  Claude runs the tests of the files it changes.
- **Rules:** the website’s workflow publishes only from `main`. The
  README shows no badge of R CMD check, which runs only before a
  release; R-universe’s can replace it (D153).
- **Why:** waiting for checks of every change held the work up; the user
  asked for minimal checks until a release.
- **Overrules:** the checks on every pull request and the web check in
  three engines before each publication (D117, D147’s E5, E6 and E8).
- **Decided:** the user, 23 December 2026: “Defer those extensive
  changes also only to release for publishing small changes or big
  changes, whatever it is. Just do minimal checks, and even for that
  merge thing, just check minimal that it works in one browser, and
  that’s enough. Please do not repeat such checks.” (progress.md 11.19)

### D158. Previews at their own address — Adopted

- **What:** `preview.yaml` builds the website and the app from each push
  to a working branch (`claude/**`), or from any branch when started by
  hand, without checks, and publishes them to the branch `preview`, one
  commit with `preview-source.txt` naming the commit shown. Cloudflare
  Pages shows that branch at `https://preview.pexeasy.pages.dev/` once
  the developer turns on preview deployments for it alone. When only the
  app’s sources changed since the commit last shown (`R/pex_*.R`,
  `R/calculator_f.R`, `inst/pexeasy/`, `tools/build_pexeasy_web.R`),
  only the app is rebuilt, in a few minutes; otherwise the whole site.
- **Rules:** a push that changes only `notes/`, `tests/` or `.claude/`
  builds nothing. A preview is never the address handed out, and
  screenshots go with it only when they help.
- **Decided:** the user’s “3A (screenshots not always universally)”, 23
  December 2026 (progress.md 11.19).
- **Done (24 December 2026, the developer):** Cloudflare builds previews
  for the branch `preview` alone, from its next push; Browser Cache TTL
  is “Respect Existing Headers” for all of ipen.page, so scripts and
  styles revalidate at each visit (`max-age=0, must-revalidate`; an
  unchanged file answers 304) and an update shows at once.
- **Changed (24 December 2026, my call):** previews start by themselves
  only from pushes to the main working branch,
  `claude/magical-faraday-im7csx`; any branch can still start one by
  hand. The user asked how to work on the project in another chat “such
  that we can merge the works safely”: a second chat works on a branch
  of its own, and as the one address shows one branch, its pushes would
  have replaced the preview with a version without this chat’s work, and
  this chat’s pushes its own. A new main working branch changes the name
  in `preview.yaml`.

### D159. Authors and credits — Adopted

- **What:** DESCRIPTION’s authors are the maintainer (“PExEasy
  maintainer”, author and maintainer); WARDEN’s author, Javier Sanchez
  Alvarez, is a contributor and copyright holder, and its contributors
  Gabriel Lemyre and Valerie Aponte Ribero are contributors. The README,
  the About page,
  [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md),
  the app’s card, the Description and the citation’s header say that an
  adapted version of WARDEN’s engine runs the patient-level simulations
  alone, what was adapted (each patient’s own random numbers, the limit
  on events, values checked before WARDEN’s compiled code, the corrected
  Markov article), and that PExEasy builds on shiny, bslib, jsonlite,
  Rcpp, webR and Shinylive, reimplements methods of others
  (inst/COPYRIGHTS section 2) and is checked against eleven packages.
- **Rules:** WARDEN’s authors are named wherever its code is credited.
  Corrections are claimed of WARDEN alone.
- **Decided:** the user’s “1A”, 23 December 2026, with “somehow
  mentioned that Warden is used only for one specific mode, that is
  patient-level simulations, and even in that we have made improvements,
  so it’s an adapted version of Warden” (progress.md 11.19).

### D160. The name written PExEasy — Adopted

- **What:** the name is written “PExEasy” everywhere: the website, the
  app, messages, reports, files written and the documentation. Saved
  models’ label is “PExEasy model”; reading ignores the label, so files
  saved with “PEx Easy model” still open. DECISIONS.md and the notes
  keep the name as it was written then.
- **Decided:** the user’s “2B”, 23 December 2026 (progress.md 11.19).

### D161. Cloudflare’s analytics kept, email obfuscation on — Adopted

- **What:** Cloudflare Web Analytics keeps counting visits, and the plan
  for GoatCounter is dropped. Cloudflare’s email obfuscation stays on
  (visitors who block scripts, or copy the text, see “\[email
  protected\]” in place of <support@ipen.page>), and the developer sets
  Browser Cache TTL to “Respect existing headers”. The About page, the
  README and the app’s card say that Cloudflare serves the website, sees
  the IP address of each visit and counts visits without keeping
  anything in the browser.
- **Decided:** the user, 23 December 2026: “rest as recommended”, and
  “As recommended and go ahead” to the explanation of email obfuscation
  (progress.md 11.19).
- **Changed:** the user, 24 December 2026: “Update the developer
  document to let email scrambling be there I don’t see an issue”.
  Obfuscation, first to be turned off, stays on; the developer’s
  document (rev 24) lists three changes and asks to leave it on.

### D162. Simulations built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124) asks in step 3 how the
  model follows the people: as one group in cycles (a Markov model, as
  before) or one person at a time (a patient-level simulation). The
  other steps ask the same questions. A simulation also asks for the
  spread of the ages at the start (a standard deviation) and the number
  of people to simulate (1,000).
- **How:** the moves out of a state are competing times drawn from
  exponential distributions: the yearly numbers give the rate of leaving
  the state, shared among its moves in proportion to their numbers, so
  that without death from other causes the yearly numbers hold exactly;
  a hazard ratio multiplies the rate of its move. Death from other
  causes is drawn once for each person, from a Gompertz distribution at
  the person’s own age (the yearly risk doubles every 8 years, as in
  D124), and ages from a normal distribution kept between 0 and 100. A
  person’s random numbers are the same in every strategy until their
  paths part. Step 8 runs the simulation on the desktop (at most 10,000
  people) and gives each strategy’s years lived, QALYs, causes of death,
  share alive at the end and cost, and checks chance; the website, which
  does not run simulations (D146), gives the average time in each state
  and the checks of the answers.
- **Why:** the user, 23 December 2026: “Can you continue working on
  features that enable for simulation building? … please build the
  simulation model or method that building feature. Please build that
  now.” Running simulations in the browser stays later (PLAN.md 5.3 item
  10).
- **\[discuss\]:** (1) more questions for simulations: one-off costs and
  losses of quality of life at a move, events that recur (such as
  exacerbations), risks that change with the time spent in a state, and
  characteristics other than age; (2) the Markov builder converts each
  move alone
  ([`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
  which differs a little from the shared rates where a state has several
  moves and the cycle is shorter than a year: should it use
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  (D142)?; (3) 1,000 people by default; (4) a simulation refuses moves
  out of a state that add up to 100 of 100, and 100 of 100 deaths from
  other causes: with a risk that stays the same, some people always stay
  a whole year.

### D163. One-off costs and drops in quality of life built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124, D162) asks, in step 6,
  for one-off costs per person: each strategy’s at the start, such as an
  operation, and the cost of arriving in each state that people reach,
  such as the acute care of a stroke, or, for death, the care at the end
  of life. In step 7 it asks for drops in quality of life that last some
  weeks: with each strategy at the start, and on arriving in each living
  state that people reach. A blank box is 0, as in the other tables.
- **How:** a drop of d for w weeks is a loss of d × w × 7 / 365.25
  QALYs, counted in full when it starts. A Markov model holds the
  answers as values at the start (D98) and on entry, the costs in a cost
  category `one_off`; a simulation sets the items `one_off` (a cost) and
  `one_off_qaly` (QALYs) in the reactions to the start and to each move,
  counted once at the time of the event (instant outcomes, discounted to
  that time). Each answer is a parameter (`c_start_<strategy>`,
  `c_arrive_<state>`, `u_drop_...` and `drop_weeks_...`). A drop is a
  number from 0 to 1 and lasts at most 52 weeks; a drop needs its weeks,
  and weeks need a drop.
- **Why:** the user, 23 December 2026: “Continue building simulation for
  our model / Take logical practical (to help us complete) calls and we
  discuss later” (progress.md 11.21); D162’s first point to discuss.
- **\[discuss\]:** (1) the costs and drops of arriving in a state are
  the same in every strategy, and only those at the start differ by
  strategy; (2) a drop counts in full when it starts, even for people
  who die or move on within its weeks, and lasts at most 52 weeks (a
  longer change is better as a state of its own); (3) the cost of dying
  is the same whatever the cause, as death is one state; (4) a drop is
  at most 1, so that a percentage typed as 20 is refused; (5) D162’s
  points (2) to (4) stay as they are until we discuss them.

### D164. Events that happen again and again, built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124, D162, D163) asks, in
  step 2, for events that can happen again and again while people stay
  in a state, such as an exacerbation, a fall or a stay in hospital (one
  per line, optional). Step 4 asks how many times a year each event
  happens to a person in each living state, on average; step 5 each
  strategy’s rate ratio for each event; step 6 the cost of each event;
  step 7 a drop in quality of life for some weeks at each event. A blank
  box is 0, or 1 for a rate ratio, as in the other tables.
- **How:** each answer is a parameter (`rate_<event>_<state>`,
  `rr_<strategy>_<event>`, `c_event_<event>`, `u_drop_event_<event>` and
  `drop_weeks_event_<event>`). A Markov model adds, in each state, the
  yearly cost of its events (rate × rate ratio × cost) in a cost
  category `events` and takes their yearly loss of QALYs (rate × rate
  ratio × drop × weeks × 7 / 365.25) from the state’s quality of life,
  with a row for each strategy where their rate ratios make them differ.
  A simulation draws each event’s times at its yearly rate in the state
  each person is in (items `rate_<event>`), again after each event and
  anew on each move; with rate ratios, at the highest rate among the
  strategies, each strategy keeping each event with the chance of its
  rate ratio divided by the highest (thinning), so that the strategies
  draw the same random numbers while their people are in the same state.
  The items `n_<event>` count the events kept (outcomes of kind other),
  `events` holds their costs and `one_off_qaly` their drops, counted at
  once (D163). Step 8 tells the events per person.
- **Why:** the user, 23 December 2026: “Continue building simulation for
  our model / Take logical practical (to help us complete) calls and we
  discuss later” (progress.md 11.22); recurrent events are common in
  chronic diseases and the builder had no way to give them.
- **\[discuss\]:** (1) an event does not change the state: a death it
  causes is a move to death in step 4, with no case fatality of its
  own; (2) the numbers are yearly rates per person, as trials report
  annualized rates, not “of 100 people”; (3) a strategy’s rate ratio is
  the same in every state, and an event’s cost and drop are the same in
  every strategy and state; (4) a drop counts in full when the event
  happens, as in D163, and an event’s drops must fit in a year (the most
  it happens a year, with the rate ratios, times its weeks, at most 52
  weeks); (5) a Markov model counts the events’ costs and losses spread
  over the time in the state, their expected values; (6) a simulation
  takes at most 52 events a year (once a week), rate ratios included, so
  that it runs in reasonable time, and step 8 simulates fewer people
  when events are frequent (about 100,000 event draws at most, and at
  least 100 people); (7) a name whose key would end in a name WARDEN
  keeps for itself, such as “undisc”, takes the kind and position as its
  key, like a name without letters (also states and strategies); and a
  name the builder makes for a parameter, a calculation, an item or an
  event that is WARDEN’s own or ends in one of its endings, such as
  `c_max_cycles` (strategy “Max”, state “Cycles”), takes “\_2” as a
  repeated name does (added at implementation).
- **Also at implementation:** step 8’s run can take some seconds, so
  step 7’s last message goes as Next is pressed and a progress bar shows
  the run (before, the message stayed on screen until the run ended).

### D165. Moves that differ in the first year in a state, built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124, D162 to D164) asks, in
  step 4, for the moves that differ in the first year after people
  arrive in a state, such as a high risk of death just after a stroke or
  an operation: an optional table, like the table of moves, of how many
  of 100 people who have just arrived in a state (or start there) are in
  another state a year later. A blank box is the same as in the table of
  moves, which then holds for each year after the first; 0 means that
  nobody makes the move in the first year. A move can happen in the
  first year alone.
- **How:** each first-year number is a parameter
  (`p_first_<from>_<to>`). A Markov model’s move out of such a state is
  `ifelse(time_in_state < 1, <first year>, <later years>)`, each
  converted to a cycle as the moves are, and the state follows the time
  spent in it for a year (Track time in state up to: a year’s cycles
  plus one, so 2, 3, 5 or 13). A simulation gives the moves out of such
  a state first-year rates (calculations `r_first_<from>_<to>`, from the
  first-year numbers as D162 makes the rates from the yearly numbers),
  draws them on arriving in the state (or at the start), and draws them
  again at the later rates one year after arriving, at an event
  `year_in_<state>`, which a move to another state removes; a move with
  a number of 0 in a period is not drawn in it (and a year after
  arriving, one without a later number goes). With rates that stay the
  same within each year and times that have no memory, the times follow
  both yearly numbers exactly. A hazard ratio of step 5 changes the move
  in both periods. Step 8 checks both periods, and the website’s average
  stay in a state takes both rates.
- **Why:** the user, 23 December 2026: “Continue building simulation for
  our model / Take logical practical (to help us complete) calls and we
  discuss later” (progress.md 11.23); D162’s first point to discuss
  (“risks that change with the time spent in a state”).
- **\[discuss\]:** (1) only the first year differs, with one change one
  year after arriving: risks that change gradually (such as a Weibull
  curve) or at other times are not asked; (2) in the state where people
  start, the first year is the model’s first year; (3) a hazard ratio is
  the same in the first year and later; (4) the events that happen again
  and again (D164), the costs and the qualities of life do not change
  with the time in a state (D163’s costs and drops of arriving cover
  what happens on arrival); (5) a blank first-year box is the same as
  later, though a blank box is 0 in the other tables, because a
  first-year number is an exception to the table of moves; (6) a Markov
  model follows the time in a state for one year only: after Create, a
  shorter cycle needs the state’s “Track time in state up to” raised to
  a year’s cycles plus one, or the first year would never end; (7) in a
  simulation, every move out of a state with first-year numbers has a
  first-year rate, since the rates of a state’s moves share the total of
  its numbers (D162).

### D166. Characteristics other than age, built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124, D162 to D165) asks, for
  a simulation, in step 3 for the characteristics of the people other
  than age that change their risks, such as being a woman, smoking or
  having diabetes, one per line (optional). Step 5 asks how many of 100
  people have each at the start and, as studies report them, its hazard
  ratio for each move and for death from other causes and its rate ratio
  for each event (a blank box is 1, no change). The numbers of steps 3
  and 4 are then those of the people with none of the characteristics.
- **How:** each answer is a parameter (`share_<c>`,
  `hr_<c>_<from>_<to>`, `hr_<c>_other_death`, `rr_<c>_<event>`). Each
  person draws each characteristic once, at the start, with the chance
  of its share (items `has_<c>`, 1 or 0, at the level of the person, so
  the same in every strategy, and among the results as the share who
  have it). A person’s hazard ratio of a move is the product of those of
  the characteristics they have (items `hr_person_<from>_<to>` =
  `hr_<c>_<from>_<to>^has_<c>` × …, likewise `hr_person_other_death` and
  `rr_person_<event>`), which multiplies the rate of the move (in both
  periods where the first year differs, D165), the Gompertz rate of
  death from other causes, and the rate of each event, with the
  strategies’ ratios. Step 5 checks the answers and keeps each event at
  most 52 times a year for the people with every characteristic that
  raises it; step 8 asks to check a characteristic that nobody or
  everybody has, or that changes no risk; the website’s average stays
  are those of the people with none.
- **Why:** the user, 23 December 2026: “Continue building simulation for
  our model / Take logical practical (to help us complete) calls and we
  discuss later” (progress.md 11.24); D162’s first point to discuss
  (“characteristics other than age”).
- **\[discuss\]:** (1) yes-or-no characteristics only: one measured as a
  number, such as the body mass index or the blood pressure, needs a
  distribution and a hazard ratio per unit, and is not asked; (2) the
  characteristics are drawn independently of each other and of age (for
  example, diabetes is not more common in older people); (3) the numbers
  of steps 3 and 4 are those of the people with none of the
  characteristics: a study’s numbers for a mixed group need converting
  first, as the builder does not adjust them so that the group’s average
  matches; (4) characteristics change the risks alone, not the costs or
  the qualities of life, and do not change with time; (5) the hazard
  ratios of several characteristics multiply (no interactions), and a
  strategy’s hazard ratio is the same whatever the characteristics; (6)
  simulations alone: a Markov model follows one group, so the builder
  does not ask (subgroups, D87, compare groups after Create); (7) a
  characteristic’s hazard ratio is the same in the first year in a state
  and later (D165); (8) after the tests’ first run, which they all
  passed, the browser walk found that two characteristics that both
  change death from other causes stopped the model from being built (the
  items counted two of the person’s ratios where there is one), which no
  test covered: the code was corrected and one test added (“a simulation
  multiplies the characteristics’ ratios of death from other causes”).

### D167. How long a strategy’s effect and yearly costs last, built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* (D124, D162 to D166) asks, in
  step 5, for how many years from the start each strategy’s effect lasts
  (its hazard ratios and rate ratios against the first strategy), and in
  step 6 for how many years from the start each strategy’s yearly costs
  last, such as a drug given for two years. A blank box is the whole
  time. After its effect ends, a strategy’s people have the risks of the
  first strategy’s people; after its yearly costs end, only the care
  goes on.
- **How:** each answer is a parameter (`years_effect_<strategy>`,
  `years_cost_<strategy>`), made only where it changes something (a
  ratio other than 1, a yearly cost above 0). A Markov model gives each
  such strategy a calculation, the share of each cycle before the end
  (`effect_share_<strategy>`, `cost_share_<strategy>` =
  `pmin(pmax((years - time) / cycle_length, 0), 1)`), which weights its
  hazard ratios (`1 + (hr - 1) * share`, exact for rates constant within
  the cycle), its rate ratios and its yearly costs. A simulation draws
  each move of such a strategy at the rate with its hazard ratio until
  the end and at the rate without it after, from one draw of an
  exponential distribution of rate 1 (item `hazard_draw`), so that every
  strategy still draws one number per move; keeps an event’s draws with
  the strategy’s rate ratio before the end and 1 after; and stops its
  yearly costs at the event `treatment_end`, scheduled at the start for
  each such strategy, after which arriving in a state costs it nothing
  more. Step 5 checks the years (above 0, given once, not for the first
  strategy) and, in a Markov model, the moves out of each state in the
  cycle in which an effect ends; step 6 checks the years of the costs;
  step 8 asks to check years given to a strategy with no ratio other
  than 1, or with no yearly cost; a Markov model’s events per person
  count the rate ratios only while they hold; the website’s stays of
  such a strategy say that they are at its rates while its effect lasts.
- **Why:** the user, 23 December 2026: “Continue building simulation for
  our model / Take logical practical (to help us complete) calls and we
  discuss later” (progress.md 11.25). With D162’s first point done
  (11.21 to 11.24), how long a treatment works and how long it is given
  are among the assumptions of most appraisals, such as an effect that
  stops at the end of a trial’s follow-up.
- **\[discuss\]:** (1) the effect stops at once, not gradually: a waning
  over some years, as many appraisals assume, is not asked (a formula
  can use
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)
  after Create); (2) the years count from the start, for everyone, not
  from when a person enters a state; (3) the effect and the costs end at
  the same time for every person of a strategy, so stopping early, such
  as for side effects, is not asked; (4) after its effect ends, a
  strategy’s people have the first strategy’s risks in both periods of
  D165, and characteristics (D166) keep their ratios;
  5.  the one-off costs and drops at the start (D163) do not depend on
      these years; (6) the years of the effect and of the costs are
      asked apart, as an effect can outlast a treatment, or end before
      it stops;
  6.  found after the tests were written: years below 0, which only an
      edit after Create can give (such as a normal distribution in the
      probabilistic analysis), count as 0 in a Markov model and in a
      simulation’s later draws, but not in the simulation’s rows at the
      start, where the run stops with WARDEN’s message when a time falls
      before the start, or, with a hazard ratio above 1, the first moves
      come hr - 1 years late. The fix, `max(0, years)` in two rows at
      the start, changes two expected rows of the tests, which needs the
      user’s permission; years of 0 run as they should (the strategy
      then gives the first strategy’s results).

### D168. A simulation’s survival, results by time horizon and budget impact — Adopted **\[discuss\]**

- **What:** the analyses that read the results of each cycle of a cohort
  model now take a simulation’s base case, from its results of each year
  and its survival (9.12a):
  [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md),
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md),
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  (with
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md))
  and
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md).
  The app shows the cards *Survival*, *Results by time horizon* and
  *Budget impact* for simulations; the report and the methods file add
  their sections.
- **How:** a simulation’s one curve, “Alive (overall survival)”, is the
  share of its patients whose simulation has not ended, a step curve:
  its median is the first time the share is 50% or less, its mean the
  area under it, and it has no share at the end (the curve is 0 there).
  The comparison with observed survival reads the step curve up to each
  strategy’s last end time. The horizons are whole years. The budget
  impact takes, for the people who start a strategy in a year, the
  simulated patients’ mean undiscounted cost in each later year of the
  simulation, by cost outcome (the categories of a simulation), and 0
  after the simulation’s last year. A simulation’s observed survival and
  budget table are checked as a cohort model’s.
- **Why:** the user, 24 December 2026: “Please continue building the due
  features of patient simulation … and do not stop but continue working
  documenting decisions” (progress.md 11.26); 9.12b was specified on 13
  December, after 5.1’s item 16.
- **\[discuss\]:** (1) the curve is the share whose simulation has not
  ended: it is overall survival when a patient’s simulation ends at
  death, but a model that ends every simulation at a time horizon (an
  event that ends it) has a curve that falls to 0 there; (2) the mean is
  the area under the curve, the mean time to the end of a simulation,
  which is the undiscounted life years only when every patient’s first
  event is at time 0 or values accumulate backward (with a first event
  after 0, nothing counts before it); (3) the PSA and the scenario
  analysis of a simulation give no budget impact, as they keep no yearly
  costs (doing so would keep each sample’s patients, or each
  scenario’s): the budget impact of a scenario is that of its model, run
  on its own; (4) a budget longer than the simulation is not refused, as
  a cohort model’s longer than its time horizon is: the simulation’s
  costs are 0 after its last event; (5) a renamed cost outcome is not
  followed by the saved choice of the budget’s categories, which then
  keeps the others, or all of them if none is left (as for cost
  categories that no longer exist); (6) the threshold and two-way
  analyses keep refusing simulations until their own batch (11.27); (7)
  overall survival in the observed table may be written “Overall
  survival”, as the grid offers it and a blank curve becomes, or “Alive
  (overall survival)”, the name the survival tables give it, in every
  type of model: the specification named only the second for a
  simulation, which the grid would then have refused; (8) the cards
  *Survival* and *Results by time horizon* are shown for simulations,
  which the test “the parts of the app that need time or states are
  shown for models with cycles” does not expect: it fails until the user
  allows its change (progress.md 11.26).

### D169. A simulation’s threshold and two-way analyses — Adopted **\[discuss\]**

- **What:**
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  and
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  take patient-level simulations (on the desktop; the web version gives
  the files that run them on the user’s computer, as for a simulation’s
  other analyses). The app shows the *Threshold* card and the *Two-way*
  tab for simulations; the report and the methods file describe them.
- **How:** each value, or combination of values, is a run of the
  simulation with every other input at its base-case value. Every run
  simulates the same patients with the same random numbers (the model’s
  seed and each patient’s own stream, D103), as the one-way analysis
  does, so the net benefit changes only with the parameters (common
  random numbers) and the base case is that of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md). A
  simulation’s thresholds are located to a millionth of the range
  searched (a cohort model’s to 1e-14 of it), as each step of the search
  is a run of the simulation. The results printed, shown in the app and
  reported carry a note: every run had the same patients, and other
  patients would move the result by its Monte Carlo error. The defaults
  stay (50 values; 31 x 31): the app adds an 11 x 11 grid for every
  model and, for a simulation, estimates the time from the base case’s
  run and asks before an analysis of more than two minutes, as for the
  PSA. (Planned, then dropped: a change to the budget lines of a
  simulation’s R script. A simulation’s R script is WARDEN’s script of
  its base case alone, `.pex_des_script()`, with no analyses, so there
  was nothing left over from 11.26; see progress.md 11.27.)
- **Why:** the user, 24 December 2026: “Please continue building the due
  features of patient simulation … and do not stop but continue working
  documenting decisions” (progress.md 11.27); D86’s phase 2 left these
  two analyses for later.
- **\[discuss\]:** (1) a simulation’s threshold is that of its simulated
  patients: with another seed, or more patients, it moves by its Monte
  Carlo error, which is not computed
  ([`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  shows that of the base case); (2) the search’s precision, a millionth
  of the range, is coarser than a cohort model’s, as each step costs a
  run; (3) the defaults of 50 values and a 31 x 31 grid are kept for
  simulations, rather than defaults that depend on the type of model,
  since the grid size is saved with the model (31 unless chosen) and the
  R script writes it only when it is not 31: an R call without `n` can
  take long (961 runs for the two-way), which the help says; (4) the
  runs are not spread over several cores (WARDEN’s parallel runs split
  the simulations of a PSA, not sensitivity runs); (5) the app’s
  estimate for a threshold analysis counts its values, two runs of the
  base case and 15 steps of the search, and says “about”; (6) the base
  case’s net benefit in the result of
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  (`base$inmb`) no longer carries the intervention’s name, for every
  type of model, as its value (`base$value`) never did (found by the new
  test, which compares it with a plain number).

### D170. WARDEN’s distribution helpers corrected in PExEasy’s copy — Adopted **\[discuss\]**

- **What:** D114’s problems 3, 4, 6 and 7 are corrected in PExEasy’s
  copy of WARDEN (`R/calculator_f.R`, `src/condq.cpp` and
  `src/rpoisgamma_rcpp.cpp`, each with a notice at its top, listed in
  `inst/COPYRIGHTS`), and D114’s tests of problems 3, 4 and 6 run
  without their skips:
  - 3.  [`rcond_gompertz()`](https://pexeasy.ipen.page/reference/rcond_gompertz.md),
        [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md),
        [`pcond_gompertz()`](https://pexeasy.ipen.page/reference/pcond_gompertz.md)
        and
        [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md)
        take a shape of 0, the exponential distribution, and with a
        shape below 0 give Inf to the share that never has the event,
        where WARDEN gave NaN or drew only among those who have it.
  - 4.  [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md)
        and
        [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md)
        give the mean for a standard error of 0, where WARDEN gave 0.5,
        and
        [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
        gives it without the warning “NaNs produced”; a mean of 0 or 1
        gives no warning either.
  - 6.  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
        sets the seed before drawing the rates of `theta`, so that a
        seed gives the same draws, and without `theta` gives the rate as
        each one’s `ind_rate`, where it stopped with an error.
  - 7.  the help of
        [`pcond_gompertz()`](https://pexeasy.ipen.page/reference/pcond_gompertz.md)
        names the probability of the event, and that of
        [`cond_dirichlet()`](https://pexeasy.ipen.page/reference/cond_dirichlet.md)
        the vector it returns. The help of
        [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
        says what `beta_tx` does for each distribution (2), and that of
        [`rdirichlet_prob()`](https://pexeasy.ipen.page/reference/rdirichlet_prob.md)
        what its standard errors are, with examples whose rows sum to 1
        (5). Draws with a positive Gompertz shape, with standard errors
        above 0 and of
        [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
        without `theta` or without a seed are WARDEN’s, number for
        number (the new tests compare them with WARDEN’s formulas).
- **How:** a shape of 0 takes the exponential’s formula; below 0, the
  argument of the logarithm is kept at 0 or above
  ([`pmax()`](https://rdrr.io/r/base/Extremes.html) in R,
  `std::max(x, -1.0)` in [`log1p()`](https://rdrr.io/r/base/Log.html) in
  C++), which gives Inf where WARDEN’s gave NaN;
  [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md)
  without an upper bound draws its uniform numbers up to 1. A standard
  error of 0 gives the beta helpers Inf shapes, for which
  [`rbeta()`](https://rdrr.io/r/stats/Beta.html) uses no random numbers
  (as WARDEN’s Inf shapes of a mean inside 0 to 1 did), then the mean;
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
  gives those cells shape and scale 1 before
  [`qgamma()`](https://rdrr.io/r/stats/GammaDist.html), then the mean.
- **Why:** D143 (A2): “corrected in PEx Easy’s copy, each change listed
  in `inst/COPYRIGHTS`, and reported to WARDEN’s author”; the user, 24
  December 2026: “Please continue building the due features of patient
  simulation … and do not stop but continue working documenting
  decisions” (progress.md 11.28).
- **\[discuss\]:** (1) problem 1,
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)’s
  normal draws 1 below `coef1` by default, is not corrected yet: the
  correction (`beta_tx = NULL` by default, no effect for any
  distribution) would make
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  warning untrue, and its test “a normal draw of draw_tte() without
  beta_tx warns that it is 1 lower than coef1” could then only be
  removed, which needs the user’s leave (asked); (2) problem 2,
  `beta_tx`’s directions, is WARDEN’s design and stays, now described in
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)’s
  help; (3)
  [`rpoisgamma_rcpp()`](https://pexeasy.ipen.page/reference/rpoisgamma_rcpp.md),
  the compiled copy of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  that no formula calls, is corrected likewise: the seed before the
  rates, and without `theta` the rate as `ind_rate`, where WARDEN gave
  NA; its table with the rates was a plain list, also with `theta` (a
  column added to an Rcpp DataFrame drops its class; found by the new
  test), and is now a data frame, as
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)’s; (4)
  the conditional Gompertz shapes stay out of the arguments that take
  any number (`.pex_des_signed_args`), so
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  still warns where a normal parameter gives their shape, as the test
  “pex_validate does not warn about normal parameters where simulations
  take any number” expects; adding them would need that test changed
  (asked); (5) only
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)’s
  own seed changes draws:
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) sets
  its seed itself and calls
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  without one, so the example `exacerbations` (D131) draws the same
  numbers as before, and WARDEN’s articles and the cross-check use
  positive Gompertz shapes and standard errors above 0, so the
  validation CSV keeps its numbers;
  6.  [`rdirichlet_prob()`](https://pexeasy.ipen.page/reference/rdirichlet_prob.md)’s
      draws are unchanged: a Dirichlet distribution cannot match a
      standard error for every cell, so problem 5 is documented, not
      corrected; (7) a mean of 0 or 1 with a standard error of 0 was
      found while implementing; its test was written and run before its
      code (progress.md 11.28, item 5).

### D171. WARDEN’s `qtimecov()` and `luck_adj()` corrected in PExEasy’s copy — Adopted **\[discuss\]**

- **What:** (11.29) D115’s problems, corrected in PExEasy’s copy of
  WARDEN’s compiled code (`src/condq.cpp`, `src/adj_luck.cpp`):
  - 1.  at each step of `dt`,
        [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
        takes the time left from the step’s own time, with the survival
        there under the step’s values of `a` and `b`, so its times are
        those of the curve whose `a` and `b` change at the steps, for
        every distribution (WARDEN took the time left from the previous
        step: right only for “exp”);
  - (2, 3) the last step ends at `max_time`: a later time comes back as
    `max_time` also within the first step, and the luck it returns is
    that of `max_time`, so two calls chained at `max_time` give the time
    of one; a `max_time` equal to `start_time` gives `start_time` and
    the luck as given;
  - (4, 7) it refuses a `dt` that is not a number above 0, a
    `start_time` that is not a finite number of 0 or more, a `max_time`
    that is not finite or is before `start_time`, a luck outside 0 to
    below 1, and an `a` or `b` that is not one finite number of its
    distribution’s range (D115’s rules: the means of “lnorm” and “norm”
    any; the rates of “exp” and “gompertz” and the scale of “weibullPH”
    0 or more; the others above 0, a Gompertz shape too), naming the
    value and the time; a time to the event that is not a number stops
    it with an error;
  - 5.  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)
        refuses survivals of a length other than 1 or the luck’s, where
        it read past their end;
  - 8.  the steps end at `start_time` plus whole multiples of `dt`,
        where WARDEN added `dt` step by step: from a start of 0, the
        steps of 0.1 land on whole years;
  - (10, found while implementing) the loop computes with the log of the
    survival, and the quantiles of the normal, lognormal and gamma
    curves take the upper tail as its log: WARDEN’s
    `1 - S(t) * (1 - luck)` rounded to 1, so no event, for a patient
    about 8 standard deviations into the tail of a step’s curve, as
    after a mean that drops below the time (a normal mean from 50 to
    35.5 at year 40, SD 0.5: `max_time` for 40.04).
- **How:** one loop over the steps: a step from `time` to
  \`min(start_time
  - k \* dt,
    max_time)`returns the event if it comes within the step; otherwise the luck moves to the step's end under the step's values, and the next step evaluates`a`and`b`and the survival at its start (two survival values a step, as before, as logs). A luck of 0 gives`start_time\`.
    The checks are compiled: they add a few nanoseconds to a step.
    PExEasy’s own checks in R stay, with their words and before the run
    where they can.
- **Why:** D143 (A2): “corrected in PEx Easy’s copy, each change listed
  in `inst/COPYRIGHTS`, and reported to WARDEN’s author”; the user, 24
  December 2026: “Please continue building the due features of patient
  simulation … and do not stop but continue working documenting
  decisions” (progress.md 11.29).
- **\[discuss\]:** (1)
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  still warns that a
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) with a
  distribution other than “exp” and a `dt` above 0.1 gives times that
  are slightly off, which is no longer true; its test (test-pex_des_f.R,
  “qtimecov() warns of a distribution other than "exp" with dt above
  0.1, refuses dt or max_time of 0”) expects the warning, so the
  warning, its part of the test and its sentence in NEWS wait for the
  user’s leave (asked); (2) a Gompertz shape of 0 or below is refused by
  the corrected
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md), as
  PExEasy’s formulas refuse it: taking it, as the corrected
  [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md)
  does (D170), would make the reason in PExEasy’s message (“WARDEN’s
  qtimecov() gives no time for a Gompertz shape of 0 or below”) untrue,
  and that message’s test would need to change (asked); (3) the steps
  start at `start_time`, as in WARDEN, not at multiples of `dt` from 0:
  a formula that changes at whole years is followed exactly with
  `dt = 1` from a start at a whole year; steps at multiples of `dt`
  would follow it from any start, but not a formula that changes at a
  time after the start, such as a year after an event; (4) a logical
  value of `a` or `b` is taken as 0 or 1, as R’s functions take it and
  as PExEasy’s checks did; a factor, text, a list or several values are
  refused; (5) a luck of 0 gives `start_time` for every curve, the
  quantile at 0, where WARDEN gave NaN, or `max_time` with a hazard of
  0;
  6.  `b_fun` is not called for “exp”, which has no `b`, and a
      distribution that has one stops without `b_fun`; (7) PExEasy’s
      formulas still refuse a `start_time` not before `max_time` (the
      time would be `max_time`) and more than a million steps, which the
      corrected
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      takes; (8) PExEasy’s checks of `a` and `b` at each step, in R, add
      7% to 39% to a run and could go now that
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      checks the values itself, with its words in place of PExEasy’s,
      which name `at`: kept; (9) models whose
      [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
      takes “exp” with steps that add up exactly (the examples, WARDEN’s
      articles and the cross-check: `dt = 1`) keep their numbers;
      formulas of the time with `dt = 0.1` from a start of 0 now change
      at whole years, where WARDEN changed a step late or early; the
      times of other distributions change, now right; (10) WARDEN’s
      exported
      [`qcond_norm()`](https://pexeasy.ipen.page/reference/qcond_norm.md),
      [`qcond_lnorm()`](https://pexeasy.ipen.page/reference/qcond_lnorm.md)
      and
      [`qcond_gamma()`](https://pexeasy.ipen.page/reference/qcond_gamma.md)
      keep the lower tail: they take the survival `s_obs` from the
      caller, which loses the tail itself when written as
      `1 - pnorm(...)`; taking the log of `s_obs` in them would help
      only callers who give it exactly (not done; D114’s helpers).

### D172. WARDEN’s results summaries corrected in PExEasy’s copy — Adopted **\[discuss\]**

- **What:** (11.30) D116’s problems, corrected in PExEasy’s copy of
  WARDEN’s `R/results_summary_f.R`:
  - 1.  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
        takes in each simulation the arm with the largest net benefit,
        whatever its sign (ties to the first of `interventions`, as
        before and as
        [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md)),
        so a sample whose net benefits are all 0 or below counts for its
        best arm;
  - 2.  [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
        and
        [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
        give as the ICER and ICUR (and their undiscounted forms) the
        ratio of the mean increments, each mean as the table shows it,
        with no interval: the cell reads “7,167 (NA; NA)”;
  - 3.  an `arm` that is not one of the results’ arms, or not one value,
        stops with a message that names it and the arms;
  - 4.  a simulation that failed under `continue_on_error` (NULL) is
        skipped wherever it is:
        [`extract_psa_result()`](https://pexeasy.ipen.page/reference/extract_psa_result.md)
        numbers its rows by the simulations’ places, the summaries,
        [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
        and
        [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
        take the arms from the first simulation that ran, and
        [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
        summarizes each analysis over its own simulations;
  - (5, 6)
    [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
    [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) take
    one threshold, give each threshold back as given, and
    [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
    gives one row per threshold;
  - 7.  the reference arm’s ICER, ICUR and INMB of the PSA summaries are
        NA, as in
        [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md);
  - (8, found while designing) at a threshold where a simulation’s net
    benefit is missing,
    [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
    gives NA, where WARDEN gave 0 to every arm;
    [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
    [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
    refuse `interventions` that are not arms of the results, naming
    them;
    [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md)
    says that the simulation it is given did not run, and
    [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md),
    [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
    [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) that
    no simulation of the analysis ran; the print method names the arms
    of the first simulation that ran;
  - 9.  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
        and
        [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md)
        build their long tables without tidyr’s `gather()`, which
        PExEasy used nowhere else: tidyr moves from Imports to Suggests,
        where WARDEN’s articles
        ([`library(tidyr)`](https://tidyr.tidyverse.org)) still find it.
- **Why:** D116: the curve is the probability that each arm has the
  largest net benefit; the ratio of the mean increments is the estimate
  that follows from the theory (Stinnett and Paltiel 1997), and ratios
  whose denominator can be 0 or change sign have no meaningful mean or
  percentiles (Briggs and Fenn 1998; O’Brien and Briggs 2002), which is
  why the INMB carries the interval; the other problems stopped with
  unclear errors or summarized the wrong simulations without a word.
- **How:** D116’s seven skipped tests run; new tests for (8); 5.1 item
  39’s last part (A1) compares
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) with
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) at
  every threshold in WARDEN’s uncertainty article. WARDEN’s articles
  print other ICERs and curves (D116 said so); the uncertainty article
  draws the frontier as the curve of the arm with the largest expected
  net benefit, where it drew every arm’s curve as steps. PExEasy’s
  analyses do not call these functions, so its models’ results do not
  change. The validation article and the cross-check compare the curves
  where every sample’s largest net benefit is above 0 until the
  release’s full cross-check (D157) compares them at every threshold.
- **\[discuss\]:** (1) the ICER cell’s form “(NA; NA)” (no interval),
  not the percentiles of the ratios or Fieller’s interval; (2) NA, not
  0, at a threshold with a missing net benefit; (3) the additions of
  (8); (4) tidyr in Suggests (9); (5) not changed:
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) call
  dplyr, which WARDEN lists in Suggests, so they stop without it (“there
  is no package called ‘dplyr’”); a check with a clear message, or base
  R in their place, would change WARDEN’s code further.

### D173. An effect that fades away gradually, built step by step — Adopted **\[discuss\]**

- **Status:** built (progress.md 11.31); its tests are written and wait
  for the testing pass (user, 24 December 2026: very minimal tests while
  building).
- **What:** *Build a model step by step* (D124, D162 to D167) asks, in
  step 5, next to the years that each strategy’s effect lasts (now “in
  full”), over how many years after that it fades away: its hazard
  ratios and rate ratios against the first strategy move evenly to 1, as
  WARDEN’s
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) of
  type “linear”. A blank box is no fading: the effect stops at once, as
  in D167. With fading years, the years in full may be 0, for an effect
  that fades from the start.
- **How:** each answer is a parameter (`years_fade_<strategy>`, right
  after `years_effect_<strategy>`), made only where the years of effect
  are kept. A Markov model’s `effect_share_<strategy>` becomes the
  average share of the effect over the cycle, in closed form, so the
  cycle’s cumulative hazard and its expected events stay exact for rates
  constant within a cycle. A simulation draws each move of such a
  strategy by inverting its cumulative hazard exactly, from the one draw
  of D167 (`hazard_draw`): at the rate with the hazard ratio while the
  effect lasts in full, then over the fading part, where the cumulative
  hazard is a quadratic whose stable root gives the time, then at the
  rate alone; items `effect_share` (the share of the effect at the time)
  and `fade_draw` (the part of the draw used while it fades) keep the
  formulas readable. An event of such a strategy keeps its draws with
  the rate ratio of the share at the event’s time, which keeps thinning
  exact. Step 5 checks the fading years (above 0, given once, not for
  the first strategy, only with years of effect) and, in a Markov model,
  the moves out of each state in every cycle in which the effect fades;
  step 8 names the fading years in its prompt on years that change
  nothing, counts a Markov model’s events with the fading shares, and
  the website’s stays say how long the effect lasts in full and fades.
- **Why:** D167’s first \[discuss\] point, on the user’s standing
  request of 24 December 2026 (“Please continue building the due
  features of patient simulation … and do not stop but continue working
  documenting decisions”; progress.md 11.31): an effect that is kept for
  some years and then wanes over some more is a common assumption of
  appraisals, which the builder could not express.
- **Checked:** before the tests, both closed forms against an exact
  piecewise integral written apart (20,000 random cases each, with years
  in full of 0 and below, fading years of 0, below 0 and 1e-9, rates of
  0 and hazard ratios of 0, 1 and above): largest differences 1.3e-14
  for the Markov share and 1.4e-11 (relative) for the simulation’s
  times.
- **\[discuss\]:** (1) the fading is linear on the scale of the ratios,
  as WARDEN’s default, not on the log scale
  ([`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)‘s
  “exponential”); (2) the yearly costs do not fade, as a treatment is
  given or not (D167’s years of costs stop at once); (3) the
  characteristics’ ratios (D166) do not fade; (4) the fading counts from
  the start, as the years in full (D167 point 2); (5) fading years of 0
  or below, which only an edit after Create can give, stop the effect at
  once at the end of the years in full, and years in full below 0 start
  the fading before the start, in both kinds of model.

### D174. PExEasy presented as a tool of its own, crediting WARDEN among the tools it builds on — Adopted

- **Status:** the user’s answers of 24 December 2026, over three rounds,
  are final (below); built in progress.md 11.32, while 11.31 waits.
- **Why:** the user (24 December 2026): “At many places, this website
  just feels like a second version of the WARDEN package, whereas in
  actuality, this website is a new tool that solves a new problem
  statement and addresses a need, and uses many existing solutions for
  it, one of which is this package … It should look like a tool that
  addresses a need and where crediting things it may credit WARDEN also,
  just like many other things I’m using.” The audit found WARDEN’s 13
  articles in the site’s menu, its 81 functions under four “adapted from
  WARDEN” titles of the Reference (PExEasy’s own under “PExEasy (cohort
  models)”), 13 of the app’s 20 examples labelled “(WARDEN’s example)”,
  WARDEN first and longest in every credit, and an R script for WARDEN
  from CRAN in the web version’s run box, while PExEasy’s own code is
  about three times WARDEN’s (about 41,000 lines against 13,000) and
  WARDEN’s engine serves one of its four kinds of model.
- **Answers:**
  1.  (1A) The need, in one line, on the README (the site’s home), in
      DESCRIPTION, About and the app: “Health economic models without
      code: build, check and analyze the decision models that HTA needs,
      in your browser, free, with every result reproducible in R.”
  2.  (2A, and 4 “as recommended”) WARDEN’s 13 articles leave the site
      and the repository; their models stay as examples and in the
      tests, and the credits link to WARDEN’s own site.
  3.  Reference page: one toolkit sorted by task, PExEasy’s functions in
      task sections and the engine’s in one section, “Write a simulation
      in R code”, whose short description alone names WARDEN. A list of
      improvements there and a credit line on each engine page were “an
      overdo don’t mention much act pragmatically”.
  4.  (4A, names “fine”) The 13 examples are named by what they model,
      their source credited in their descriptions, with new R names
      (`ssd_sim`, `markov_sim`, `ranges_sim`, `ssd_streams_sim`,
      `ebc_sim`, `ebc_psa_sim`, `cycles_sim`, `no_cycles_sim`,
      `ipd_sim`, `colon_sim`, `colon_cycles_sim`, `beds_sim`,
      `scotcvd_sim`); the old names still work. Examples from other
      packages, “Whichever, we have already validated, for whichever you
      already have all the data, please go ahead”: the cross-check’s
      knee replacement (rdecision SM02), prosthetic heart valve (SM00),
      Tegaderm (DT02), diet or exercise (DT00) and hesim’s
      individual-level hip replacement; not the heart transplant
      candidates (“so just remove it”). Each description credits the
      published article first and then the package whose documentation
      we took the example from, so that it reads as “a conscious step
      from our side to credit the package”. More simulations: DARTH’s
      Sick-Sicker microsimulation (Krijkamp et al.
      2018. now; hesim’s three-state cancer simulation “if not very
            tough”, else after the engine corrections: deferred, as it
            needs curves fitted to hesim’s data and a check against
            hesim. The list is “a mix categorized by type”, not WARDEN’s
            examples first or last, “and if possible, bring more
            examples”.
  5.  (5A) One even “Built with” list naming the many tools PExEasy
      uses; the detailed list of changes to WARDEN’s code moves to the
      copyright notes.
  6.  (6A) “PExEasy’s simulation engine (adapted from WARDEN)” at the
      first mention, then “the simulation engine”; WARDEN stays cited.
  7.  (7A) The run box offers PExEasy alone (the model file and an R
      script with
      [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy)), with a
      note that the script also runs with WARDEN from CRAN, which draws
      other numbers.
  8.  (8A) WARDEN’s authors stay in the authors list, the only outside
      names, as no other package’s code is included. The note follows
      the user’s order: PExEasy does many things; patient-level
      simulation is one; for it PExEasy built its model builder and the
      rest; to run the events it adapted WARDEN’s engine rather than
      write one; then, in detail, how it improved the engine (errors
      corrected, streams per patient, values checked, a limit on
      events), stated as facts.
  9.  Tests (question 3 “as you recommended”): the expected wording of
      existing tests may change to the new wording; no numbers, no
      checks removed.
  10. The GitHub repository’s description and topics: later, before the
      public release, “be specific. We have to market our product. So
      say how” (a TODO).
- **Built** (progress.md 11.32): the 26 examples and their groups in the
  app (`"hiv"` still the first choice and
  [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)’s
  default); the Reference by task in `_pkgdown.yml`; WARDEN’s articles,
  their menu, the two unused logos and `VignetteBuilder` removed; the
  README, About,
  [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md),
  DESCRIPTION and CITATION rewritten from the line, with “Built with”
  and the engine note; “the simulation engine” in the app, report,
  methods, messages, roxygen, guide and validation article.
- **Calls made, to discuss** \[discuss\]:
  1.  `"tegaderm_tree"` has no PSA distributions: the vignette’s
      lognormal ratios are fitted to a mean, and PExEasy’s lognormal
      value is a median.
  2.  The cross-check’s checks “WARDEN simulation, closed forms” and
      “WARDEN simulation, other packages” became “Simulation, closed
      forms” and “Simulation, other packages”; the other WARDEN labels
      stay, as their rows are compared with WARDEN’s own code. The
      source “counted backward as on this website” became “counted
      backward (D45)”, as the copy of the article is gone.
  3.  ggplot2, kableExtra and tidyr left Suggests: only the removed
      articles used them (D172’s tidyr in Suggests is therefore moot).
  4.  The internal builders were renamed after the new ids
      (`.pex_example_ssd_sim()` and the others).
  5.  `"tkr"` counts with the trapezoid: its costs are rdecision’s
      either way, and its QALYs times 1.035^(1/24) are rdecision’s
      (rdecision discounts each cycle at its middle).
  6.  The cohort examples’ `name` fields stay as they were; only the
      app’s labels changed.
  7.  `"sick_sicker_microsim"`’s costs were 2.27 standard errors from
      the cohort’s at seed 1 with 20,000 patients; seeds 7 and 99 gave
      0.12 and 0.6, so chance.
  8.  Messages say “the simulation engine”; the constrained-model
      warning no longer says “as WARDEN’s articles do”; the guided note
      on “forward” says “the default, forward from each event, is the
      usual one”.
  9.  Roxygen links name the functions alone (“\[run_sim()\]”, not
      “WARDEN’s \[run_sim()\]”);
      [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)’s
      `n` says “(default 20)”.
  10. The guide’s limit “WARDEN’s code statements …” reads “Code
      statements in simulations, and Sobol points”.
  11. `inst/COPYRIGHTS` says WARDEN’s articles and logos are not
      included (removed on 24 December 2026) and that 13 examples credit
      them; the notes on edits to the removed articles went.
  12. The About card’s first paragraph is the line in the card’s words;
      the card keeps its four links.
  13. The NEWS bullet on WARDEN’s Markov article on the site went, its
      content folded into
      [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)’s
      bullet; the
      [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
      bullet no longer says threshold, two-way, horizon, survival and
      budget impact are unavailable for simulations (D168, D169), only
      results by health state.

### D175. hesim’s three-state cancer simulation as an example — Adopted **\[discuss\]**

- **Status:** built (progress.md 11.33).
- **What:** `pex_example("cancer_sim")`, “Cancer: stable disease,
  progression and death (Incerti and Jansen 2021)”, the worked example
  of the paper on hesim (Incerti and Jansen 2021, arXiv:2102.09437,
  section 4.1): an individual-level continuous-time model of two new
  first-line treatments (New 1, New 2) against standard of care (SOC),
  for 1,000 patients whose age (normal, mean 45, standard deviation 7)
  and sex (51% women) are drawn at the start. From stable disease,
  progression and death follow Weibull curves fitted to hesim’s
  simulated data `onc3`, one per transition, with the strategy, sex and
  age acting on the log of the scale (flexsurv’s parametrization); after
  progression, death follows a Weibull curve of the time since
  progression (the clock restarts), with sex and age but no treatment
  effect; everybody dies at 100 at the latest. Utilities 0.8 and 0.6,
  medical costs 2,000 and 9,500 a year by state; first-line drugs 2,000,
  12,000 and 15,000 a year; after progression every patient takes the
  same second line, 1,500 a year for 3 months and 1,200 after; costs and
  QALYs discounted continuously at 3%.
- **How:** patient items draw the age and sex and give each patient the
  three scales (`scale_sp_pt`, `scale_sd_pt`, `scale_pd_pt`); reactions
  of each strategy schedule its times from stable disease with its
  effect, `exp(b_new1_sp)` and so on, so that no formula names a
  strategy; the first-line drug cost is set by each strategy’s reaction
  to `start`; `progression` sets the utility and costs of progression,
  schedules `later_2l` (the cheaper second line) 3 months later and
  moves `death` to a Weibull time from progression; `old_age` ends the
  patient at `max(0, max_age - age)`. The 16 curve parameters are the
  paper’s fits, refitted with its code (flexsurv 2.4.0, hesim 0.5.8’s
  `onc3`) and kept to 7 significant digits; the release script accepts
  them within a tenth of each coefficient’s standard error of its own
  fits, as the likelihood of the curve from progression is flat in its
  scale and age (age is not centred), so that runs of the same fit
  differ by a few hundredths of a standard error.
- **Why:** the user’s request of 24 December 2026 (“resume the engine
  correction so that we can bring the cancer thing”), D174’s deferred
  item. The engine corrections it waited for were done in 11.28 to
  11.30; the four still open (normal draws, two Gompertz edge cases, a
  warning) touch neither Weibull draws nor this model.
- **Checked (minimal, as the user asked: “keep test minimal at low
  counts”):** hesim’s own simulation of the same model with fixed values
  (1,000,000 patients, run once for the test’s reference means) gives
  6.600, 7.123 and 7.544 QALYs and 62,502, 125,413 and 153,067 in costs,
  next to the paper’s PSA means (6.58, 7.10, 7.52; 62,136, 124,687,
  152,146); PExEasy with 1,000 patients agrees within 0.7 standard
  errors on 12 numbers (QALYs, undiscounted QALYs and life years,
  costs). The cross-check block (hesim with large runs) runs at the
  release.
- **\[discuss\]:** (1) the population is drawn in the model (items), as
  the paper draws it, not given as a table of patients; (2) the
  utilities and medical costs carry the paper’s distributions (beta with
  SEs 0.02 and 0.05; gamma with the SE equal to the mean), but the
  curves’ coefficients have none, as their correlations would need the
  covariance matrices (97 numbers): a PSA of the example varies the
  utilities and medical costs only, which its description says (hesim’s
  PSA also draws the coefficients); (3) the willingness to pay is
  100,000, the paper’s ICER table’s, and the currency US dollars;
  4.  hesim’s continuous 3% is entered as exp(0.03) − 1, as in the hip
      replacement simulation (D149).

### D176. Results by health state for patient-level simulations — Adopted **\[discuss\]**

- **Status:** built (progress.md 11.35).
- **What:** `pex_settings(state_item = )` names an item of each patient
  (level `patient` or `patient_strategy`, not an outcome) that holds the
  health state. The base case keeps its value after each event (WARDEN’s
  `input_out`, only in the run that keeps the patients’ data), and
  `.pex_des_by_state()` sums each patient’s life years, QALYs and costs
  into the states: a time between two events counts for the state the
  patient is in during it (accumulated forward, the state after the
  event that starts it; backward, the state after the event before it),
  and a value counted at an event for the state after the event, so a
  cost of dying appears in the death state. The states are the item’s
  values, numbers (and FALSE, TRUE) in increasing order, texts in the
  order they first appear.
  [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md),
  the app’s Results page (its table now shows for every model but a
  tree), the report and the methods take them.
- **Why:** D59’s table was refused for simulations (“events rather than
  health states”), but submissions report disaggregated results for
  patient-level models too, and simulations usually keep the state in an
  item (`thr_sim`, `sick_sicker_microsim`).
- **\[discuss\]:** (1) at most 50 states; (2) an item that is missing,
  holds NA, several values or more than 50 values gives a warning and no
  table rather than an error, as the run’s other results stand; (3)
  numeric states are shown as numbers (labels could come later); (4)
  accumulated backward, a patient’s time before their first event counts
  for the state after that event, as the value before it is not recorded
  (no time is lost when the first event is at time 0, as in most
  examples); (5) the examples `thr_sim` and `sick_sicker_microsim` set
  the item (their state numbers, which the item’s description explains);
  the builder’s simulations do not yet, as their tests list the items
  built (a test change for the user); (6) only the base case is split
  (one-way analyses, PSA and scenarios are not).
- **Test:** “the parts of the app that need time or states are shown for
  models with cycles” now also expects `res_by_state` among the cycles’
  panels; open question 5’s proposed change (11.26) moves it to the
  `not_tree` check with `res_survival` and `res_horizon`.

### D177. A simulation’s patients in each health state over time — Adopted **\[discuss\]**

- **What:** a simulation with the setting `state_item` (D176) keeps
  `state_trace` in its results: the share of the patients of each
  strategy in each value of the item, at times 0, dt, 2 dt and so on
  before the end of the last patient’s simulation, dt a round number (1,
  2, 2.5 or 5 times a power of 10) that gives at most 500 times. A
  patient is in the state of their last event at or before the time, and
  before their first event in its state. Once their simulation has
  ended, a patient is in the state of their last event if no patient
  spends time in that state (such as a state set at death), and
  otherwise dead, as the survival curve counts them (D168): in the state
  named Dead, which is added unless the states have one and dropped when
  it stays at 0.
  [`pex_plot_trace()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws it; the app shows it in a card *Patients in each health state*
  (its own ids, so the cohort trace’s card and question 5’s test are
  unchanged); the report adds a figure and the methods a sentence.
- **Why:** the cohort trace is a model’s basic check of its states, and
  a simulation had none. Counting at fixed times keeps the plot and the
  app’s readout small for any number of patients; the rule for ended
  patients gives the natural trace both when the item has a value for
  death (`sick_sicker_microsim`’s 4) and when it keeps the last state at
  death (`thr_sim`), and the share not dead equals the survival curve.
- **\[discuss\]:** (1) the rule that picks the state of ended patients
  from the data (a value in which no patient spends time); (2) the times
  on a grid of at most 500 rather than every change; (3) the last time
  is just before the end of the last simulation, so a common horizon
  does not show every patient as dead at its end.
- **Test:** “a simulation’s trace counts its patients in each health
  state over time” (test-pex_des_f.R) and “the results of a simulation
  plot its patients in each health state” (test-pex_app_f.R), not run
  yet.

### D178. A unit for each cost category, per cycle or per year — Adopted **\[discuss\]**

- **What:** the answer to D10 (D143). `cost_categories` gains `unit`:
  `"cycle"` (the default, and what a blank or a file written before
  means) or `"year"`. In Markov and partitioned survival models, the
  costs of a category per year in `state_values` are multiplied by the
  cycle length in each cycle’s costs, by state and in the budget impact;
  one-off costs and costs at the start are counted once whatever the
  unit, and trees and simulations ignore it.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses other units. The app’s table of cost categories has a column
  *Costs in the states* (per cycle, per year; not for trees and
  simulations), and each cost column of the state values says “(per
  year)” or “(per cycle)”. The report’s and the methods’ table of
  categories adds the unit, and their sentence on costs and the methods’
  definition of a cycle’s cost mention the costs per year, only when a
  category is per year, so other models’ documents are unchanged.
- **Why:** a cost a year typed into a model with monthly cycles counted
  12 times without a word, the likeliest serious mistake of a beginner.
- **\[discuss\]:** (1) the unit is per category rather than per cell: a
  grid cell has no room for one, and a model that needs both units uses
  two categories; (2) the default stays per cycle, as files written
  before were; (3) the warning about negative costs gives the value
  typed, not the cost of a cycle; (4) the builder’s Markov models still
  write costs a year times the cycle length (their tests list the
  formulas).
- **Test:** “cost categories are per cycle unless their unit says per
  year” (test-pex_model_f.R), “a cost category’s costs per year count
  for the length of each cycle” (test-pex_engine_f.R), “cost categories
  say whether their costs in the states are per cycle or per year”
  (test-pex_app_grid_f.R), “a cost category’s unit is saved, and files
  without units read as per cycle” (test-pex_io_f.R), not run yet.

### D179. The builder’s competing ways out and the check of their calls — Adopted **\[discuss\]**

- **What:** the answers of D142 (D143). *Build a model step by step*
  makes the yearly numbers of a state with two or more ways out a
  cycle’s probabilities with
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  the way’s own number first; one way out keeps
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
  A strategy’s hazard ratio applies to its way’s probability alone
  (`alone = TRUE`) before
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  combines the ways. In the first year in a state whose moves differ
  then (D165), every move out of it takes the first year’s ways (a blank
  box is the later number), not only the moves with a first-year number.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns when a strategy’s moves out of a state name different sets of
  ways in their
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  calls: each move with a call must name every set that another move of
  the row names, so the first year’s and the later ways of the builder’s
  models pass.
- **Why:** with monthly cycles, the old formulas kept 88.2 of 100 in
  Healthy after a year where the answers (10 and 2 of 100 leave) say 88;
  the competing ways keep 88.0 (11.39’s smoke run). The hazard ratio on
  a way alone is the competing-risks model of constant hazards that the
  simulations the builder makes already use (a rate of leaving shared by
  the numbers, the ratio multiplying its way’s rate), so both kinds of
  model of the same answers now agree.
- **\[discuss\]:** (1) a strategy’s hazard ratio changes the other ways
  too: with Statin’s 0.5 on Healthy to Sick, 2.05 of 100 die from
  Healthy in a year, not 2, as fewer leave by the slowed way; (2) a move
  without its own first-year number takes the first year’s
  competition; (3) the warning does not look at
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  calls, nor at moves of a row written without
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
- **Test:** “pex_validate warns of moves out of a state whose
  competing_prob() names other ways” (test-pex_model_f.R), not run yet;
  the builder’s tests changed (progress.md, Changed tests).

### D180. The simulation engine without flexsurv — Adopted **\[discuss\]**

- **What:** plan item 18’s first step (B2c). The Gompertz, log-logistic,
  Weibull (proportional hazards) and generalized gamma functions that
  the simulation engine and simulation formulas use, p, q and r of each
  (`pgompertz()` to `rgengamma()`), are PExEasy’s own in base R
  (`R/distributions_f.R`), with flexsurv 2.4.0’s names,
  parametrizations, formulas, parameter checks and random draws: a seed
  gives the same patients. They are not exported: the formulas,
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md),
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
  [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md)
  find them in PExEasy’s namespace, the translation no longer writes
  `flexsurv::` (R scripts run without flexsurv), and attaching flexsurv
  masks nothing. flexsurv moves from Imports to Suggests, still used to
  read its fits, in help examples (`@examplesIf`), tests and the
  cross-check. Two of flexsurv’s slips are corrected:
  `qllogis(log.p = TRUE)` took the logarithm twice (NaN), and
  `rgengamma()` with Q of 0 for some draws only gave those draws the
  first draws’ mu and sigma.
- **Why:** flexsurv brought 41 of the 63 packages an install pulled in;
  now 22. Item 18’s engine download in the browser shrinks with it.
- **\[discuss\]:** (1) flexsurv’s names, unexported, rather than `pex_`
  names, so formulas and R scripts read as before; (2) the corrections
  change results only where flexsurv gave NaN or the wrong mu.
- **Test:** test-distributions_f.R (not run); 11.47’s smoke run: values
  and draws identical to flexsurv’s on edge values, two simulations run.

### D181. Simulations run in the browser — Adopted **\[discuss\]**

- **What:** plan item 18’s second step (B1). The site’s workflows
  (`preview.yaml`, `pkgdown.yaml`) build PExEasy for the webR version of
  the app’s Shinylive files as r-wasm’s build action does, in webR’s
  container (`.github/actions/web-engine`, `tools/build_pexeasy_wasm.R`,
  which first gives pkgdepends 0.9.1 the record of R’s recommended
  packages that its download proposals lack, 11.52), and
  `tools/build_pexeasy_engine.R` puts it with the packages it imports,
  from repo.r-wasm.org, in `<app>/wasm` (a webR repository) with
  `engine.dcf` (version, download size: the packages the app has not
  already loaded). The browser tells R the folder’s address
  (`pex_engine_repo`); a simulation’s note, status and Run show the
  size; the first Run of a visit installs the engine (`webr::install()`,
  by name) from the site itself, sets option `pexeasy.web_engine`, and
  `.pex_warden()` then gives PExEasy’s namespace. A site without the
  engine (another version, none built), or a failed install, keeps
  D146’s dialog, which now says why. A failed engine build leaves the
  engine out with a warning in the run, so no site is held back by it.
- **Why:** simulations were the only model type the web version could
  not run. The same checkout builds app and engine, so they match; the
  install is explicit (the visitor sees the size first) and nothing
  loads from outside the site.
- **Builder (11.49):** on the website, step 8 runs the simulation with
  up to 1,000 people (10,000 on the desktop) once the engine is
  installed; until then its review has a button that installs it and
  runs. Its texts follow the engine: installed, offered (with its size)
  or none (as before, so the builder’s tests did not change).
- **\[discuss\]:** (1) 1,000 people in the builder’s review on the
  website, where the engine runs slower; (2) no cache yet, so each
  preview builds the engine (some minutes); (3) the full web check runs
  the simulation with the engine where the app has it (11.51), not yet
  tried; (4) the packages the app already loaded are copied too but not
  downloaded.
- **Test:** test-pex_app_engine_f.R (smoke run passed); the workflow’s
  first run builds the engine.

### D182. A timed short run on the website — Adopted **\[discuss\]**

- **What:** plan item 18’s third step. On the website, a base case of
  more than 500 patients first runs 100 of them, timed (counted with the
  checks and translation, so the estimate errs long); a run estimated
  over two minutes (`.pex_long_run_seconds`) asks: Cancel, *Run it on
  your computer* (D146’s dialog, with this reason) or *Run it here*. The
  analyses’ own dialog of a long run also offers the computer there.
- **Why:** webR runs the engine slower than R, so large simulations
  could hold the browser for long without warning; R on the computer is
  the better place for them.
- **\[discuss\]:** the sizes (500, 100) and a linear estimate.
- **Test:** test-pex_app_engine_f.R (smoke run passed).

### D183. Probabilities drawn together (Dirichlet) — Adopted **\[discuss\]**

- **What:** plan item 20 (postponed features). A parameter’s `dist` can
  be `"dirichlet"`; the new section `dirichlet` (`group`, `parameter`,
  `count`) puts such parameters in groups of probabilities that add up
  to 1, such as all the ways out of a state. The PSA draws a group from
  a Dirichlet distribution: alpha_i = value_i / sum(values) x
  sum(counts), a gamma quantile of each parameter’s own uniform, divided
  by the group’s sum, so every sample adds up to 1 and the other
  parameters keep their draws.
  [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  takes the beta marginal. Analyses that set some members (one-way,
  threshold, two-way, calibration: at the engine’s entry, by values that
  differ from the base case; scenarios and subgroups: when their values
  are applied) share what is left among the others in proportion to
  their base-case values, and stop with a message where it is less
  than 0. Checks: two or more members, values in (0, 1) adding up to 1
  within 0.001, counts above 0, each parameter in one group, no
  correlations (the group gives them); a warning where a value differs
  from its count’s share by more than 0.0005, and for rows of parameters
  of another distribution. The app’s Parameters page has the table, in
  both views.
- **Why:** transition probabilities out of one state drawn as separate
  betas do not add up to 1 in every sample; the Dirichlet distribution
  is the usual answer (Briggs et al.) and the last missing standard PSA
  distribution.
- **\[discuss\]:** (1) the values are the means and the counts’ total
  the weight (counts alone would ignore a changed value in a scenario);
  2.  proportional sharing of what an analysis leaves; (3) the
      tolerances 0.001, 0.0005 and 1e-9; (4) the table in both
      views; (5) no example uses it yet.
- **Test:** test-pex_model_f.R, test-pex_analysis_f.R, test-pex_io_f.R
  (one smoke run); the expected list of distributions in a model test
  now includes `dirichlet` (changed test 12).

### D184. A Kaplan-Meier curve with a parametric tail — Adopted **\[discuss\]**

- **What:** plan item 20 (D100’s first point).
  `pex_km_tail(x, at, distribution, data)` joins the Kaplan-Meier curve
  of a curve’s data with the fitted curve at `at` (in the curve’s unit):
  S(t) = KM(t) before `at`, KM(at) S_fit(t) / S_fit(at) after. The
  Kaplan-Meier curve of each group is a lookup table (keys in the data’s
  unit, from 0 to the last event time at or before `at`, named
  `<name>_km` or `<name>_km_<group>`); the formulas are plain
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html) and `lookup()` around
  the fit’s own formulas, so they read as written. A Markov transition
  is 1 - S(t + h) / S(t): the table while t + h \<= `at`, the fit’s own
  `tp_*()` formula once t \>= `at`, both in the cycle between.
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds the tables (replacing tables of the same name; a parameter or
  calculation of the name is refused). It takes curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  (their data) or one curve with `data` (columns `time`, `event`, and
  the group column of its formulas). Refused: `at` beyond a group’s
  follow-up (D100’s second point), a Kaplan-Meier curve at 0 by `at`,
  relative survival curves. Page 6a: a box *Follow the Kaplan-Meier
  curve up to* under *Add to the model*, for fitted curves.
- **Why:** the observed curve during follow-up and a fitted tail is a
  common NICE base case or scenario (TSD 14); it was writable by hand
  but long and easy to get wrong in a Markov model.
- **\[discuss\]:** (1) the tail is the curve fitted to all the data,
  scaled to meet the Kaplan-Meier curve; a tail fitted to the later data
  only is not offered; (2) the tables are fixed in the PSA (D100’s third
  point); (3) the joined curve drops a cure model’s cure fraction from
  its formulas and print.
- **Test:** test-pex_survival_fit_f.R (smoke run of the two new tests
  passed); the test helper `fit_curve()` gained the tables.

### D185. The PSA of every scenario at once — Adopted **\[discuss\]**

- **What:**
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  runs the PSA of the base case and of each scenario (all by default)
  with the same number of samples and seed: each is exactly
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)‘s,
  which now checks and runs the model of the analysis
  (`.pex_psa_model()`) apart from drawing the samples
  (`.pex_psa_samples()`), so that every scenario is checked, and the
  base case run once, before the first sample. The result keeps each
  `pex_psa`; [`summary()`](https://rdrr.io/r/base/summary.html) gives a
  table by scenario and strategy (means, the INMB against the
  comparator, the probability of being optimal) with the scenarios’
  warnings;
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) adds a
  column `scenario`;
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws one panel per scenario, on the same axes, each strategy in its
  own color in all of them (D92’s *\[discuss\]* point 2). The app’s PSA
  tab has a card *Every scenario*, shown for models with scenarios,
  which uses the PSA’s samples, seed, threshold and cores.
- **Why:** decision makers ask how uncertain the decision is under the
  main alternative assumptions; one PSA per scenario with the same draws
  answers it, and side-by-side panels keep the curves readable where one
  plot of every strategy in every scenario would not be.
- **\[discuss\]:** (1) the report, the methods and the session’s R
  script do not include it yet; (2) the EVPI and the other value of
  information by scenario are not offered; (3) subgroups: the PSA of a
  subgroup does not exist yet, so neither does that of every
  subgroup; (4) the result is not kept in saved files, like the other
  analyses’ results.
- **Test:** the PSA of every scenario equals each scenario’s PSA with
  the same seed, its curves and summary; refusals; one panel per
  scenario.

### D186. Markov transitions given as yearly rates — Adopted **\[discuss\]**

- **What:** `pex_settings(transitions = "rates")`: a Markov model’s
  transition formulas give yearly rates of moving to each other state;
  each cycle’s probabilities are exp(Q h), the matrix exponential of the
  rates (diagonal: minus the row’s sum) times the cycle length, by
  scaling and squaring with a Taylor polynomial of degree 14, vectorized
  over the PSA’s runs (`.pex_rates_expm()`). The move to itself is `C`
  (or absent), no other is; rates below 0 are refused as probabilities
  outside 0 to 1 are; formulas cannot use the time in a state (refused
  by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)).
  Rates that change with the cycle make the exponential again in each
  cycle. An expert-only select on the Settings page; files, R scripts,
  changes, report and methods include it (D141’s *\[discuss\]* point 1).
- **Why:** with probabilities per cycle a person makes at most one move
  a cycle, so successive moves (healthy, sick, dead) wait a cycle each,
  an error of first order in the cycle length; the exponential is exact
  for constant rates and second order otherwise, and is what multi-state
  analyses report (rates, hazards).
- **\[discuss\]:** (1) the cost: the exponential is S^3 work per run and
  cycle when rates change over time, fine for tens of states, slower for
  large models with big PSAs; (2) time in a state is refused rather than
  approximated (tunnels cannot follow a person who moves twice in a
  cycle); (3) the setting is not a scenario setting (a scenario changes
  formulas, which would mean other things); (4) the guided view hides
  the select and has no note on it.
- **Test:** closed forms of illness-death probabilities (two runs, short
  and long cycles), model traces with constant and changing rates, the
  refusal of a negative rate;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  checks.

### D187. The PSA of every subgroup and of their population — Adopted **\[discuss\]**

- **What:**
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  runs the PSA of the base case, of each subgroup (the model
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  runs for it) and of the population, with the same samples and seed. A
  changed parameter keeps its distribution, centered on the subgroup’s
  value (D92’s rule); a subgroup that changes nothing reuses the base
  case’s PSA. The population’s results in a sample are the subgroups’ in
  that sample, weighted by their shares; its parameter samples are the
  base case’s. [`summary()`](https://rdrr.io/r/base/summary.html),
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) and
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  share the code of the PSA of every scenario (a column `subgroup`); the
  app’s PSA tab has a card *Every subgroup*.
- **Why:** HTA bodies ask for the uncertainty of subgroup results and of
  the whole population’s; drawing each sample once for all subgroups
  makes the population’s PSA the uncertainty of one decision for the
  mixed population, which separate PSAs per subgroup would not give.
- **\[discuss\]:** (1) the population’s EVPPI regresses on the base
  case’s parameter samples, which for a parameter the subgroups change
  are a one-to-one transform of each subgroup’s draw, not the draws
  themselves;
  2.  report, methods and the session’s R script do not include it yet;
  3.  the result is not kept in saved files; (4) the subgroups’ weights
      are fixed, not uncertain.
- **Test:** each subgroup’s PSA equals the PSA of its model changed by
  hand, the population is the weighted mean per sample, summary, curves,
  plot, refusal without subgroups.

### D188. Scenarios of other discount rates added by one call or button — Adopted

- **What:** `pex_add_discount_scenarios(model, rates = c(0.015, 0))`
  adds a scenario per rate, costs and effects discounted alike, named
  “Discounting at 1.5%” or “No discounting”; a scenario of that name is
  replaced, and a rate the model already uses for both is left out. The
  app’s Scenarios tab has the button with a box of rates in percent
  (“1.5, 0”). Decision trees are refused (no time).
- **Why:** D47’s postponed button (D143). Costs and effects at one rate
  covers NICE’s 1.5% scenario and the undiscounted results; other mixes
  (such as the Dutch 4% and 1.5%) are rows of the scenarios table.
- **Test:** the rows, a second call changes nothing, the undiscounted
  scenario equals the model run at 0%, a base-case rate left out,
  refusals; the app’s button, a bad rate, undo.

### D189. The CHEERS 2022 checklist filled in from the model — Adopted **\[discuss\]**

- **What:** `pex_cheers(model)` gives the 28 items of CHEERS 2022
  (Husereau et al., 2022), each with a source (`model`, `partly`,
  `results`, `authors`) and a note of what the model gives and what to
  add; item 24 says which scenarios of the discount rates and time
  horizon are missing.
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  ends with it as a table; the app’s Save tab has a card with the table
  and a CSV.
- **Why:** plan 5.4’s “methods mapped to CHEERS 2022”: submissions and
  papers need the checklist, and half of it follows from the model.
- **\[discuss\]:** (1) the notes are PExEasy’s short wording, not the
  checklist’s text; (2) the report
  ([`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md))
  does not include it;
  3.  items 23 and 24 point to the report rather than to page numbers.
- **Test:** sources, notes of comparators, discounting and item 24 with
  and without scenarios, a tree and a simulation, print, the methods
  section; the app’s table and CSV.

### D190. Reference cases of HTA bodies — Adopted **\[discuss\]**

- **What:**
  [`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  lists seven bodies (NICE, CDA-AMC, ICER, PBAC, HAS, TLV, C2H) with
  their discount rates, currency, threshold where stated (the lower end
  of a range), scenario rates and source;
  [`pex_apply_preset()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  sets the rates, currency and threshold. The app’s discounting card has
  *Reference case of* and *Use*; the scenario rates go into the
  Scenarios tab’s box (D188).
- **Why:** plan 5.4’s country presets for beginners. Only values found
  in the bodies’ documents or recent reports in December 2026 are
  included: NICE 3.5% (manual reviewed March 2026; 1.5% only in
  exceptional cases) and 25,000 to 35,000 GBP from 2026; CDA-AMC 1.5%
  (2017, with 0% and 3%); ICER 3% and 100,000 to 150,000 USD; PBAC 5%
  (still in November 2026, with 3.5% and 0%); HAS 2.5% falling to 1.5%
  after 30 years (2020 guide, guideline 7, read in the PDF); TLV 3% (0%
  and 5%); C2H 2% (2019) and 5 million JPY.
- **\[discuss\]:** (1) the Netherlands (2024 guideline), Germany
  (IQWiG), Ireland (HIQA 2025) and Scotland (SMC) are left out until
  their documents are checked; (2) ICER’s 3% and C2H’s 2024 guideline
  were not seen in the documents themselves; (3) HAS’s falling rate is
  set as 2.5% throughout;
  4.  the lower end of a threshold range is set; (5) the values need a
      check before each release, as guidelines change.
- **Test:** the table’s columns and values, NICE and PBAC applied (the
  threshold kept where none is stated), refusal; the app’s button, undo.

### D191. Life tables of countries — Adopted **\[discuss\]**

- **What:**
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  and
  [`pex_life_table_countries()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  (R/pex_life_table_f.R) give the yearly probabilities of death by age
  in 2023 of 237 countries and areas, from the UN’s World Population
  Prospects 2024 (complete life tables, medium variant), for men, women,
  or both: the survivors’ mix of a group with a share of men at a start
  age. The app’s lookup tables’ panel has a form.
  `tools/build_life_tables.R` builds `inst/pexeasy/life_tables.rds` (131
  KB) from the UN’s files; the web build copies it to `data/` and names
  the folder in the option `pexeasy.data`.
- **Why:** plan 5.4’s built-in life tables for beginners. The UN’s
  tables cover every country in one source under CC BY 3.0 IGO, which
  allows copies with credit (inst/COPYRIGHTS); national tables (ONS,
  NCHS) differ by country in format and licence.
- **\[discuss\]:** (1) 2023 only, a period table: no projected
  improvements in mortality (the UN’s projections to 2100 could give
  cohort tables); (2) the UN’s 2023 figures are estimates, and national
  statistics offices’ tables may differ slightly; (3) ages 100 and over
  keep the rate of the open age group; (4) the builder (step 3) still
  uses its Gompertz death from other causes: a life table there is a
  next step; (5) deaths from the modelled disease are not taken out.
- **Test:** UN values reproduced (Burundi, men, ages 0 to 2), name and
  code, the survivors’ mix, refusals; the table added and replaced in a
  model; the app’s form, undo.

### D192. The builder’s death from other causes from a life table — Adopted **\[discuss\]**

- **What:** step 3 of *Build a model step by step* asks also for the
  years of age in which the yearly risk of death from other causes
  doubles (blank: 8, as before; parameter `other_death_doubling`), and
  *Fill in* fills in both numbers from a country’s life table (D191) for
  men, women or both, from the age at the start: a Gompertz curve whose
  shape is fitted to the log hazards -log(1 - q) by least squares
  weighted by the share alive at each age, and whose level keeps the
  table’s years lived from that age to 100. A note gives the fit’s share
  alive 20 years later by curve and table.
- **Why:** beginners rarely know the doubling time; the life table gives
  both numbers, and the builder’s Markov formula and simulation draw
  stay as they are. Weighting by the share alive fits the ages where
  people are; a fit to the log hazards alone gave 0.3 to 0.4 fewer years
  lived from 60 (UK, Japan, US), as death rates rise more slowly at the
  oldest ages, so the level is set to keep the years lived (the doubling
  years stay those of the fit). Japan, UK, Nigeria, India, US from 30,
  60, 80: shares alive within 3 points of the table’s 20 and 30 years
  on.
- **\[discuss\]:** (1) a Gompertz curve, not the table itself: the
  builder could use the table in its formulas (Markov `lookup()`,
  simulation draws by age) in a later step; (2) the risk and doubling
  years shown to 4 digits; (3) the table counts deaths from all causes,
  the modelled disease’s included; (4) a refit is needed if the age or
  country changes (the boxes are not linked).
- **Test:** the fit keeps the years lived, doubling years and refusal of
  a one-row table; the doubling years as a parameter and in the
  description, blank is 8, text and 0 refused; the app’s *Fill in*
  messages.

### D193. Simpson’s rule as a within-cycle correction — Adopted **\[discuss\]**

- **What:** `correction = "simpson"` (D08). The engine counts each cycle
  as a weighted sum of the cohort at its start and end; Simpson’s 1/3
  rule’s boundary weights (1, 4, 2, 4, …, 4, 1 times 1/3) are shared
  evenly by the two cycles a boundary separates, so odd cycles weight
  their start and end 1/3 and 2/3 and even cycles 2/3 and 1/3, each
  adding up to 1. An odd number of cycles ends with Simpson’s 3/8 rule
  over the last three cycles (3/8 and 5/8, 1/2 and 1/2, 5/8 and 3/8); a
  single cycle takes the trapezoid. One helper, `.pex_cycle_weights()`,
  serves the engine, the survival summary and the builder’s review.
- **Why:** plan 5.4’s smaller features; Elbasha and Chhatwal (2016) find
  Simpson’s rule more exact than the trapezoid for smooth curves. Values
  per cycle (costs, utilities, discounting) stay as for the other
  corrections, so with constant values the totals are Simpson’s rule
  exactly.
- **\[discuss\]:** (1) the even sharing of each boundary’s weight
  between its two cycles is one choice among several (a cycle’s own
  values then weight its counts); (2) the 3/8 rule for an odd number of
  cycles, where some tools refuse odd numbers or use DARTH’s alternating
  weights, which are not Simpson’s rule (the Sick-Sicker example keeps
  the trapezoid); (3) the horizon analysis takes the first cycles of the
  full run, whose sum is not Simpson’s rule over those cycles alone when
  their number is odd; (4) the trapezoid stays the default.
- **Test:** the weights for 4, 5 and 1 cycles; life years of 6 and 7
  cycles equal to the trace weighted by Simpson’s composite rules.

### D194. A beta-PERT distribution — Adopted **\[discuss\]**

- **What:** the distribution `"pert"` for parameters: `min` and `max`
  bound it and `value` is its mode; the quantile is min + (max - min)
  times a beta quantile of shapes 1 + 4 (mode - min) / (max - min) and
  1 + 4 (max - mode) / (max - min) (`.pex_qpert()`), mean (min + 4
  mode + max) / 6. Checked like the triangular (min below max, mode
  between them); in correlations and calibration it behaves as the
  triangular.
- **Why:** plan 5.4’s “more distributions”; expert estimates given as a
  lowest, most likely and highest value are often drawn from a PERT,
  which puts less weight on the ends than the triangular.
- **\[discuss\]:** (1) the usual weight 4 of the mode (the modified
  PERT’s other weights not offered); (2) the base case is the mode, as
  for the triangular, not the mean.
- **Test:** the mean and range of 40,000 draws, the quantiles against
  [`qbeta()`](https://rdrr.io/r/stats/Beta.html), the median of a
  symmetric PERT, both refusals.

### D195. A partitioned survival model built step by step — Adopted **\[discuss\]**

- **What:** step 3 of *Build a model step by step* offers a partitioned
  survival model (`type = "psm"`). Step 4 asks, for each living state’s
  curve (alive in it or a better state; the last is overall survival),
  how many of 100 people with the first strategy are still in it at one
  or two times (`wz_ct1`, `wz_ct2`; `wz_cs1`, `wz_cs2`). The answers are
  parameters (`years_1`, `years_2`, `s1_<curve>`, `s2_<curve>`, `os` for
  overall survival); calculations give a Weibull curve through two
  numbers (shape log(log s2 / log s1) / log(t2 / t1), scale t1 / (-log
  s1)^(1/shape)) or an exponential one through one. Step 5 asks a hazard
  ratio per strategy and curve (`wz_chr`), a power of the curve; with
  years of effect the curve is S(t) S(min(t, years))^(hr - 1). Costs,
  quality of life, one-off values and events are those of the Markov
  builder; step 8 prompts where a curve rises above the next one.
- **Why:** plan 5.4 “the builder for other model types”; most HTA models
  of cancer are partitioned survival models, and trials report survival
  at landmark times.
- **\[discuss\]:** (1) two numbers give an exact Weibull curve, not a
  fit to the whole Kaplan-Meier curve (page 6a fits curves for
  experts); (2) no death from other causes, and the extrapolated curves
  are not capped by a life table; (3) effects stop at once after their
  years, without fading;
  4.  everyone starts in the first state, and one-off costs on arriving
      are only those of death, as the engine allows; (5) hazard ratios
      of the curves are independent, so a strategy’s curves can cross,
      which the engine lowers and step 8 reports.
- **Test:** curves equal to the `cancer_psm` example’s give its life
  years in each state; an exponential curve; the refusals of crossing
  numbers and of another starting state.

### D196. Latin hypercube sampling for the PSA — Adopted **\[discuss\]**

- **What:**
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md),
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  and
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  take `sampling = "latin"` (default `"random"`);
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  keeps it as `psa_sampling`, and the app’s PSA page has a box
  *Sampling* in both views. Each uncertain parameter’s uniform numbers
  take one point in each of `n_sim` equal parts of (0, 1), the parts in
  a random order of its own: `(order(runif(n)) - 1 + runif(n)) / n`, the
  points drawn first. The PSA result keeps `sampling`; the EVPPI’s and
  EVSI’s standard errors start past twice as many random numbers after a
  Latin hypercube (`.pex_psa_draws()`).
- **Why:** D17 drew by inverse transform on seeded uniforms so that
  Latin hypercube or Sobol points could come later (plan 5.4); a Latin
  hypercube makes means and percentiles more precise for the same number
  of samples, at no cost.
- **\[discuss\]:** (1) the Gaussian copula and the Dirichlet division
  come after, so the first parameter of a correlated group keeps exact
  strata and the others only approximately (Iman and Conover’s method
  would keep them all, at more cost); (2) the default stays simple
  random sampling, which the methods’ formulas and HTA guidance
  assume; (3) the box is in both views; (4) Sobol points are still not
  offered (they need a table of direction numbers, or a package).
- **Test:** each column of a Latin hypercube has one point in each part;
  the PSA keeps `sampling` and draws the samples of
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md);
  a refused `psa_sampling`.

### D197. Each state’s share of the absolute increments — Adopted **\[discuss\]**

- **What:** `pex_by_state(shares = TRUE)` adds after each increment
  column `"<s> vs <c>, % of absolute increment"`: 100 \|d_s\| / sum
  \|d_k\| over the states, 100 in the Total row, `NA` when nothing
  differs. The report’s three tables by health state always include it;
  the app shows it with a box (off by default), kept in saved files.
- **Why:** D59’s \[discuss\] (postponed by D143): NICE’s tables of
  results by health state (“Summary of QALY gain by health state”, and
  of costs) have the columns “Absolute increment” and “% absolute
  increment”.
- **\[discuss\]:** (1) the absolute increment itself is not a column of
  its own (it is the increment without its sign); (2) the report always
  shows the shares, the app only on request; (3) one decimal.
- **Test:** the shares of the sick_sicker example and their Total; no
  column with one strategy; a refused `shares`.

### D198. The optimal strategy over each parameter’s range — Adopted **\[discuss\]**

- **What:** `pex_oneway(model, parameters, wtp, ranges, n = 50)` runs
  every strategy at `n` values of each parameter’s range (by default
  those with DSA low and high values), one parameter at a time, and
  finds the optimal strategy at each value; where it changes between
  neighboring values,
  [`uniroot()`](https://rdrr.io/r/stats/uniroot.html) finds where the
  two strategies’ net benefits are equal.
  [`pex_plot_oneway()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws a bar per parameter colored by the optimal strategy, or, for one
  parameter, every strategy’s net benefit over its range. The app has a
  card under One-way (DSA);
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take `oneway`; the R script has a commented line.
- **Why:** D104’s \[discuss\] (2), postponed by D143: dampack’s
  `owsa_opt_strat()` and every strategy’s net benefit over one range,
  where
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  follows one strategy against the comparator.
- **\[discuss\]:** (1) a strategy optimal only between two neighboring
  values is missed (as two thresholds between two values in
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md));
  2.  the bars put the parameters whose range changes the optimal
      strategy first, and the report draws every strategy’s net benefit
      only for those;
  3.  `oneway` is the last argument of
      [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
      and
      [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
      so that calls by position keep working; (4) a simulation runs 50
      times per parameter in the app (it asks first, as for the other
      analyses); (5) the results are not kept in saved files.
- **Test:** the change point of the HIV example equals
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)’s;
  the app runs it and shows one parameter’s sentence.

### D199. Undiscounted life years by health state in the report — Adopted **\[discuss\]**

- **What:** the report’s results by health state end with a fourth
  table, the life years without discounting (the mean time spent in each
  state) with the increments against the comparator, captioned as
  clinical outcomes; the discounted tables keep each state’s share of
  the increments (D197), this one has none.
- **Why:** D59’s second \[discuss\] question (postponed by D143):
  clinical outcomes to compare with trials, as NICE’s appendix “Clinical
  outcomes and disaggregated results from the model” asks.
- **\[discuss\]:** (1) only life years, not QALYs or costs,
  undiscounted;
  2.  the app shows them with its own box (Discounted off), as before.
- **Test:** the caption is in the report of the three-state model.

### D200. Ranges for the builder’s numbers — Adopted **\[discuss\]**

- **What:** step 7 of *Build a model step by step* asks how much higher
  or lower each number could be (10%, 20%, the default, 30% or 50%
  either way, or no ranges); every parameter then gets that range,
  within its limits, as a beta-PERT distribution with its mode at the
  value (D194) and as its DSA low and high values, and the description
  says so.
- **Why:** D124’s open point (4): the models opened without uncertainty,
  so the DSA and PSA needed every range typed in first.
- **How:** bounded draws keep every run a valid model: numbers of 100
  and qualities of life stay at most 1, a curve’s two readings keep
  their order (split at their midpoint) and stay at most halfway to 1,
  and where the tops of the ranges would let the moves out of a state
  add up past what steps 4 and 5 allow (with hazard ratios, in the
  cycles in which effects end or fade) or an event happen more often
  than a simulation takes or its drops fit in a year, the tops of those
  numbers are pulled toward their values by one share, found by
  bisection.
- **\[discuss\]:** (1) a 20% default, an assumption labelled as such,
  rather than no ranges; (2) beta-PERT for every kind of number rather
  than beta, gamma and lognormal by kind (their tails would break the
  limits); (3) durations (years of effects and costs, weeks of drops),
  ages, death from other causes, the horizon and the times curves are
  read stay fixed; (4) pulled tops make some ranges lopsided; (5) the
  choice applies to every number at once, not one by one.
- **Test:** a model with two competing moves and a hazard ratio keeps
  their sums within 1 at the tops, and its PSA runs.

### D201. Shares of the PSA samples in each quadrant — Adopted **\[discuss\]**

- **What:** the cost-effectiveness plane gives the share of the samples
  in each quadrant it shows, in that quadrant’s outer corner, and the
  share below the threshold line in the legend;
  [`summary()`](https://rdrr.io/r/base/summary.html) of a PSA adds the
  shares to each comparison (`share_ne`, `share_se`, `share_sw`,
  `share_nw`, `share_same_effect`), printed in words, and the report
  gives them under each plane.
- **Why:** D123’s open point (4): the plane read only single samples.
- **How:**
  [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)’s
  rule: a sample of the same costs is dominant or dominated, one of the
  same effect counts apart; whole percents by `.pex_pct()`, exact only
  at 0 and 100%. The line under the plot still reads single samples and
  the mean.
- **\[discuss\]:** (1) the shares are in the plot itself rather than in
  the line under it; (2) whole percents, “\<1%” and “\>99%” near the
  ends;
  3.  the app’s table of PSA results does not repeat them (the plane
      shows them).
- **Test:** the summary’s shares match a direct count of the samples.

### D202. A decision tree built step by step — Adopted **\[discuss\]**

- **What:** *Build a model step by step* builds a decision tree (B4, the
  builder for other model types): step 2 chooses between what happens
  over time (states) and what happens once (a tree) and takes the
  branches as lines, indentation giving the branches that follow a
  branch; step 4 asks each strategy’s chances at each point (of 100 who
  reach it), step 6 each strategy’s cost and each branch’s cost of
  reaching it, step 7 the QALYs of the ends, the threshold and the
  ranges; steps 3 and 5 ask nothing.
- **Why:** the builder made every type but trees, the simplest one.
- **How:** `R/pex_app_wizard_tree_f.R`: one root, *Start*, shared by the
  strategies, with each strategy’s cost; each chance a parameter
  `p_<strategy>_<branch>`, the last branch of each point `C`; branch
  costs `c_<branch>` and QALYs `qaly_<branch>` for every strategy;
  ranges as D200, the siblings’ tops pulled linearly so that they add up
  to 1 at most. The dialog’s other panels hide for a tree
  (`wz_structure`).
- **\[discuss\]:** (1) one tree for every strategy, with each strategy’s
  own chances, rather than a tree per strategy; (2) the last branch of
  each point takes the rest, so it has no box; (3) QALYs only at the
  ends and costs at any branch, the same with every strategy; (4) no
  life years;
  5.  a branch’s place given by its indentation, so names are unique.
- **Test:** a two-level tree’s costs and QALYs match the hand
  calculation, its siblings’ tops add up to 1, its PSA runs, and step 2
  refuses a point with one branch.

### D203. Maps of the INMB and a two-way PSA — Adopted **\[discuss\]**

- **What:** the two-way analysis (D52) gains what D52 left out: a map of
  the incremental net benefit of a strategy versus the comparator, and a
  two-way PSA, `pex_twoway(n_sim = )`, whose maps show the strategy with
  the highest expected net benefit and the probability that a strategy
  is cost-effective at each point. App: samples at each point (none,
  100, 500, 1,000), a map and a strategy box; report: the probability
  map of the base case’s optimal strategy; methods: the samples.
- **Why:** PLAN 5.4 (“a two-way PSA”) and D52’s \[discuss\]: the optimal
  strategy alone hides by how much and how surely it is optimal.
- **How:** the samples are drawn once
  ([`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md))
  and run at every point with x and y set, 5,000 runs at a time, sums
  kept per point by [`rowsum()`](https://rdrr.io/r/base/rowsum.html); a
  Dirichlet group holding x or y gives what they leave to its others in
  proportion to their draws. The INMB map uses tints of the comparator’s
  color below 0 and of the strategy’s above, deeper further from 0,
  bands from [`pretty()`](https://rdrr.io/r/base/pretty.html); the
  probability map five bands of 20% in the strategy’s color, a line at
  50%.
- **\[discuss\]:** (1) parameters correlated with x or y keep their
  draws rather than being drawn given x and y; (2) the app refuses more
  than 300,000 runs (about 45 seconds for the HIV example) rather than
  asking;
  3.  the app takes the PSA page’s seed and sampling; (4) not for
      simulations; (5) the samples are not kept in saved files or the
      session script, and the report draws only the probability map; (6)
      the INMB map is of one strategy versus the comparator, not of
      every pair.
- **Test:** at one point the means and probabilities equal a PSA’s
  samples run with x and y set by hand; each map draws; the probability
  map needs samples.

### D204. Survival curves from other software’s estimates — Adopted **\[discuss\]**

- **What:** `pex_survival_curve(software = )` takes the estimates of
  survival’s `survreg()` (whose intercept and scale SAS’s PROC LIFEREG
  also reports) and of Stata’s `streg` in its proportional hazards and
  accelerated failure time metrics, with their covariance matrix or
  standard errors, and converts them to flexsurv’s parameters. The app’s
  curve card has a *Parametrization* box.
- **Why:** D74’s and D121’s \[discuss\] (3): publications and
  submissions give survreg’s or Stata’s estimates and covariance
  matrices, which users converted by hand (the guide did so for
  survreg).
- **How:** each conversion is a signed permutation of the estimates on
  flexsurv’s scale (survreg’s Weibull: log shape = -log_scale, log scale
  = intercept; Stata’s PH Weibull is flexsurv’s `weibull_ph` with log
  shape = ln_p and log scale = cons; and so on), so values, variances
  and covariances convert exactly. The checks run in the software’s
  names, and `cov` and `se` may use its own, such as `(Intercept)`,
  `Log(scale)`, `_cons` and `/ln_p`.
- **\[discuss\]:** (1) the estimates are given as the software estimates
  them (the log of survreg’s scale, Stata’s ln_p, ln_sig and ln_gam),
  not the derived values its tables also show (the scale, p, sigma,
  gamma), so that one set of names serves the values and the covariance
  matrix; (2) SAS is not a choice of its own: its covariance matrix may
  hold the scale itself rather than its log, which the documentation
  asks users to check; (3) Stata’s PH Weibull becomes `weibull_ph`, an
  exact conversion, rather than the AFT Weibull; (4) no cure models or
  splines from other software (Stata’s stpm2 orthogonalizes its splines
  by default, and its cure models come from user-written commands); (5)
  a constant shown as a hazard or time ratio must be logged by the user,
  as the documentation says.
- **Test:** survreg’s Weibull fit to the lung data gives its curve and
  the covariance it implies; Stata’s PH Weibull, AFT log-logistic and
  AFT exponential convert as written; refusals; the card makes a curve
  from Stata’s estimates.

### D205. A Bayesian calibration whose posterior feeds the PSA — Adopted **\[discuss\]**

- **What:** `pex_calibrate(method = "SIR")` calibrates by
  sampling-importance-resampling (Menzies et al. 2017): `control$n_sim`
  prior samples (10,000) from the parameters’ distributions, weighed by
  the likelihood of the targets, and `control$n_post` posterior samples
  (1,000) drawn with replacement in proportion to the weights. The
  calibrated values are the posterior means. The posterior goes into the
  model as a set of samples (D127), from which the PSA draws the
  calibrated parameters together; the app’s *Use the calibrated values*
  button does so.
- **Why:** D101’s \[discuss\] (1): after a search, the PSA leaves out
  the uncertainty of the calibration; HTA guidance asks for it to be
  carried into the probabilistic analysis.
- **How:** each target’s share is normal around the model’s with a
  variance of 1 / weight, so the log-likelihood is minus half D101’s
  weighted sum of squares and the weights are precisions, 1 / SE^2. The
  prior samples run in chunks, vectorized over runs; a chunk that stops
  is run again a sample at a time, and samples outside the bounds or at
  which the model cannot run weigh 0. Warnings when every weight is 1
  and when the effective sample size is below 100.
- **\[discuss\]:** (1) SIR rather than IMIS or MCMC: simple and without
  tuning, but it needs many prior samples when the targets are much more
  precise than the priors; (2) a normal likelihood with the weight as
  its precision, not a binomial one from counts; (3) the other
  parameters stay at their base-case values during the calibration, so
  their uncertainty does not widen the posterior; (4) the calibrated
  values are the posterior means, not the best-fitting sample or the
  medians; (5) the calibrated parameters need distributions of their own
  (not fixed, nor from a set of samples or a Dirichlet group), so once
  the posterior is used a second Bayesian calibration is refused until
  the set is removed and the priors given again (the app’s undo brings
  them back); (6) the posterior set removes the calibrated parameters’
  correlations with others, as any set does; (7) the result is not kept
  in saved files, as with D101.
- **Test:** the hip example’s two parameters with standard errors of
  0.0005: the posterior’s size, means and percentiles, the same
  posterior with the same seed, the model with the posterior as a set
  and its PSA’s means, refusals of a start and of parameters drawn from
  a set, the warning when every weight is 1.

### D206. The budget impact’s people, health outcomes and market shares — Adopted **\[discuss\]**

- **What:**
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  gives the life years and QALYs of each year with both mixes
  (`outcomes`) and, for Markov and partitioned survival models, the
  people in each state at the end of each year (`states`);
  [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
  and the app’s *Fill from market shares* fill the budget table from the
  people eligible each year and each strategy’s market share in both
  mixes.
- **Why:** D72’s postponed extras: the table held numbers of people that
  users multiplied themselves, and only costs were reported.
- **How:** the life years and QALYs per person in each year after
  starting are shared between the years as the costs are (D72), and the
  cohorts are added up as the costs are; the people in each state come
  from each strategy’s trace at the end of each year after starting,
  linear between cycles. The app’s boxes take a percentage for every
  year or one for each year, separated by spaces (a comma is never a
  separator, so “1,000” is refused rather than read as two numbers).
- **\[discuss\]:** (1) life years and QALYs are undiscounted, as the
  costs;
  2.  people in each state are counted at the end of each year, not as
      the year’s mean; (3) simulations and trees give no people by state
      (a simulation’s `state_trace` could later); (4) a PSA’s budget
      impact gives no outcomes (it keeps only yearly costs); (5) shares
      must add up to 1 within 0.001 and are used as given, not
      rescaled; (6) the eligible people are starters, with people
      already treated counted in year 1, as D72’s table.
- **Test:** the HIV example’s life years, QALYs and people in each state
  by hand from its cycles and trace; each year’s people in the states
  add up to the starters so far; no outcomes for a PSA;
  [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
  gives the rows and refuses percentages, shares that do not add up,
  unknown strategies and lists of other lengths.

### D207. A Bayesian calibration’s predictive intervals and posteriors drawn — Adopted **\[discuss\]**

- **What:** after `method = "SIR"`, each target gets the 2.5% and 97.5%
  percentiles of the model’s share over the posterior samples (its 95%
  posterior predictive interval), drawn as a bar through the target, and
  `pex_plot_calibration(cal, show = "parameters")` draws each
  parameter’s prior and posterior samples as densities on the same bins,
  with the posterior mean; the app’s Calibration card and the report
  show it.
- **Why:** D205’s postponed extras: a target outside its interval shows
  a fit the model cannot give, and the plot shows how much the targets
  taught about each parameter (Menzies et al. 2017 recommend both).
- **How:** the shares of the resampled prior samples, already computed
  for the likelihood, so no extra runs; the prior samples kept in the
  result.
- **\[discuss\]:** (1) the interval holds the parameters’ uncertainty
  only, not the targets’ own sampling error; (2) histograms, not
  smoothed densities; (3) a prior sample the model could not run is left
  out of the prior’s percentiles.
- **Test:** each target’s interval and the tables’ columns; the plot’s
  numbers; a model’s run refused with `show = "parameters"`.

### D208. Rank correlations and pasted triangles — Adopted **\[discuss\]**

- **What:** each correlation has a `kind`, `"normal"` (the default:
  between normal scores, as D53) or `"rank"` (Spearman); the PSA turns a
  rank correlation into the copula’s correlation 2 sin(pi rho / 6),
  which gives exactly that rank correlation for any continuous
  distributions. The matrix paste dialog (D65) takes one triangle and
  completes it by symmetry.
- **Why:** D53’s and D65’s open points: models built in spreadsheet
  tools for simulation give rank correlations, and papers print
  triangles.
- **How:** a column with a default, so old files and scripts read as
  before; per pair, since one model can mix a regression’s correlations
  with rank ones; the positive-definiteness check is of the converted
  matrix; with spaces between cells, a short row is the lower triangle.
- **\[discuss\]:** (1) per pair rather than one setting for the
  model; (2) the check is of the converted matrix, so a set of rank
  correlations can pass or fail where the given numbers would not; (3)
  no other kinds (Kendall’s tau); (4) the name mapping of pasted
  matrices (D65’s second point) still waits.
- **Test:** the rank correlation of 20,000 samples within 2% of the
  given one; a wrong kind refused; triangles read from tabs and spaces;
  a cell empty on both sides refused.

### D209. A truncated normal distribution — Adopted **\[discuss\]**

- **What:** the distribution `"truncnormal"`: a normal with mean `value`
  and standard deviation `se`, cut at `min` and `max`, either blank for
  none.
- **Why:** D138 (1), postponed by D143: models built with dampack or in
  spreadsheets give utilities truncated normal distributions, and
  porting them needs it; the beta stays the usual choice for a utility.
- **How:** drawn through its quantile function from the PSA’s uniforms
  (the upper tail’s probabilities when both bounds are above the mean),
  so correlations, Latin hypercube sampling and the DSA’s ranges work as
  for the others. The value must lie between the bounds; no bound is a
  warning. The SE card treats its SE as the normal’s before it is cut.
- **\[discuss\]:** (1) `value` is the mean before the cut, so the PSA’s
  mean differs from the base case (dampack’s convention); (2) the value
  must be inside the bounds; (3) no bound at all is a warning, not an
  error.
- **Test:** samples within the bound with the truncated mean; the
  quantile function against its formula and far in the upper tail; the
  checks.

### D210. Templates by decision problem — Adopted **\[discuss\]**

- **What:** *Start a new model* offers four templates, with illustrative
  values: a chronic disease with a treatment that prevents it (the
  starter model of D34), screening (a decision tree of a one-off test:
  prevalence, sensitivity, specificity, early or late treatment, false
  positives), vaccination (a Markov model whose protection halves every
  few years, with illness, deaths and long-term effects) and a cancer
  drug (the partitioned survival example). The new two are also
  examples, `"screening_tree"` and `"vaccination"`, so R gives the same
  models.
- **Why:** D34’s alternative, postponed by D143; a beginner starts from
  the structure of the question rather than a blank model or a published
  one.
- **\[discuss\]:** (1) the values are made up and say so; (2) screening
  is a tree, without a Markov model after the test, so its QALYs over
  the rest of life are inputs; (3) the vaccine protects only those
  vaccinated (no herd effect); (4) no simulation template.

### D211. Numbers at risk under the Kaplan-Meier curves — Adopted **\[discuss\]**

- **What:** the survival plot of fitted curves writes, under each
  group’s panel, the number of people whose time is at least each time
  on the axis (`at_risk = TRUE`, the default), with “At risk” before the
  first number.
- **Why:** a survival figure in a submission shows them (D78’s survival
  extras, postponed by D143); they show how far the data reach.
- **\[discuss\]:** (1) on by default, also in the app; (2) at the axis’s
  times only; (3) not under the hazard or log cumulative hazard plots,
  nor under the observed survival of
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  which holds no patient data.

### D212. Word documents of the report and the methods — Adopted **\[discuss\]**

- **What:**
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  write a Word document (`format = "docx"`, or a file ending in
  `.docx`), and the app’s Report and Methods cards download it. The HTML
  of the report or methods file becomes WordprocessingML (headings,
  paragraphs, lists, tables with header rows repeated, links, images);
  the diagrams’ SVG is drawn again with base graphics as PNG images; the
  parts are zipped with the deflate data and CRC-32 of R’s gzip
  connection. No new dependency, so also on the website.
- **Why:** submissions and papers are edited in Word (PLAN 5.4, “a Word
  report”); a web page pasted into a word processor loses the diagrams
  and the tables’ layout.
- **\[discuss\]:** (1) equations are formatted text (italics, sub- and
  superscripts, Cambria Math), not Word equation objects; the Markdown
  file through pandoc still gives editable ones; (2) A4 pages with
  margins of one inch, Calibri 11 points, tables in 9 points across the
  page; (3) a column is at least as wide as its longest word, and the
  rest of the width goes by its text’s length; (4) diagrams and plots
  are images, not shapes.

### D213. Value of information extras: continuous discounting and a smoothed ENBS — Adopted **\[discuss\]**

- **What:** D140’s first and third points.
  `pex_population(continuous = TRUE)` spreads each year’s people over
  the year and discounts them continuously, as voi’s `pop_voi()` (which
  gives one year’s people at a rate of 0, where PExEasy gives all
  years’). `pex_enbs(smooth = TRUE)` fits a penalized cubic regression
  spline (the EVPPI’s “cr” basis, GCV without the EVPPI’s factor of 1.4)
  of the ENBS on the log of the size, with min(6, sizes - 1) knots, and
  reads the best whole number of people off it; the curve is kept as its
  knots and values, which `splinefun(..., method = "natural")` redraws.
  Print, plot, report, methods and the app’s ENBS card (a box) show it.
- **Why:** voi’s results needed the population worked out by hand, and
  the best size was only ever one of the sizes estimated.
- **\[discuss\]:** (1) the log of the size and a cubic regression
  spline, where voi uses the size and a thin plate spline, so the
  smoothed best size differs a little from voi’s; (2) the probability
  that the best size is worth its cost is given only when it is a size
  estimated; (3) the app keeps yearly discounting of the population (no
  box for continuous);
  4.  D140’s second point, an EVSI made elsewhere, still waits.

### D214. Price changes by year and scenarios of the budget table — Adopted **\[discuss\]**

- **What:** two new model sections that only the budget impact reads
  (D72’s and D95’s postponed points). `price_changes` (strategy,
  category, year, multiplier): from budget year `year` on, the costs of
  the category in the strategy are multiplied, until a later row of the
  same pair, whichever year people started in; for the base case, a
  PSA’s samples and each scenario of a scenario analysis.
  `budget_scenarios` (scenario, year, strategy, people current and new):
  each scenario’s rows replace the budget table’s rows of the same year
  and strategy, and
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  of a base-case run gives each scenario’s yearly impact, total and
  change from the base case (`scenarios`). `pex_set_budget(scenario =)`
  fills a scenario’s rows from eligible people and market shares.
  Checks, files, links, R script, changes, report, methods and the app’s
  budget card (two grids, a table and a plot) take them; both change no
  other result.
- **Why:** a patent that ends, or a price agreed for some years, and
  uptake or eligibility as uncertain as the costs, are what budget
  impact submissions ask about (Sullivan et al. 2014).
- **\[discuss\]:** (1) a multiplier per strategy and category from a
  year on, not prices of single resources, and one row per strategy and
  category (no blank for all); (2) only the budget impact uses them, the
  cost-effectiveness results keep the model’s prices; (3) a scenario
  only replaces rows of the table’s years, so it cannot add years; (4)
  no scenarios of price changes, and scenarios of the table only for a
  base-case run, not a PSA nor a scenario analysis; (5) a scenario with
  rows that cannot be used is not computed (with a note) rather than
  stopping the budget impact; (6) the costs per person stay before price
  changes;
  7.  copying a strategy copies no price rows or scenario rows.

### D215. A hazard ratio that gives another strategy the curve — Adopted **\[discuss\]**

- **What:** D121’s second point. Page 6a’s *Add to the model* takes an
  optional other strategy, a hazard ratio and its 95% interval: with
  *Add the parameters and use the formula*, that strategy’s curve of the
  same state (or transition) becomes the curve with proportional
  hazards, `S(t)^hr` in a partitioned survival model and
  `apply_hr(p, hr)`, exact for each cycle, in a Markov model. The hazard
  ratio is a parameter `hr_<strategy>_<states>`: lognormal with the
  standard error of
  [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
  and the interval as its DSA range, or fixed without an interval. One
  undo takes back both formulas and the parameters.
- **Why:** an intervention’s curve as a hazard ratio on the comparator’s
  fitted or published curve is the commonest way survival enters HTA
  models; typing the formula and the parameter by hand is where mistakes
  happen (the HR applied to a probability as if it were a rate, its
  interval taken for a normal one).
- **\[discuss\]:** (1) the hazard ratio applies to the whole curve, so a
  cure model’s cured share changes too (π^hr), rather than only the
  uncured;
  2.  a parameter of the same name is replaced, so placing again
      corrects it, and the note says what it became; (3) no waning of
      the hazard ratio here
      ([`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)
      in the formula by hand); (4) the interval is taken as a 95%
      one; (5) only from the card, no R function, where the formulas are
      one line.

### D216. The data’s hazard smoothed with a kernel — Adopted **\[discuss\]**

- **What:** D78’s first postponed point.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  results takes `smooth` and `bandwidth`: with `type = "hazard"` and
  `smooth = TRUE`, the data’s hazard is the Nelson-Aalen increments
  smoothed with the Epanechnikov kernel (Ramlau-Hansen), with Mueller
  and Wang’s boundary kernels within a bandwidth of time 0 and of the
  group’s last time, drawn to the last time at which 10 people are at
  risk. Page 6a’s plot select adds *Hazard, data smoothed*.
- **Why:** the steps of D78 are coarse with few events and hide the
  shape that decides the extrapolation (a rise and fall, which only some
  curves follow); a smooth line shows it, as muhaz does, without a
  dependency.
- **\[discuss\]:** (1) a global bandwidth of a quarter of the last time
  times (8 / E)^(1/5), not chosen by cross-validation (muhaz’s local
  bandwidths); (2) negative values of the boundary kernels’ estimate are
  set to 0; (3) the line stops where fewer than 10 people are at risk
  (the group’s last time with fewer than 20 people); (4) fitted curves
  on the log cumulative hazard plot (D78’s second point) still wait; (5)
  the steps stay the default.

### D217. Edits made in every strategy at once — Adopted **\[discuss\]**

- **What:** D12’s postponed point, met without a shared table. A box
  *Make my edits in every strategy* under each strategy’s select
  (transitions and starting shares, curves, state values, entry values,
  start values, a tree’s probabilities and values): the cells that an
  edit changed in the strategy shown, found by comparing its rows before
  and after, are set to the same formula in every other strategy, and a
  cell cleared is cleared in all (`.pex_grid_spread()`). One undo step.
- **Why:** the commonest edit in a model with several strategies is a
  number they share (a probability of death, a state’s cost), which had
  to be typed in each strategy; a shared table with changes per strategy
  would hide which formula a strategy uses, which D12 refused.
- **\[discuss\]:** (1) only the cells changed are copied, so cells
  already different in other strategies stay so; (2) the box is off by
  default and not saved in files, and it applies to every edit while
  ticked, pastes included; (3) a curve set for a dead state is copied to
  every strategy like any other cell; (4) no R function: in R a row with
  `strategy = NA` already sets every strategy.

### D218. Fitted curves on the log cumulative hazard plot — Adopted **\[discuss\]**

- **What:** D78’s second postponed point.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  results takes `fitted`: with `type = "cloglog"`, `TRUE` draws a panel
  per group, as the survival and hazard plots do, with each chosen
  curve’s -log S(t) over the Kaplan-Meier curve’s, from the first event
  to `max_time`, both axes on log scales. Page 6a’s plot select adds
  *Log cumulative hazard, with the curves*.
- **Why:** a panel per group keeps each curve’s color, as on the other
  plots, where one panel of every group and curve would need a color per
  group and a line type per curve; the single panel of the data alone
  stays for comparing the groups.
- **\[discuss\]:** (1) the vertical axis runs to 4 times the data’s
  largest cumulative hazard, so extrapolations leave the top of the
  plot; (2) the curves start at the first event, below which the log
  scale has no data.

### D219. Standardized survival curves — Adopted **\[discuss\]**

- **What:** D141’s second point.
  `pex_survival_fit(standardize = people)` makes each curve the mean of
  the people’s curves, a standardized (marginal) curve: each row of
  `newdata` sets the covariates it names, such as the arm, for everyone,
  who keep their other covariates. The survival formula adds up one
  ordinary curve per different combination of covariates, weighted by
  its number of people, over their total; the probability is 1 -
  S(t + h) / S(t) of that mean, its denominator kept above 1e-300; a
  cure model’s cure fraction is the weighted mean, its estimate without
  an interval. A curve whose people share one combination keeps that
  combination’s formulas. `curve$standardized` holds the number of
  people, and [`print()`](https://rdrr.io/r/base/print.html) says so.
  The curves agree with flexsurv’s `standsurv()`.
- **Why:** survival is not linear in the covariates, so the curve at
  mean covariate values is not the mean curve of a varied population; a
  sum of ordinary curves is a formula the engine already runs, and the
  PSA draws the fit’s parameters as before.
- **\[discuss\]:** (1) formulas keep their limit of 5000 characters,
  room for some 25 combinations in a cycle’s probability (more in
  survival alone), so continuous covariates must be rounded or grouped
  first; a higher limit, or a formula function that gives a cycle’s
  probability from a survival formula, would allow more (the formula
  check walks each `+` of a long sum one level deeper, so a much higher
  limit needs a flatter sum); (2) each person counts once, without
  weights; (3) no interval for a standardized cure fraction; (4) R only:
  page 6a fits a group column, without covariates to standardize
  over; (5)
  [`pex_km_tail()`](https://pexeasy.ipen.page/reference/pex_km_tail.md)
  joins a group’s Kaplan-Meier curve to the curve with that group set
  for everyone, and its formulas repeat the curve, so they reach the
  limit sooner.

### D220. A time horizon per subgroup — Adopted **\[discuss\]**

- **What:** D87’s second point (postponed in D143). In a Markov or
  partitioned survival model, a subgroup can change `time_horizon`, in
  years, as a scenario does: rounded to whole cycles with a note in the
  subgroup’s warnings, refused outside one cycle to the most cycles, and
  applied through the number of cycles. The population pools each
  subgroup’s totals over its own horizon. The PSA of every subgroup
  pools the yearly costs of the budget impact only when every subgroup
  kept them (a subgroup whose horizon ends before the budget’s last year
  keeps none). Scenarios and subgroups share the checks and the note.
  The app’s subgroup grid offers `time_horizon`; the methods say that
  such a subgroup was run over its own horizon.
- **Why:** a lifetime horizon follows age, so subgroups of different
  ages need different horizons; the other settings (discounting,
  corrections) stay shared, as D87 chose.
- **\[discuss\]:** (1) only the time horizon among the settings; (2) a
  number of years, not a formula such as `100 - age_init`; (3) a
  population over horizons of different lengths has no results by cycle
  (none are given now either); (4) simulations and trees refuse it, as
  their horizon is not a number of cycles.

### D221. An EVSI estimated elsewhere in the ENBS — Adopted **\[discuss\]**

- **What:** D140’s second point.
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) also
  takes a data frame of the sizes `n` and the EVSI per person `evsi`
  (with `se` if known), as voi’s `evsi()` returns it, with `wtp`, the
  threshold it was estimated at, and `groups`, the number of groups of
  `n` people in the study (1 by default; voi’s `n` is the size of each
  group). voi’s column `k` of thresholds is filtered at `wtp`, or gives
  `wtp` when it holds one. The result has the design `"given"`, its
  `groups`, and no EVPI or EVPPI; print and
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  take it,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  refuse it with a reason. A data frame with a pex_evsi design attribute
  is still checked as a result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md).
- **Why:** voi’s moment matching and importance sampling estimate EVSIs
  of designs PExEasy does not offer; weighing them against a study’s
  costs needs only the sizes and values, as
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) takes a
  PSA made elsewhere.
- **\[discuss\]:** (1) `wtp` is required, for the labels, even when the
  net benefits were made at a known threshold; (2) the report and the
  methods do not take it (they check an ENBS’s EVSI against their PSA);
  3.  the cross-check’s hand-built EVSI (D140) still uses
      [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)’s
      form and could now pass voi’s result directly; (4) not in the app.

### D222. People already in a state at the start of the budget — Adopted **\[discuss\]**

- **What:** D72’s last open point. A new section `budget_prevalent`
  (`strategy`, `state`, `current`, `new`) gives, in a Markov model, the
  people already in each state at the start of year 1 with each mix
  (people who move to the new technology at the start are in its rows of
  the new mix).
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  (new argument `prevalent`) runs the model once for each state with
  someone in it, every strategy’s cohort starting there and no values
  counted at the start, and adds each strategy’s people times its
  results per person in each year after the start to that year: costs
  (with price changes), life years, QALYs and people in each state;
  `prevalent` gives their part of the costs. The scenarios of the budget
  table keep them. Rows of other model types, unknown names, states of
  death, missing or negative numbers and repeated pairs cannot be used.
  App: a grid on the *Budget impact* card (Markov models only) with
  their costs; files, links, the R script,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  report and methods take them.
- **Why:** budget impact submissions count the people already treated,
  who are not at the start of the model; counted as starters of year 1,
  they all began in the first state.
- **\[discuss\]:** (1) they follow the model’s first cycles, so
  probabilities that change with the time since the start (or with age
  through time) treat them as if they had just started, and time in a
  state starts at 0; (2) the values counted at the start are left out,
  as they started before; (3) a PSA or a scenario analysis refuses to
  give a budget impact while the model has some, rather than leaving
  them out (their runs would need one PSA or scenario run per
  state); (4) only Markov models: a partitioned survival model’s curves
  start at the start of treatment, and a simulation would need patient
  profiles;
  5.  [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
      does not fill them from market shares.

### D223. Severity of the condition: NICE’s QALY shortfall and weights — Adopted **\[discuss\]**

- **What:**
  `pex_severity(results, general_qalys, comparator, wtp, weights)` gives
  the absolute shortfall (the general population’s expected QALYs less
  those of current care, the comparator) and the proportional one (over
  the general population’s QALYs), NICE’s QALY weight (1.2 from a
  proportional shortfall of 0.85 or an absolute one of 12, 1.7 from 0.95
  or 18, the higher weight when the two differ and at a cut-off;
  `weights` sets others) and each strategy’s incremental QALYs, ICER and
  INMB with the QALYs weighted. The general population’s QALYs are a new
  analysis setting, `general_qalys` (it changes no result).
  `pex_general_qalys(country, age, utility, male_share, discount, timing)`
  works them out from the life tables of D191 and utilities by age (one
  number, one column or one per sex). App: a *Severity of the condition*
  card on the Results page with the number box and a calculator
  (country, age, share of men, pasted utilities, the model’s rate and
  timing for effects); report section, methods paragraph with the
  equations and NICE’s manual as a reference, R script line, change
  label.
- **Why:** NICE has weighted QALYs by severity since 2022 instead of the
  end-of-life modifier; every NICE submission works out the shortfall,
  and other countries (the Netherlands, Norway) set thresholds by it.
- **\[discuss\]:** (1) the cut-offs 0.85/0.95 and 12/18 and the weights
  1.2/1.7 were confirmed only in part from secondary sources (NICE’s
  page refused the fetch): to be checked against the manual before the
  release, with the presets of D190; (2) the weight comes from the base
  case only, not from each PSA sample, and multiplies every strategy’s
  QALYs gained or lost against current care; (3)
  [`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  uses the UN period life table of 2023 and the utilities given, with
  the years lived in each year of age as the mean of the shares alive at
  its ends, discounted at the start, middle or end of each year as the
  model’s timing; NICE’s DSU calculator for England uses its own data,
  so values can differ slightly;
  4.  no utility norms are built in (no verified source at hand), so the
      user gives them; (5) subgroups and scenarios get no severity of
      their own.

### D224. Black-box checks of a model — Adopted **\[discuss\]**

- **What:** `pex_verify(model, effects, country, age, male_share, psa)`
  returns a row per check with status pass, check, fail or not run:
  three engine checks (every utility 1 gives QALYs equal to life years;
  every cost 0 gives costs of 0; discount rates of 0 give discounted
  results equal to undiscounted ones), and checks of likely mistakes
  (undiscounted QALYs above life years; more than 1% of a cohort alive
  at the end of the horizon; undiscounted life years above the general
  population’s life expectancy from the life tables; two strategies with
  the same costs and QALYs; strategies that still differ in life years
  or QALYs with the effects at their null values; parameters whose 4,000
  PSA draws have a mean more than 1% and 4 Monte Carlo errors away from
  the value; a PSA whose mean costs or QALYs are more than 5% from the
  base case). App: *Verification checks* on page 8 with an optional
  country, age, share of men and effects typed as `hr = 1, rr = 1`;
  report section after the checklist (`verify`).
- **Why:** reviewers spend days on these checks by hand (TECH-VER’s
  black-box tests); a model built in PExEasy can show them at once.
- **\[discuss\]:** (1) the engine checks always pass when the engine is
  right: they document it rather than test the user’s model; (2) the
  cut-offs (1% alive, 1% and 4 errors for draws, 5% for the PSA) are
  judgment calls; (3) with the effects at their null values the effect
  parameters become fixed and their correlations are dropped, so a model
  whose other inputs depend on them may still differ; (4) a simulation
  is not run again (only the draws are checked), a tree gets no checks
  of time; (5) the checks are not kept in saved files and the methods do
  not describe them.

### D225. The general population’s risk of death as the lowest — Adopted **\[discuss\]**

- **What:** settings `mortality_table` (a lookup table of yearly
  probabilities of death by age, such as
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)’s)
  and `start_age` (a number or a formula of the parameters). In a Markov
  model, each cycle raises the probability of moving from each alive
  state to the dead states to at least the table’s at the cohort’s age,
  scaling the other moves of the row by (1 - g) / (1 - p_dead); with
  yearly rates, the rate of death is raised to the table’s and the
  others kept. In a partitioned survival model each curve keeps at most
  1 - g of its value at the previous boundary, then the curves are
  limited by the later ones as before. The table’s probabilities are
  constant hazards within each year of age, so a cycle’s g follows its
  exact ages. App: Settings, Time card; report and methods describe it.
- **Why:** extrapolated curves and fitted risks often fall below the
  general population’s mortality late in life, which reviewers (NICE DSU
  TSD 14 and 21) ask to prevent.
- **\[discuss\]:** (1) every curve of a partitioned survival model is
  held, not only overall survival, as leaving any set of alive states
  includes dying; (2) several dead states share the raise in proportion
  (the first takes all where none had any); (3) the age at the start is
  one per cohort, with no sex mix of its own (the table carries it); (4)
  the medians of curves lowered by it come from the trace, not from the
  formulas; (5) simulations and trees refuse it.

### D226. Utilities that fall with age, from the general population’s norms — Adopted **\[discuss\]**

- **What:** built-in norms,
  `pex_utility_norms(source, sex, male_share, start_age)`: `"uk_5l"`
  (Hernández Alava and Wailoo 2026, EQ-5D-5L with the UK value set of
  2026, HSE 2017-18), `"uk_3l"` (Hernández Alava, Pudney and Wailoo
  2022, EQ-5D-3L, HSE 2014) and `"ara_brazier"` (Ara and Brazier 2010),
  ages 0 to 100, ages below 16 at 16’s value as TSD 23 says;
  [`pex_add_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md);
  the setting `utility_norms` (a lookup table), with D225’s `start_age`:
  each cycle’s utilities of the states are multiplied by the table’s
  mean over the cycle’s ages divided by its value at the age at the
  start.
  [`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  and the severity card take the sources. Values read by script from the
  sources and checked against the DSU report’s Table 1 (30, 50 and 70;
  men at 90), Ara and Brazier’s paper, TSD 23’s worked example (11.965
  against its 11.96, which used England’s life tables of 2017-19) and
  the DSU calculator’s 5L case (12.693 against 12.689).
- **Why:** HTA bodies ask for utilities adjusted for age (NICE DSU TSD
  12 and its 2022 report), and NICE’s severity modifier needs the
  general population’s QALYs; D223 left the norms to the user for want
  of a verified source.
- **\[discuss\]:** (1) the spreadsheets of the 3L and 5L tables state no
  licence; their numbers are model predictions, included with credit
  (the 5L report is CC BY 4.0), and the user may want to confirm with
  the DSU;
  2.  Szende et al.’s (2014) norms of other countries are CC BY-NC, so
      they are not included: other countries’ norms are typed as a
      lookup table; (3) the default source is `"uk_5l"`, as NICE adopted
      the 5L value set in August 2026: utilities on the 3L scale should
      choose `"uk_3l"`; (4) with `sex = "both"` the share of men is the
      same at every age, not the survivors’; (5) the multiplicative
      method only (no additive adjustment and no cap), and values
      counted on entering a state or at the start, simulations and trees
      are left out; (6) no
      [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
      check of utilities above the norms yet.

### D227. An Excel workbook of the model and its results — Adopted **\[discuss\]**

- **What:** `pex_write_xlsx(model, file, dsa, scenarios, psa)` and the
  app’s *Workbook* card write an .xlsx in base R (R/pex_xlsx_f.R, with
  the zip writer of D212, which now takes a part in pieces and refuses 2
  GB or more): About (what each sheet holds), Settings, one sheet per
  section of the inputs with rows, named as the section, then Results,
  Compared, Incremental, Costs by category, By state, Trace, Cycles,
  Paths, Patients, Checks, DSA, Scenario results and PSA samples. Text
  cells are inline strings, so text such as “=1+1” is never a formula;
  numbers in 17 significant digits; NA blank; Inf and NaN as text; a
  bold header row that stays in view. Read by openpyxl and LibreOffice
  in the smoke run.
- **Why:** HTA submissions and reviewers work in Excel; the CSV
  downloads gave one table each.
- **\[discuss\]:** (1) values, not formulas: the workbook does not
  recompute the model (a live Excel model is a much larger piece of
  work); (2) a table too large for a sheet (over 1,048,575 rows or
  16,384 columns) is left out with a note, not cut; text over 32,767
  characters is cut with a warning;
  3.  not yet opened in Excel itself (release check); (4) the workbook
      of a simulation runs it again in R, as the report does.

### D228. Costs in another year’s prices or another country’s currency — Adopted **\[discuss\]**

- **What:**
  [`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  (World Bank GDP deflator or consumer price index of a country, or the
  user’s own index) and
  [`pex_convert_currency()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  (CCEMG-EPPI-Centre: inflate in the costs’ own country to the year
  wanted, then convert at that year’s PPP for GDP, or exchange rate),
  with
  [`pex_price_index()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  and
  [`pex_price_index_countries()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  (R/pex_prices_f.R). The figures are a snapshot of the World Bank’s
  World Development Indicators (CC BY 4.0; 216 economies, 1990 to 2025;
  175 KB), built by tools/build_price_indices.R and read by
  `.pex_data()`, which the life tables now share. The app’s card *A cost
  from another year or country* on the Parameters page converts a cost
  parameter’s value, standard error (not a lognormal’s, on the log
  scale), limits and DSA range by one factor and adds the conversion to
  its description.
- **Why:** published costs come from other years and countries;
  reviewers ask how they were brought to the model’s price year and
  currency.
- **\[discuss\]:** (1) the GDP deflator is the default, as in the
  CCEMG-EPPI-Centre converter; for UK health care costs NICE’s reference
  case uses the NHS cost inflation index, which is not built in (given
  as `index`); (2) inflate first, then convert at the year wanted (the
  other order gives slightly other numbers); (3) PPPs for GDP, not
  health-specific ones (not in the World Development Indicators); (4)
  the snapshot is rebuilt by hand before a release; (5) converting a
  parameter twice converts it twice (undo restores it).

### D229. Who gains and who loses: distributional cost-effectiveness analysis — Adopted **\[discuss\]**

- **What:**
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)
  (R/pex_dcea_f.R), the aggregate distributional analysis of Love-Koh et
  al. 2019: the patients treated (`patients`, by default the analysis
  settings’ people a year) gain each strategy’s incremental QALYs,
  shared among the groups by their shares of the patients; its
  incremental costs displace care worth cost / threshold QALYs
  (threshold by default the willingness to pay), shared by the groups’
  shares of the opportunity cost; each group’s lifetime health after is
  its health plus its net benefit per person. Measures before and after:
  mean, gap, slope index of inequality (weighted on the groups’ ridits,
  in row order), Atkinson (aversion 10.95) and Kolm (0.15) indices and
  their equally distributed health (Robson et al. 2017); welfare change
  = change in equally distributed health x population; the quadrant of
  the equity-efficiency impact plane; the Atkinson aversion where the
  welfare change turns sign. `use_subgroups` takes each group’s results
  from the subgroup of its name.
  [`pex_dcea_england()`](https://pexeasy.ipen.page/reference/pex_dcea_england.md):
  IMD fifths of 11.2 million, QALE at birth 2017-18 (Love-Koh et
  al. 2023, Table 2) and opportunity cost shares (Love-Koh et al. 2020,
  Table 5).
  [`pex_plot_dcea()`](https://pexeasy.ipen.page/reference/pex_plot_dcea.md);
  the app’s card *Who gains and who loses*.
- **Why:** NICE and other HTA bodies increasingly ask who gains and who
  loses; the method needs only the model’s results and published
  population figures.
- **\[discuss\]:** (1) the patients’ shares default to equal fifths,
  which shows only the opportunity cost’s gradient: a disease’s own
  shares (such as its hospital episodes by fifth) must be entered; (2)
  the threshold defaults to the model’s willingness to pay, not the
  NHS’s estimated marginal productivity (about 13,000 GBP per QALY,
  Claxton et al.); (3) equal fifths of England’s mid-2018
  population; (4) not yet in the report, methods, workbook, R script or
  saved files (the card’s inputs are not saved with the model); (5) the
  slope index ranks the groups in their row order, so the rows must go
  from the worst off to the best off;
  6.  the QALE figures are facts from a CC BY-NC article, cited, not its
      text; (7) no PSA of it yet.

### D230. Treatment sequences — Adopted **\[discuss\]**

- **What:** `pex_sequence_model(treatments, sequences, ...)`
  (R/pex_sequence_f.R) builds a Markov model with states Line 1 to Line
  L (L the longest sequence), No further treatment and Dead, a strategy
  per sequence (the first the comparator) and yearly rate transitions
  (D186): a treatment is stopped at log(2) / its median years on it
  (exponential time on treatment), leading to the next line or to no
  further treatment; death at -log(1 - p) on treatment and after the
  last line. Yearly costs (unit year) and utilities per line; a
  treatment’s one-off cost at its start counts at the start for line 1
  (start values) and, for a later line, as the line before’s rate of
  stopping times the cost (a yearly cost of the line before), which
  counts every start, also of people who go through a line within one
  cycle, as arrivals at the cycles’ ends would not. Parameters (tot\_,
  c\_, u\_, sc\_, p_death, p_death_after, c_after, u_after) with
  beta-PERT distributions and DSA ranges of 20% either way
  (probabilities of death at most halfway to 1).
  [`pex_all_sequences()`](https://pexeasy.ipen.page/reference/pex_sequence_model.md):
  every order of `lines` treatments (at most 1,000). The app: *Build
  treatment sequences* on the Start page (at most 120 sequences) and a
  template in *Start a new model*. Smoke run: two sequences equal a hand
  calculation with the matrix exponential to the cent.
- **Why:** sequences of treatments (rheumatoid arthritis, multiple
  sclerosis, cancers) are common in HTA and tedious to build by hand:
  each order needs its own transitions and values.
- **\[discuss\]:** (1) exponential time on treatment from the median (a
  constant rate); curves of time on treatment, or rates that change with
  the time on a line, need the model edited (tunnel states); (2) one
  probability of death on treatment for every line, and one after; (3) a
  treatment’s time on it, cost and utility are the same on every line
  (no loss of effect in later lines unless edited); (4) start costs of
  later lines as rate times cost (exact in continuous time) rather than
  entry values; (5) 20% ranges as placeholders for the evidence’s; (6)
  at most 120 sequences in the app and 1,000 in
  [`pex_all_sequences()`](https://pexeasy.ipen.page/reference/pex_sequence_model.md).

### D231. The app in other languages — Withdrawn

- **What:** a list at the top of the page (English, Español, Français,
  Português) translates the menus, card titles, sections, buttons,
  dialog titles and tips (title and aria-label) in the browser:
  pex-app.js looks up each text node of those parts, and each tip, in
  pex-i18n.js’s dictionary of English texts (211, each with es, fr and
  pt) and puts back the English when the list goes back to English;
  while another language is chosen a MutationObserver translates what R
  adds or changes. The choice is a cookie, like the view (D85), never an
  input: R, results, messages, notes, help texts, reports and methods
  stay in English. English is the default, whatever the browser’s
  language; in English the page is left untouched. One file for both
  versions (www is copied to the web build).
- **Why:** Spanish, French and Portuguese cover most HTA users outside
  the English-speaking world (Latin America, Spain, France, Canada,
  Brazil, Portugal, francophone Africa), and finding one’s way is where
  a translation helps most at the least risk: a translated label cannot
  change a value or a result.
- **\[discuss\]:** (1) phase 1 covers navigation, titles, buttons and
  tips only; labels of inputs, guided notes, help, results tables,
  messages and reports remain English (a later phase would move R’s
  texts to a dictionary the server reads); (2) translations are
  Claude’s, unchecked by native speakers in the field; (3) Spanish is
  neutral Latin American (costo, computadora, agregar; usted),
  Portuguese Brazilian (sobrevida, desfechos, salvar, baixar), French of
  France; (4) QALY, DSA, PSA, R and CHEERS kept in English (es AVAC, pt
  AVAQ not used), so that the labels match the untranslated results; (5)
  English by default rather than the browser’s language; (6) the
  dictionary keyed by the English text, so one text has one translation
  wherever it appears (Fit: ajustar, ajuster).
- **Withdrawn (25 December 2026):** at the user’s request the app is in
  English only: the list of languages, `pex-i18n.js`, its R file and
  test were removed (11.200); other languages are not planned (item 74).

### D232. Calls on every open point, under the user’s delegation — Adopted

- **What:** `notes/calls.md` gives a call on each of the 11 test
  questions of 24 December 2026, on the calls of D158, D173 and D174,
  and on the open points of every decision still marked **\[discuss\]**
  (D50 to D231). Most points stay as built. Those that need code or test
  changes are made in the first batch of the next testing pass, each
  test change listed in `progress.md`’s “Changed tests”. Checks by hand
  wait for the release, and the rest is a backlog, gathered in `PLAN.md`
  section 8.
- **Why:** the user asked on 25 December 2026: “can you not just take a
  practical approach to call and all of them and just list them for my
  reference later? If there’s anything which is very, what do you say,
  direction changing or something like that, do let me know.”
- **Status:** the calls are Claude’s, made under the standing delegation
  (“you take decisions”), not the user’s approvals, and the
  **\[discuss\]** marks stay until the user has read the page. One point
  changes direction and was asked rather than called: starting the
  testing pass now, before more features (answered in D233: not now).
  The calls that change code or tests were applied in 11.102.

### D233. Building before testing, without infectious-disease models — Adopted

- **What:** the user’s answers of 25 December 2026 to the planning
  reply. No testing pass now: building continues, and testing passes
  come later, in iterations. Infectious-disease and transmission models
  are never part of PExEasy’s plan. Pilot testing with other modelers
  waits until just before the release, and a live Excel model until
  after the first release. Next come sources for parameters and the
  other improvements of `PLAN.md` section 8, in the order of 8.6. The
  calls of `notes/calls.md` that change code or tests are applied while
  building (11.102).
- **Why:** “Not at all, no testing passes now, we have to keep
  developing now, test passes come later, it is an iterative thing not
  getting all ready now even before a formal release / Infectious model
  and disease transmission is out of question, never in our plan remove
  it. / Work on all the other tool-improving things you’ve mentioned /
  And amongst future things, we will defer doing pilot testing with
  others just before release, live Excel comes after first release, work
  on sources for parameters”.

### D234. A source for each parameter — Adopted **\[discuss\]**

- **What:** the parameters table gains a column `source`, text, blank by
  default (older files read as blank), where each value comes from. The
  app shows it as *Source*, the last column of the parameter grid, in
  both views. The report’s and the methods’ tables of parameters show it
  when any parameter has one; CHEERS item 22 counts the parameters with
  a source;
  [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)‘s
  task “Give the source of each parameter” reads it (it read the
  descriptions); the R script writes it only when one is given; the
  workbook and the saved files keep it. A source is results-neutral:
  `.pex_same_results()` leaves it out, so typing sources keeps the app’s
  analyses. A converted cost (D228) notes its conversion in the source.
  Adding a fitted curve again keeps its parameters’ sources. The
  examples give their sources, from their descriptions.
- **Why:** the user asked for it on 25 December 2026 (“work on sources
  for parameters”); reviewers ask first where each number comes from
  (PLAN.md 8.5).
- **\[discuss\]:** (1) one free-text column, not a structured reference
  (authors, year, DOI) nor a link to a list of references: free text
  takes any citation, page or table; (2) only parameters, not lookup
  tables, whose descriptions already say where they come from (the life
  tables of D191 name the UN’s), nor correlations; (3) the templates
  (vaccination, cancer_psm, screening_tree, the new model and the
  sequences) leave their made-up values without a source, so that the
  checklist asks for the user’s own; (4) the conversion note of D228
  moved from the description to the source, which changes that test; (5)
  the builder’s answers have no source either, for the same reason as
  the templates.

### D235. Everything the app computes in the report, methods, workbook and R script — Adopted **\[discuss\]**

- **What:**
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  take the PSA of every scenario (D185) and of every subgroup (D187) and
  a distributional analysis (D229); the full report ends with the CHEERS
  2022 checklist (D189);
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  takes the verification checks (D224). The app passes what it has run.
  The session’s R script writes the calls of the PSA of every scenario
  and subgroup and of
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) with
  England’s groups (commented, as its other analyses).
- **Why:** PLAN.md 8.3 item 13 and 8.5 item 5: a report that leaves out
  an analysis the app shows is incomplete for a reviewer; the user, 25
  December 2026: “Work on all the other tool-improving things you’ve
  mentioned”.
- **\[discuss\]:** (1) the distributional analysis’s inputs (its groups,
  patients, threshold and aversions) are still not saved with the model,
  so the script writes England’s groups as a template; (2) the DCEA
  result has no model of its own, so its check is only that its
  strategies are the model’s; (3) the CHEERS checklist is in every full
  report (not optional), and not in the short summary; (4) the value of
  information by scenario or subgroup is still not offered (D185 (2)).
- **Changed (11.204, L36):** they also take the results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  (D264 to D266), which carry what was priced (the headroom’s parameter,
  strategy and best values; the implementation’s shares and population);
  the app passes the price curve while its PSA is current, the headroom
  while the model’s results are, and the value of implementation from
  the shares entered. The script writes their calls as a template (the
  price’s parameter and the shares are not saved with the model, as
  (1)).

### D236. A Kaplan-Meier curve with a tail fitted to the later data only — Adopted **\[discuss\]**

- **What:** `pex_km_tail(fit = "after")` (D184 (1)): the chosen
  distribution is fitted again by
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  with the same groups (in their order), unit, clock and cure model, to
  the times after `at` of the people still at risk at `at`, measured
  from `at`; the joined curve is KM(t) before `at` and KM(at)
  S_after(t - at) after, with `pmax(t - at, 0)` in the tail’s formulas
  (both branches of [`ifelse()`](https://rdrr.io/r/base/ifelse.html) are
  evaluated over vectors of times). Parameters `<name>_tail_...`, so
  that a model can hold both fits; each group needs an event after `at`.
  Only for curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).
  Page 6a: a box under the Kaplan-Meier time.
- **Why:** calls.md (D184): “a tail fitted only to the data after a
  chosen time, as appraisals often do”; PLAN.md 8.6.
- **Check:** the refit’s parameters equal flexsurv’s `flexsurvreg()` on
  the shifted later data (shape, scale, arm effect to 7 digits); the
  joined curve equals KM(2) S_after(t - 2), and the Markov probabilities
  1 - S(t + h)/S(t) to 2e-16; the exponential tail’s rate is the events
  over the time at risk after `at`.
- **\[discuss\]:** (1) the tail’s clock restarts at `at` (time since
  `at`), the usual piecewise approach; a fit that keeps the time since
  the start with left truncation (as `Surv(at, t, d)` in flexsurv) is
  not offered; with an exponential tail they agree; (2) the refit’s
  goodness of fit (AIC) is not compared across distributions on page 6a,
  which still ranks the fits to all the data; (3) the Kaplan-Meier
  tables stay fixed in the PSA (D184 (2)).

### D237. The builder’s life table itself, and times from rates that change with age — Adopted **\[discuss\]**

- **What:** (1) `qpiecewise(u, times, rates, from, hr)` in simulation
  formulas (D149 (1)): the quantile of a piecewise-exponential time from
  `from`, the rates constant between the times, times `hr`; internal, in
  PExEasy’s namespace, where the simulation engine evaluates formulas.
  2.  *Build a model step by step*, step 3: *Use the life table itself*
      (`wz_lt_use`) puts the chosen life table (ages 0 to 100; from the
      age at the start the mix of men and women at that age, below it
      that from birth, read only by a lower age in a sensitivity
      analysis) in the model as `life_table`; the Markov model’s
      `q_other` becomes
      `rescale_prob(lookup(life_table, age), 1, cycle_length)` and the
      simulation’s draw
      `qpiecewise(runif(1), 0:100, c(<-log(1 - q)>), from = age)`; no
      parameters `p_other_death` and `other_death_doubling`. (3) A
      partitioned survival model can keep each curve’s risk of death at
      least the general population’s (`wz_floor`; settings
      `mortality_table` and `start_age`, D225).
- **Why:** D192 (1) and D195 (2) in calls.md; PLAN.md 8.6 item 5.
- **Check:** the Markov trace equals the product of (1 - q)(1 - p) by
  hand to 1e-16; `qpiecewise()` equals
  [`qexp()`](https://rdrr.io/r/stats/Exponential.html), the piecewise
  closed form and the hazard-ratio scaling, and the mean of 200,000
  draws from a life table its life expectancy (24.27 and 24.26 from 60,
  UK); the floor lowers a long-tailed partitioned survival model’s life
  years.
- **\[discuss\]:** (1) the simulation writes the table’s 101 rates into
  its formula, as simulation formulas take numbers, not tables; (2) the
  Markov model reads the age at the start of each cycle, so a cycle that
  spans two ages takes the first one’s risk (exact for yearly cycles
  from a whole age); (3) the life table is fixed in the PSA; (4) the
  Gompertz numbers stay the default, as the table needs a country.

### D238. qtimecov()’s own messages in place of PExEasy’s checks at each step — Adopted

- **What:** D171 (8) in calls.md. The compiled
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) names
  the parameter, what it is for the distribution, the value (text
  quoted) and the time when a value of `a` or `b` is not one finite
  number of its range:
  `qtimecov() with "exp": a (the rate) must be a finite number of 0 or more, not -0.05, at time 3.`
  PExEasy’s translation no longer wraps the formulas of `a` and `b` with
  checks at each step, nor checks `a` or `b` given by a name at each
  call; the luck and the steps are still checked at each call, and
  numbers written in formulas before the run, in PExEasy’s words.
- **Why:** the checks at each step added 7% to 39% to runs with
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
  repeated what the compiled code checks.
- **Changed tests:** progress.md 35 to 37.

### D239. The simulation engine’s build kept in the workflows’ cache — Adopted

- **What:** D181 (2) in calls.md. The web-engine action restores
  `_engine/repo` (PExEasy built for webR) from the cache, keyed by the
  webR version and the hash of DESCRIPTION, NAMESPACE, .Rbuildignore,
  R/, src/, inst/, the wasm build script and the action; on a miss it
  builds as before and saves the build. The packages PExEasy needs are
  still taken from repo.r-wasm.org at each run.
- **Why:** the engine took about 100 of a preview’s 400 seconds (25
  December 2026); runs for the site’s articles, runs again and
  publications of a preview’s commit rebuilt it with no change to the
  package.
- **Note:** a change to any file of the package still rebuilds it, as
  the engine is the whole package; caching the compiled code apart from
  the R code was left out as fragile.

### D240. Accessibility basics of the app — Adopted **\[discuss\]**

- **What:** PLAN.md 8.6 item 7. Tables of inputs: `aria-label` the
  section in sentence case, `th scope="col"`, `aria-invalid` on number
  cells that R cannot read (their title already says why); left and
  right arrows move between cells from the start or end of a cell’s text
  (always from a check box; never from a list, which some browsers
  change with them). Plots: `renderPlot(alt = )` from `.pex_plot_alt`,
  with a note on the line under the plot and the report’s tables.
  Notifications: Shiny’s panel gets `role="status"` and
  `aria-live="polite"` when it appears. Contrast: the delete button’s
  hover colour \#c62828 (5.2:1).
- **Why:** basics that cost little, before a wider audience (calls.md,
  PLAN.md 8.3).
- **Check:** Chromium: the parameters table is named “Parameters”, its
  headers are scoped, ArrowRight at the end of a name moves to its
  description and ArrowLeft back, “abc” in a number cell is marked
  invalid, and the plots of Results have their texts; no page errors.
- **\[discuss\]:** (1) the plots’ texts say what a plot shows, not its
  numbers, which the report’s tables give; (2) no full audit (screen
  readers on each page, focus order of dialogs, the diagrams’ SVG); (3)
  the cells keep borders only on hover, as before.

### D241. pex_verify() compares the quality of life with the population norms — Adopted **\[discuss\]**

- **What:** D226 in calls.md. With `country` and `age`, a check “Quality
  of life is below the general population’s”: each strategy’s
  undiscounted QALYs per undiscounted life year against the UK’s
  EQ-5D-5L norm at the age at the start
  (`pex_utility_norms("uk_5l", male_share)`); “check” where above, “not
  run” without an age or where every strategy’s QALYs equal its life
  years (a model that counts life years).
- **Why:** utilities above the population’s of the same age are a common
  mistake (NICE DSU TSD 12 and 23); the norms are in PExEasy since D226.
- **\[discuss\]:** (1) the lifetime average is compared with the norm at
  the start, which the population’s falls below with age, so only a
  clear excess is flagged; (2) the UK norms serve every country, as
  PExEasy has no others; (3) cohort models only, as the other checks of
  the base case.

### D242. An example with Dirichlet groups — Adopted

- **What:** D183 (5) in calls.md. `pex_example("tkr")` (Dong and Buxton
  2006, as rdecision’s vignette SM02): each origin state’s monthly
  probabilities, the rest of the row included, are parameters `p_XY` of
  distribution “dirichlet” in a group “Moves from X” with counts 1,000
  times the probabilities, in place of gamma counts `g_XY` divided by
  calculations `tot_X` (the same Dirichlet distribution); the rest of
  each row stays the complement C. `.pex_check_unused()` counts every
  member of a group that a formula uses as used.
- **Why:** the example’s source draws these rows from Dirichlet
  distributions; users see the feature in a published model.
- **Check:** base case equal to the vignette’s costs and QALYs (to
  1e-12), no warning of unused parameters, every sampled row adds up to
  1, the means of 2,000 samples near the values. The cross-check builds
  its own model from rdecision’s and is unchanged.

### D243. A template of a patient-level simulation — Adopted

- **What:** D210 in calls.md. `pex_example("chronic_sim")`, made by
  `.pex_wizard_model()` from illustrative answers (Healthy, Sick, Dead;
  age 60, SD 8; one smoker in five with a hazard ratio of 1.8 for
  falling sick; a stay in hospital at 0.02 and 0.3 a year; a new
  treatment with a hazard ratio of 0.7; ranges of 20%), listed among
  *Start a new model*’s templates and the app’s simulations; no sources,
  as the other templates.
- **Why:** every other model type had a template; building it with the
  builder keeps it a model the builder can make and the checks accept.

### D244. Names of a pasted matrix matched to parameters — Adopted

- **What:** D208 (4) and D65’s second point in calls.md. In *Paste a
  matrix*, each name of the parsed matrix that is not a parameter gets a
  list of the model’s parameters (`.pex_matrix_map_id()`), preselected
  by `.pex_matrix_guess()` (the one parameter of that name in other
  letter cases, or ending in “\_” and that name); Apply passes the
  mapped names to `pex_set_covariance(parameters = )`, and asks for a
  choice where one is missing or two names map to one parameter.
- **Check:** Chromium, HIV example: “RR” and “cost_a” mapped to rr_comb
  and c_med_A give their correlation of 0.3; Apply without a choice says
  which name needs one.

### D245. The analyses in a simulation’s R script — Adopted

- **What:** PLAN.md 8.6 item 8. `.pex_des_script()` ends with the model
  built by
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  (`.pex_model_call()`, factored out of the cohort script) and
  `.pex_script_analyses(model, results = "pex_run(model)")`, all
  commented but the model; the engine’s `results` stay the script’s base
  case.
- **Why:** a simulation’s script gave the engine’s base case only, while
  the app runs its analyses; a reviewer could not rerun them from it.
- **Check:** the appended
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) call
  rebuilds a model with the same results; the cohort script is
  unchanged.

### D246. The EVPPI over a range of thresholds — Adopted **\[discuss\]**

- **What:** D50’s open point in calls.md.
  `pex_evppi_curve(psa, wtp, parameters, population, seed, se)` runs
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) at
  each threshold (11 from 0 to three times the model’s by default) and
  returns a long data frame with the EVPI at each as an attribute;
  [`pex_plot_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the `n` largest (6) and the EVPI dashed, with the plots’
  readout.
- **Why:** a single threshold hides where each parameter matters; voi
  and BCEA give the EVPPI against the threshold.
- **\[discuss\]:** (1) the regressions are fitted again at each
  threshold, so a threshold’s numbers equal
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)’s
  there, rather than fitting costs and QALYs once (faster, but a
  different estimate); (2) not yet in the app, report or methods.

### D247. Other designs of a study’s EVSI — Adopted **\[discuss\]**

- **What:** D106 (4).
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) takes
  `"trial_normal"` (two means, the same known `sd`; tensor regression as
  for two parameters), `"poisson"` (events at a yearly rate among `n`
  people followed for `followup` years, 1 by default:
  `qpois(u, n * followup * lambda)`) and `"gamma_known"` (the mean of
  `n` gamma observations with mean `theta` and known `sd`:
  `qgamma(u, n theta^2 / sd^2, n theta / sd^2)`). The card offers them
  with a follow-up box; its choices were already saved with the session
  (D83, 11.41), so D106 (5) is done but for the R script, which now
  writes the EVPPI, its curve (D246) and a binary study of the first
  beta parameter.
- **Why:** studies of rates, costs and continuous outcomes in two arms
  are common; the inverse CDF keeps the same uniforms for every size.
- **\[discuss\]:** (1) times to event with censoring are approximated by
  the count over person-years, exact for a constant rate and rare
  events;
  2.  the gamma design holds the standard deviation, not the coefficient
      of variation, fixed across samples; (3) labels in other languages
      wait for languages phase 2.
- **Check:** doubling the follow-up equals doubling the people, and four
  times the people with twice the standard deviation gives the same
  gamma statistic, both exactly; report and methods name the designs.

### D248. Reference cases of SMC, IQWiG and ZIN — Adopted

- **What:** D190’s next bodies. SMC (3.5% for both, scenarios 0% and 6%,
  25,000 GBP as NICE’s lower end, which SMC notes having no fixed
  threshold), IQWiG (3% for both after the first year, scenarios 0% and
  5%, no threshold) and ZIN (3% for costs, 1.5% for effects, a scenario
  without discounting, no single threshold), each from the body’s
  current document, read in full.
- **Why:** HTA submissions in Scotland, Germany and the Netherlands are
  common; each preset carries its source so a user can check it.
- **Left out:** HIQA (Ireland), whose site answered 503 to every request
  on 25 December 2026; to add once it can be read (PLAN.md 8.6).
  Secondary summaries give 4% for both, but its 2025 guidelines were not
  seen.

### D249. Discount rates that change after some years — Adopted **\[discuss\]**

- **What:** PLAN.md 8.4 item 22 (HAS’s falling rate). Settings
  `discount_after`, `discount_costs_after`, `discount_effects_after` (NA
  by default; a missing later rate keeps the first). The cohort engine’s
  factors are `(1 + r)^-min(t, a) (1 + r')^-max(t - a, 0)` at each
  cycle’s discount time (`.pex_discount_factors()`); the HAS preset
  gives a = 30 and 1.5%. Report, methods (key points, CHEERS, an
  equation), the change log, the R script (written only when set) and
  the app’s discounting card carry it; the model checks warn when the
  change falls at or after the horizon.
- **Why:** HAS’s guideline 7 (2020): “2.5% for time horizons of less
  than 30 years. Beyond that, the rate gradually decreases to a floor
  level set at 1.5%” (Lebègue 2005); lifetime models in France need it.
- **\[discuss\]:** (1) HAS gives no formula; a step to 1.5% for the
  years after 30 is the common reading, under which the average rate
  falls gradually towards 1.5%. (2) Simulations refuse it: their
  compiled discounting of ongoing, instant and cyclical outcomes takes
  one rate, and splitting cyclical outcomes at the break risks counting
  one twice.
  3.  NICE’s severity (D223) still discounts the general population at
      the first rate; it is meant for NICE’s constant 3.5%. (4) One
      change only (the UK Green Book’s several steps are not a reference
      case).

### D250. Calibration targets given as counts — Adopted

- **What:** PLAN.md 8.4 item 22. `calibration_targets` gains `n`, the
  people a share was observed in (blank: none). Such a target adds its
  weighted binomial deviance, 2\[x log(x/(n m)) + (n − x) log((n −
  x)/(n(1 − m)))\] with x = n × share, to the measure of fit instead of
  its squared difference (`.pex_calibration_fit()`), in the search and
  in SIR’s likelihood (exp of minus half the measure). A share of 0 or 1
  that the counts rule out is infeasible.
- **Why:** targets often come as “112 of 140 alive”; their standard
  error follows from the count, and a binomial likelihood is right near
  0 and 1, where the normal one is not.
- **Note:** the result column keeps its name `sum_of_squares`; texts
  call the measure “weighted sum of squared differences and binomial
  deviances” when a target is a count.

### D251. The Tegaderm tree’s PSA, and log-normal study costs left out — Adopted

- **What:** PLAN.md 8.4 item 22. The example’s parameters take the
  vignette’s gamma and beta distributions (as means and standard
  deviations: beta(1, 475) by its moments) and log-normal ratios: hazard
  ratios with median 0.402 and log standard error (log 0.868 − log
  0.186) / 3.92, the paper’s interval being symmetric on the log scale;
  the relative risk of dermatitis with median 1 and the vignette’s log
  spread, sqrt(log 1.25). Base case and one-way ranges unchanged (the
  validation’s numbers stand).
- **Why:** the vignette fits its log-normals to 0.402 as a mean;
  PExEasy’s log-normal value is a median, and the paper’s estimate is
  one.
- **Left out:** log-normal study costs for the ENBS (D109): the cost’s
  distribution would need simulation for the chance a study is worth it,
  and its point value would become a median; voi’s normal approximation
  is kept.

### D252. The cancer simulation’s coefficients in its PSA — Adopted

- **What:** PLAN.md 8.4 item 22. The three Weibull curves of
  `cancer_sim` take flexsurv’s covariance matrices of the paper’s fits
  to hesim’s onc3 (refitted from hesim 0.5.8’s data with the paper’s
  code, 7 significant digits; positive definite): shapes and scales
  log-normal (medians = the example’s values), effects normal, and
  [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
  for the 15 + 15 + 6 correlations. A Gaussian copula with normal
  margins on the log scale is the multivariate normal of the estimates,
  as hesim’s `uncertainty = "normal"` draws them.
- **Check:** 20,000 draws: means and covariance of the first curve as
  the fit’s (within 3% of the correlation scale); the base case and the
  cross-check’s values are unchanged.

### D253. An average of fitted survival curves — Adopted **\[discuss\]**

- **What:** `pex_average_curves(fits, distributions, weights = "aic")`:
  S̄(t) = Σ w_k S_k(t) of curves of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  Akaike weights by default (exp(−Δ/2), normalized), BIC weights or
  given weights. Every curve’s parameters are kept, renamed
  `<name>_<distribution>_<parameter>`, with distributions and
  correlations; weights are fixed parameters `<name>_w_<distribution>`.
  The per-cycle probability is 1 − S̄(t+h)/S̄(t) (1 where S̄(t) is 0). Page
  6a lists “Average of the fitted curves (AIC / BIC weights)” among the
  curves to add (not with a Kaplan-Meier tail).
- **Why:** model averaging is a recognised way to carry the choice of
  extrapolation into the decision (Jackson et al. 2010; NICE DSU TSD
  21), and PExEasy already fits the candidate curves.
- **\[discuss\]:** (1) weights are fixed in the PSA (no resampling of
  the weights); (2) curves of different groups share the weights of the
  whole fit; (3) the long formulas are written out, not a new function,
  so that the R script and the web version need nothing new.

### D254. A scenario of each extrapolation — Adopted

- **What:** `pex_add_curve_scenarios(model, curve)` adds, for a curve of
  [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md),
  a scenario per distribution that sets its weight parameter to 1 and
  the others to 0 (none for a curve the base case uses alone; same-named
  scenarios replaced; the curve must be in the model).
  `weights = "best"` puts all the weight on the lowest AIC. Page 6a:
  choice “The curve with the lowest AIC, the others as scenarios” and a
  box “And a scenario with each curve alone” (on by default) for any
  average.
- **Why:** the weights as parameters make each distribution a scenario
  of one model, with no formula to rewrite; NICE and others expect
  scenario analyses of the extrapolation.

### D255. Outcomes counted in their own units — Adopted

- **What:** a section `natural_outcomes` (`name`, `description`, `unit`
  per cycle or per year, `discount` TRUE/FALSE, `better` fewer/more) for
  Markov and partitioned survival models and trees. Their names go in
  the `value` column of state, entry, start and node values; the engine
  counts them as costs but discounts them at the effects’ rate
  (`discount = TRUE`, the default) or not at all; the results keep
  `natural_outcomes` (`value` as counted, `value_undisc`), the PSA each
  sample’s totals.
  [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  gives each total and the incremental analysis of
  [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md) with
  the outcome (sign changed when fewer are better) as the effect, or a
  PSA’s means and intervals. Report, workbook, methods, app grid and
  results card; the Tegaderm tree counts infections.
- **Why:** cost per event avoided and cost-consequence tables are the
  common way to report trees and many cohort models; discounting
  outcomes at the effects’ rate keeps their ratios consistent with
  costs, and counting them as costs reuses the engine’s paths for
  values.
- **Not yet:** simulations (their outcomes of kind “other” already count
  events; a direction for them would give the same tables), one-way and
  scenario analyses of an outcome’s cost.

### D256. A distribution calculator with a picture — Adopted

- **What:** `pex_distribution(dist, ...)` from one of: value and SE (as
  the parameters take them), mean and SD (a lognormal’s turned into its
  median and log SD, with a note that the base case is then the median),
  an estimate and interval
  ([`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md),
  fitted at both limits for beta and gamma), median and quartiles
  (normal and lognormal in closed form, beta and gamma by least squares
  on the quartiles, with a note when no such distribution fits), events
  out of n (Beta(r, n - r)) or in a time at risk (Gamma(r, T)), or a
  range (uniform, triangular, PERT); a truncated normal is cut at
  `min`/`max`. Its quantiles come from `.pex_quantile()`, so the picture
  and summary are what the PSA draws; the density is drawn relative to
  its peak.
  [`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md);
  the app’s card on the parameters page.
- **Why:** the commonest question when entering a PSA is which
  parameters of which distribution match the published numbers; seeing
  the draws before using them catches wrong standard errors and scales.

### D257. Plots downloaded as PNG, SVG or PDF — Adopted

- **What:** `.pex_plot_output()` puts links under each plot (`<id>_png`,
  `_svg`, `_pdf`); `.pex_readout_plot()` serves them by drawing the plot
  again (`.pex_plot_file()`) at its size on the screen (`clientData`;
  720 x 450 when hidden): PNG through
  [`shiny::plotPNG()`](https://rdrr.io/pkg/shiny/man/plotPNG.html) at
  300 dpi, SVG with [`svg()`](https://rdrr.io/r/grDevices/cairo.html)
  (offered only where `capabilities("cairo")`), PDF with
  [`cairo_pdf()`](https://rdrr.io/r/grDevices/cairo.html) or else
  [`pdf()`](https://rdrr.io/r/grDevices/pdf.html). A plot that cannot be
  drawn gives its reason on the page. File names `pexeasy-<plot>.<ext>`.
- **Why:** figures for slides and papers; drawing again at the screen’s
  size keeps text and layout as seen, and one place serves all 33 plots.
- **Later:** sizes other than the screen’s and restyling (item 48).

### D258. A converter of common numbers — Adopted

- **What:** the app’s card *Converter* (5. Parameters) runs the
  conversion helpers on numbers typed in and shows the result with the
  formula that gives it (to paste into a calculation, so that the PSA
  varies its inputs);
  [`median_to_rate()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  (exponential, log(2) / median) joins the helpers and the formulas’
  functions.
- **Why:** the helpers existed for formulas but not as a calculator for
  published numbers.

### D259. An input updated with new data — Adopted

- **What:** `pex_distribution(dist, prior =, events =, n = / time =)`:
  the conjugate update of a beta prior with events out of n, or of a
  gamma prior with events in a time at risk, the prior’s shapes from its
  mean and standard error (`.pex_dist_update()`); zero events allowed
  with a prior. The calculator’s form *update* uses the chosen
  parameter’s own distribution as the prior.
- **Why:** the usual way to combine a published estimate with new local
  data, kept within the two conjugate cases that need no sampling.

### D260. Experts’ judgments pooled into a distribution — Adopted

- **What:** `pex_elicit(judgments, dist, weights)`: each expert’s
  quantiles fitted by least squares on the quantile scale (normal and
  lognormal by a straight line on the normal quantiles; beta and gamma
  by [`optim()`](https://rdrr.io/r/stats/optim.html)), a linear opinion
  pool of the experts’ distribution functions (equal weights unless
  given), its 5th to 95th percentiles found by
  [`uniroot()`](https://rdrr.io/r/stats/uniroot.html), and one
  distribution of the family fitted to them, the parameter’s new
  distribution
  ([`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)).
  Chips in bins are read as each bin’s upper edge with the share of
  chips at or below it (SHELF’s roulette method). The calculator card’s
  form *elicit* takes the percentiles and one line per expert.
- **Why:** SHELF’s quantile and roulette methods are the usual ways to
  elicit an input without data; the linear pool is SHELF’s default. Base
  R only, no new dependency.

### D261. Discount rates that change in several steps — Adopted

- **What:** `discount_after` holds one or more increasing years and the
  later rates one per change (or one for all; a missing one keeps the
  rate before). `.pex_discount_factors()` multiplies each period’s (1 +
  rate)^-(its years before t), the same numbers as D249’s formula for
  one change. Checks: increasing years above 0, rates of length 1 or one
  per change, each in \[0, 1). Files write the years as an array; the
  app’s three boxes take numbers separated by commas. The Green Book
  preset (supplementary guidance on discounting, updated 28 October
  2026, paragraphs 3.8 and 3.9): forward rates 3.00% to year 30, 2.50%
  to year 75, 2.25% to year 125 (kept after it); its health discount
  rate was removed for a 2% yearly rise of health effects’ value, set as
  effect rates (1 + r) / 1.02 - 1. A scenario that changes a discount
  rate leaves out that rate’s later rates, so its rate is flat: before,
  France’s “No discounting” scenario still discounted at 1.5% after 30
  years.
- **Why:** schedules such as the Green Book’s fall in more than one
  step; a flat scenario rate is what HTA bodies’ sensitivity analyses
  mean.

### D262. Units on parameters — Adopted

- **What:** the parameters’ column `unit` (“” for as used, or years,
  months, weeks, days, per year, per month, per week, per day);
  `.pex_par_scale()` gives the factors (1/12, 7/365.25, 1/365.25; 12,
  365.25/7, 365.25) of those other than years, and each engine (cohort,
  tree, simulation) multiplies the parameter’s values by its factor
  where it gives them to the formulas, so the base case, DSA, PSA,
  threshold, scenarios and calibration all convert, and their results
  and plots show the values as typed. A Dirichlet share has no unit; an
  unknown unit is an error. Probabilities over another period are not
  converted:
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  does that in formulas.
- **Why:** published times and rates come in months or weeks; converting
  by hand is a common source of mistakes, and keeping the typed value
  keeps the inputs checkable against the source.

### D263. The number needed to treat — Adopted

- **What:** `pex_nnt(x, years, states, outcome, comparator)`: risk = the
  share of the trace in `states` (default the dead states) at each year,
  read between the ends of cycles by linear interpolation; ARR = the
  comparator’s risk minus the strategy’s; NNT = 1 / \|ARR\|, labelled to
  treat (ARR above 0), to harm (below 0) or none (Inf). With `outcome`,
  the risk is its undiscounted total per person, the way for trees. The
  report shows it for cohort models with a dead state at 1, 5, 10 and 20
  years within the horizon and at its end; the app’s results card
  chooses the dead states, any state or an outcome, and the years.
  Tables round the NNT up.
- **Why:** clinicians and committees read absolute effects; the trace
  already holds the risks.

### D264. Prices from the probabilistic analysis — Adopted

- **What:** `pex_price_curve(psa, parameter, prices, wtp, strategy)`:
  the PSA’s samples (`psa$params`) run again with the price at the base
  value and twice it (0 and 1 for a base of 0); each sample’s costs at
  any price are read on the line through the two (costs are linear in a
  price), checked first by the base case at four prices (QALYs
  unchanged; costs on the line between and beyond the two). The
  probability of being cost-effective is the share of samples where the
  strategy’s net benefit is the highest; the value-based price is the
  lowest of the prices at which its expected net benefit equals each
  other strategy’s whose costs rise more slowly with the price. Default
  prices 51 from 0 to the larger of twice the base price and 1.25 times
  the highest value-based price. The strategy defaults to the only one
  whose costs change with the price. Not for simulations (their PSA runs
  patients again).
- **Why:** pricing and negotiation questions are asked of every model;
  re-running at only two prices keeps it fast and exact for linear
  costs.

### D265. Headroom for early HTA — Adopted

- **What:** `pex_headroom(model, parameter, best, strategy, wtp)`: from
  the base case at the price’s base value and twice it (checked as in
  D264), the value-based price at each threshold; with `best`, the same
  with those parameters at their best values, the headroom (Cosh et
  al. 2007). Returns the QALYs gained as the model has it and at best.
  The prices, the line’s checks and the value-based price are shared
  with
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md)
  (`.pex_price_line()`, `.pex_priced_strategy()`, `.pex_vbp()`). The
  app’s card reads best values written as name = value.
- **Why:** early HTA asks whether a technology could ever be worth its
  likely price before evidence exists.

### D266. The value of implementation — Adopted

- **What:** `pex_implementation(x, shares, wtp, population)`: from a
  base case or a PSA’s mean costs and QALYs, at each threshold, the
  strategy best on average, its share now, the net benefit per person of
  it and of today’s mix (shares named by strategies, adding up to 1),
  their difference times the population (Fenwick, Claxton and Sculpher
  2008), and the EVPI times the population for a PSA. The app’s card
  reads the shares as name = share and uses the PSA once one has run.
- **Why:** a decision maker weighs acting on what is known against
  learning more; the two values side by side show which pays.

### D267. Health displaced by the budget impact — Adopted

- **What:** `pex_health_displaced(budget, k)`: for a base case’s budget
  impact, per year, the impact, the undiscounted QALYs gained
  (`outcomes$qaly_difference`), the QALYs displaced (impact / k) and the
  net health effect; k defaults to the model’s willingness to pay (the
  budget impact now carries it as an attribute), and the help names the
  NHS estimate of about 15,000 pounds (Claxton et al. 2015). The
  attribute `nice_test` gives the largest impact in years 1 to 3 and
  whether it is above 20 million, for GBP only. The report shows it at
  the willingness to pay; the app’s budget card has a panel with its
  own k. A PSA’s or scenarios’ budget impact is refused.
- **Why:** budget impact and opportunity cost are asked together by NICE
  and others; the numbers were all in the budget impact already.

### D268. An eligible population funnel and market uptake — Adopted

- **What:** `pex_eligible(population, fractions, years, growth)`:
  population times the product of the fractions, times (1 +
  growth)^(year - 1).
  `pex_uptake(years, peak, years_to_peak, shape, start)`: start +
  (peak - start) f(min(t / T, 1)), f the S-curve (1 - cos(pi x)) / 2, a
  straight line or 1. `pex_set_budget(uptake =, strategy =)`: the new
  mix is the current mix times 1 - uptake plus uptake of the strategy.
  The app’s dialog has a row for each that fills its boxes.
- **Why:** budget impact submissions start from an epidemiological
  funnel and an uptake assumption; typing every year’s numbers by hand
  was the only way.

### D269. Piecewise exponential curves and a test of proportional hazards — Adopted

- **What:** `surv_pwexp(time, cuts, rates)` and
  `tp_pwexp(time, cycle_length, cuts, rates)`: the cumulative hazard is
  the sum over intervals of rate times the time spent in them
  (`.pex_pwexp_cumhaz()`), with `cuts` and `rates` as
  [`c()`](https://rdrr.io/r/base/c.html), matrices of runs, like the
  splines’ arguments; the formula checker’s list of functions that take
  [`c()`](https://rdrr.io/r/base/c.html) became `.pex_vector_args`.
  `pex_fit_piecewise(data, time, event, name, cuts, group, unit, clock)`:
  each interval’s hazard is its events over its time at risk
  (`.pex_pw_split()`), a gamma distribution (shape events, rate time at
  risk) in the PSA, fixed at 0 without events; the curve is a
  `pex_survival_fit` (formulas in the data’s unit like the other fits).
  `pex_ph_test(data, time, event, group, cuts)`: Poisson regressions of
  the events with log time at risk as offset, interval plus group
  against interval times group; the deviance difference on (intervals -
  1)(groups - 1) df; the default intervals are the tertiles of the event
  times; each interval’s hazard ratio from its events and times at risk
  with a Wald interval.
- **Why:** a constant hazard between times is a common choice for trial
  data and needs no shape; the test justifies a hazard ratio or separate
  fits. survival’s cox.zph cannot be used on the website, which takes
  base R only.

### D270. A rollback view of a decision tree — Adopted

- **What:** `pex_tree_rollback(model, strategy)`: the base case’s tree
  engine (keep_cycles, now with each node’s own values) gives each
  node’s reach; the expected value at a node is the sum over it and the
  nodes after it of reach times own value, divided by its reach (the
  usual rollback, own value plus the branches’ probability-weighted
  values), the first node’s equal to the strategy’s results.
  `pex_diagram_svg(values = TRUE)` writes cost \| QALYs under each node
  (halo against the lines; wider and taller drawing). Page 3. Tree has a
  checkbox; the report has a table per strategy.
- **Why:** a tree’s expected values at its nodes are how trees are read
  and checked.

### D271. Where each input is used — Adopted

- **What:** `pex_input_map(model, input)`: every formula (calculations,
  transitions, curves, starting shares, state, entry and start values,
  node values, a simulation’s items and reactions) parsed, its symbols
  among the inputs; the calculations each input reaches transitively;
  for each input, the formulas that use it directly, then those that use
  a calculation it reaches (`via`, the first such calculation). The
  attribute `unused` lists inputs used nowhere. The app’s panel on 5.
  Parameters shows one input’s rows.
- **Why:** checking a model starts from where each number goes; an input
  that feeds nothing is often a mistake.

### D272. A report to choose among fitted survival curves — Adopted

- **What:** `pex_survival_report(fits, file, format, times, horizon)`:
  the fits’ statistics (with the AIC difference from the best), the
  three plots of
  [`plot.pex_survival_fits()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  (survival with the Kaplan-Meier curve, hazards with the data’s
  smoothed hazard, log cumulative hazards with each curve), and per
  curve and group the survival at `times` (years; the Kaplan-Meier
  estimate where the data reach them) and the mean, the trapezoid area
  under the curve to `horizon` years (marked restricted where 0.1% are
  alive then). HTML or Word through the report’s writer; the table is
  the attribute `table`. Page 6a has a Word download.
- **Why:** TSD 14 is the standard for curve choice in submissions; the
  parts existed separately.

### D273. Cost-effectiveness thresholds by country — Adopted

- **What:** `.pex_thresholds` and `pex_thresholds(country)`: country,
  body, case, currency, threshold, upper (for a range), note and source,
  checked in December 2026 by searches of the bodies’ documents: NICE
  25,000 to 35,000 GBP (the presets’ source); SMC NICE’s range;
  Zorginstituut Nederland 20,000, 50,000 and 80,000 EUR by proportional
  shortfall (Cost-effectiveness in practice, 2015); Ireland 45,000 EUR
  as used before the 2021 industry agreement, which names none; ICER
  100,000 to 150,000 USD; C2H 5 million JPY; Thailand 160,000 THB since
  2013; CONITEC 40,000 BRL (2022, one GDP per capita, up to three
  times); Poland three times GDP per capita with no value (set by
  Statistics Poland’s announcements, whose current value could not be
  confirmed). The app’s settings choose one to set the willingness to
  pay, with its note and source and a word when the currency differs.
- **Why:** a sourced threshold saves a search and avoids out-of-date
  numbers; unconfirmed values are left out rather than guessed.

### D274. Drug costs from dosing — Adopted

- **What:**
  `pex_drug_cost(dose, per, size_mean, size_sd, vial_mg, vial_price, sharing, intensity, per_cycle, admin_cost)`
  in new R/pex_cost_f.R: sizes as 200 quantiles of a normal distribution
  (cut at a tenth of the mean); each dose times intensity; without
  sharing, the cheapest vial combination per dose by trying every count
  of the larger sizes (`.pex_cheapest_vials()`, up to four sizes), the
  rest wasted; with sharing, the milligrams at the cheapest price per
  milligram; means over the patients. The app’s card computes the doses
  per cycle from the cycle length and the weeks between doses and adds
  or updates a fixed parameter.
- **Why:** most cancer models cost drugs by dose and vial; NICE prefers
  averaging over the distribution of patients’ sizes to the dose of the
  mean patient. Stopping rules stay in the formulas.

### D275. State costs from resource use and unit costs — Adopted

- **What:** `pex_set_resource_costs(model, resources, category)`: each
  row’s term quantity \* unit cost (each wrapped in brackets unless a
  name or number), joined by + per strategy and state; a strategy’s own
  rows replace the rows for all strategies in that state; the category’s
  state values for those states are replaced. Markov and partitioned
  survival models. The attribute `breakdown` keeps the rows’ terms. The
  app’s panel reads rows as state; item; quantity; unit cost (;
  strategy).
- **Why:** state costs are usually built from resource use; writing them
  as formulas keeps them checkable and lets the analyses vary each
  quantity and price, with no new section to maintain.

### D276. Price agreements and generic prices as rewritten formulas — Adopted

- **What:**
  `pex_set_price_terms(model, parameter, discount, free_first, free_after, refund, refund_years, generic_year, generic_drop, strategy)`
  adds a parameter for each term used (`<p>_discount`, `<p>_free_first`,
  `<p>_free_after`, `<p>_refund`, `<p>_refund_years`,
  `<p>_generic_drop`, `<p>_generic_year`) and replaces the symbol in
  state, entry and start values (and in calculations when every strategy
  is chosen) by
  `(p * (1 - p_discount) * ifelse(time < p_free_first, 0, 1) * ifelse(time < p_free_after, 1, 0) * ifelse(time < p_refund_years, 1 - p_refund, 1) * ifelse(time < p_generic_year, 1, 1 - p_generic_drop))`,
  the terms used only, with `.pex_rename_symbols()` so the rest of each
  formula keeps its layout. Time is the model’s time at the start of a
  cycle. A second call on the same parameter is refused (its terms are
  parameters to edit). Markov and partitioned survival models; a tree’s
  discount is written in its formula.
- **Why:** item 18 (managed entry agreements) and item 19 (generic
  prices) are both price factors over time; as parameters they enter the
  threshold, one-way and probabilistic analyses (“what discount makes it
  cost-effective”) and the report shows the formulas. Item 78 can hide
  the discount’s value.

### D277. Confidential values — Adopted

- **What:** a `confidential` column (TRUE/FALSE) in `parameters`, a
  check column in the grid. `pex_redact(model, public)` sets those
  values to `public[name]` or `NA`, clears SE, min, max and DSA range,
  makes the distribution fixed and drops their rows of sample sets.
  Links: always redacted. Saved files and R scripts: redacted when
  *Leave confidential values out of the saved file and the R script* is
  ticked (default off, since the file is also the user’s own save);
  otherwise a note on saving says the file holds them. Report and
  methods (`.pex_parameter_table()`): “Confidential” for the value,
  uncertainty and DSA range. Workbook: the inputs from
  [`pex_redact()`](https://pexeasy.ipen.page/reference/pex_redact.md)
  and no sample columns of them.
- **Why:** companies share models with confidential prices removed; a
  receiver of a redacted file sees the missing values in the checks.
  Results computed with the values can reveal them, which the help says:
  public results come from a model run with public values.

### D278. Payer and societal perspectives — Adopted

- **What:** `cost_categories$perspective` (`payer`, default; `societal`)
  and `settings$perspective` (`payer`, default; `societal`).
  `.pex_cat_weights()` gives each category’s weight (0 for a societal
  category under the payer’s perspective) and the cohort engine and the
  tree engine weight the totals with it: the total cost, each cycle’s
  cost, the values at the start, the costs by state, and a tree’s path
  and node costs; the costs by category keep every category.
  `pex_perspectives(results)` sums both totals from the costs by
  category with each ICER; `.pex_report_perspectives()` in the report
  after the outcomes; the results page’s card.
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  counts the payer’s categories unless named.
  [`pex_productivity_cost()`](https://pexeasy.ipen.page/reference/pex_productivity_cost.md):
  human capital or friction (min(days, friction period) x elasticity x
  cost per day), with no country’s values built in. Simulations count
  every category (gap L38).
- **Why:** the Netherlands and others ask for the societal perspective
  beside the payer’s; weighting the totals keeps both from one run and
  every analysis follows the chosen one, with existing models unchanged
  (all categories default to the payer’s).
- **Changed (11.205, L38):** a simulation’s cost outcomes have a
  `perspective` too (`outcomes$perspective`, payer by default): under
  the payer’s perspective the total costs of every run (base case, PSA,
  DSA, scenarios), each patient’s costs and each year’s costs leave out
  society’s outcomes, while the costs by outcome keep them all; the
  engine’s own totals are kept whenever every outcome counts, so
  existing models give the same numbers.
  [`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md),
  the report’s table and the results card cover simulations.

### D279. DALYs, without the GBD disability weights — Adopted

- **What:** `pex_add_dalys(model, weights, name, discount)` adds a
  natural outcome (unit per year, discounted at the effects’ rate unless
  `discount = FALSE`, better “fewer”) with state values: each living
  state’s weight (0 when not named) and 1 for dead states, so years of
  life lost are the years dead up to the end of the horizon (the
  time-dead approach; the help asks for a horizon at the reference life
  expectancy).
  [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  already gives the cost of each one avoided. Item 66: the GBD
  disability weights are not bundled: IHME’s Free-of-Charge
  Non-Commercial User Agreement bars making them available to commercial
  users, and PExEasy’s users include companies; the help and the app
  point to the GHDx and take the weights typed in.
- **Why:** WHO-CHOICE and many low- and middle-income settings use cost
  per DALY averted; the natural outcomes (D255) already count, discount
  and compare such measures.

### D280. Cost-benefit analysis and return on investment — Adopted

- **What:**
  `pex_cost_benefit(results, investment, value_per_qaly = 0, comparator, discounted = TRUE)`:
  investment = the extra costs of the named categories; savings = the
  comparator’s costs of the others minus the strategy’s; health value =
  value per QALY x extra QALYs; benefits = savings + health value; net
  benefit (equal to the INMB at that value), benefit-cost ratio and
  return on investment (benefits - investment) / investment when the
  investment is positive; payback year = the end of the first cycle when
  the cumulative benefits reach the cumulative investment, from the
  cycles by category and each cycle’s QALYs (`NA` for trees, which have
  no cycles, or never). The app’s card on the results page.
- **Why:** public health programmes are often judged by their return on
  investment and payback; the model already holds each category’s cost
  per cycle, so no new run is needed.

### D281. Utility norms of eight more countries — Adopted

- **What:** `.pex_norms_groups` and `.pex_norms_from`: Janssen et
  al. (2019, European Journal of Health Economics,
  <doi:10.1007/s10198-018-0955-5>) Table 6, the EQ-5D-3L index by age
  group (18-24 to 75 and over) with each country’s time trade-off value
  set, men and women together, for Argentina, Denmark, France, Germany,
  Italy, the Netherlands, Spain and the United States (Korea is left
  out: no value at 75 and over; the UK has its own sources). Each age
  takes its group’s value, younger ages the value at 18; `sex` must be
  “both” for them;
  [`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  uses them for both sexes. The app’s list of norms takes them from
  `.pex_norms_choices`. Read through PubMed Central (open access).
- **Why:** quality of life that falls with age and the QALY shortfall
  need norms outside the UK; a cross-country source with one method and
  each country’s own value set is the most consistent single source; the
  help notes that the surveys date from 2000 to 2005.

### D282. Severity rules of the Netherlands and Norway — Adopted

- **What:** `pex_severity_weights(agency)`: NICE’s weights; the
  Netherlands as weights 1, 2.5 and 4 from a proportional shortfall of
  0.1, 0.41 and 0.71 at 20,000 EUR (Zorginstituut Nederland 2015);
  Norway as weights 1, 1.4, 1.8, 2.2, 2.6 and 3 from an absolute
  shortfall of 0, 4, 8, 12, 16 and 20 at 275,000 NOK (Meld. St. 34
  (2015-2016), the Norwegian Medicines Agency; amounts confirmed in two
  published sources on 25 December 2026).
  `pex_severity(weights = <agency>)` uses the rule, defaults `wtp` to
  its threshold and warns when its currency is not the model’s. Each
  agency’s way of computing the shortfall (discounting, tables) is the
  user’s input through `general_qalys`. The app’s card *Severity rule*.
- **Why:** a threshold that rises with severity is a weight on QALYs at
  the lowest threshold, so the existing weighted ICER and INMB serve all
  three rules.

### D283. Groups of the distributional analysis for any country — Adopted

- **What:**
  `pex_dcea_groups(country, groups, mortality_ratio, utility_ratio, population, patients, opportunity_cost, age, utility, male_share)`:
  each age’s hazard -log(1 - q) of
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  times the group’s ratio, mid-year life years to age 100, times the
  utilities by age
  ([`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  or one number) times the group’s utility ratio, at most 1,
  undiscounted; patients’ and opportunity cost shares default to the
  population shares. The app’s distributional card has a panel that
  fills its groups box from it.
- **Why:** full tables of health by group (England’s IMD quintiles)
  exist for few countries, while mortality and utility ratios by income
  or deprivation are widely published; no data of uncertain licence is
  bundled.

### D284. Extended cost-effectiveness analysis — Adopted

- **What:**
  `pex_ecea(results, groups, strategy, comparator, threshold, income_sd, categories)`:
  groups give patients, mean yearly household income and the
  out-of-pocket shares under the comparator and the strategy; a
  patient’s yearly spending is the undiscounted cost of the chosen
  categories in the model’s first year (a tree’s whole cost) times the
  share; catastrophic when above `threshold` of income: all or none of a
  group, or with `income_sd` (as a share of the mean) the log-normal
  share of the group below spending / threshold; QALYs gained are the
  model’s per patient times the group’s patients; a total row. The
  results page’s card.
- **Why:** ECEA (Verguet et al. 2016) is the usual way to show financial
  risk protection in universal health coverage decisions; the model’s
  costs per year give the spending without a new run.

### D285. The distributional analysis over the PSA samples — Adopted

- **What:**
  `pex_dcea_psa(psa, groups, intervention, comparator, patients, threshold, aversion, kolm)`:
  each sample’s incremental cost and QALYs per patient (from the PSA’s
  matrices) shared among the groups as
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) does
  (patients’ shares of the QALYs, opportunity cost shares of cost /
  threshold), then `.pex_dcea_measures()` after; per sample the net
  health, Atkinson and Kolm welfare changes, the reduction in the slope
  index and the quadrant; the summary’s mean and 2.5% and 97.5%
  quantiles; the quadrants’ shares; a print method. Subgroup results per
  group are not repeated (one incremental result for every group, as
  without `use_subgroups`). The app shows it under the distributional
  card when the PSA is fresh.
- **Why:** decision makers ask how sure the equity gain is; the PSA’s
  samples give it without new runs.

### D286. Cause-deleted life tables — Adopted

- **What:** `.pex_delete_cause(age, q, share)`: each age’s hazard
  -log(1 - q) times 1 - share (one number, or a data frame of age and
  share, each share holding from its age), q = 1 - (1 - q)^(1 - share),
  a closing q of 1 kept; `cause_share` in
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  and
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md);
  the app’s box *Share of deaths from the condition* on the life table
  card.
- **Why:** general population mortality includes the deaths from the
  condition, which a model already counts in its own transitions;
  removing the cause’s share under proportional hazards is the usual
  correction.

### D287. Utilities from EQ-5D answers — Adopted

- **What:** `pex_eq5d(states, value_set)`: states as five-digit text or
  a five-column matrix; a value set is `levels` (3 or 5), a 5 x
  (levels - 1) matrix of decrements (MO, SC, UA, PD, AD by level from
  2), a `constant` off any state but 11111 and a `worst` term off any
  state with a dimension at the worst level. Built in:
  `.pex_eq5d_sets$uk_3l`, Dolan (1997) (constant 0.081, N3 0.269;
  checked: 33333 = -0.594, 11112 = 0.848), and `england_5l`, Devlin et
  al. (2018) Table 2 (CC BY 4.0; read from PubMed Central PMC6680214;
  checked: 55555 = -0.285, 23245 = 0.247, 11112 = 0.922, 21111 = 0.942).
  Other countries’ additive sets are given as lists (most EQ-5D-5L value
  sets are additive). The 5L-3L mapping is not included (gap L39). The
  parameters page’s panel values typed states.
- **Why:** utilities usually come from EQ-5D answers; an additive
  evaluator covers most published value sets, and bundling only verified
  coefficients avoids wrong values.

### D288. A decision tree followed by a Markov model — Adopted

- **What:** `pex_join_tree(tree, model, ends)`: same strategies; every
  end node mapped to a state; the tree’s parameters, calculations and
  tables join the model’s (a name in both must have the same row, else
  refused); each node’s reach probability is the product of the
  probabilities from the root (a complement C or \# resolved to 1 minus
  its siblings), blank-strategy rows applying where a strategy has none;
  each strategy’s `initial_shares` for a state = the sum of its end
  nodes’ reach probabilities; `start_values` for each cost category and
  QALYs = the sum over nodes of reach x value, set in every starting
  state (so the total over the starting shares is the tree’s expected
  value), added to existing ones. The tree’s categories join the
  model’s; its life years are not carried over; no discounting within
  the tree. The states page’s panel *Start from a decision tree* reads a
  tree’s JSON and prefills the end nodes.
- **Why:** acute-phase trees before long-term Markov models are common;
  formulas instead of copied numbers keep the tree’s uncertainty in the
  DSA and PSA.

### D289. A cohort with a mix of ages and sexes — Adopted

- **What:**
  `pex_cohort_mix(model, ages, weights, age, male_share, sex, horizon_to)`
  builds
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)’s
  table: the age parameter per age; with `male_share` and a sex
  parameter, men (1) and women (0) at each age weighted by the share;
  with `horizon_to`, a `time_horizon` column of horizon_to - age; zero
  weights dropped. The pooled result is D87’s population. The subgroups
  page’s panel *A cohort with a mix of ages and sexes*.
- **Why:** when risks or utilities depend on age, running the mean age
  is biased; subgroups weighted by the age mix give the right average,
  and subgroups already run, pool and report.

### D290. Diagnostic test strategies — Adopted

- **What:**
  `pex_diagnostic_tree(tests, strategies, prevalence, rule, outcomes)`:
  a fixed tree Tested -\> Condition (prev) / No condition -\> True
  positive / False negative and False positive / True negative; per
  strategy, P(positive \| condition) and P(positive \| no condition)
  under conditional independence (rule all: products of sensitivities
  and of 1 - specificities, later tests only after positives; rule any:
  1 - products of misses and of specificities, later tests only after
  negatives); the expected test cost at the root (each later test times
  the share reaching it); results’ costs and QALYs at the end nodes.
  Parameters prev, sens\_, spec\_, c_test\_, c_tp… and q_tp…; categories
  testing and consequences. No testing makes everyone negative.
  Screening every few years in a Markov model is a detection probability
  that applies in screening years (documented with a formula). The start
  page’s dialog `.pex_diagnostic_dialog()`,
  `.pex_diagnostic_from_dialog()`.
- **Why:** test-and-treat decisions are common and tedious to draw by
  hand; as a tree of formulas they work with every analysis and with
  [`pex_join_tree()`](https://pexeasy.ipen.page/reference/pex_join_tree.md)
  for what follows.

### D291. Cycles that change length: short cycles with yearly results — Adopted

- **What:** item 4 is met by short cycles throughout, which the
  vectorised engine runs in thousands, and `pex_by_year(results)`, which
  sums each strategy’s per-cycle costs, QALYs and life years (with and
  without discounting) by the year in which each cycle starts and takes
  the trace after each year’s last cycle; the app’s table *Results by
  cycle* has *Add up by year*. Cycles of different lengths in one run
  are not built: the cycle length enters the engine in about 25 places
  (time, discounting, corrections, rates, tunnels, floors, utility
  norms, budget years), and changing them all without a full testing
  pass risks the core results; gap L40.
- **Why:** the user value (early detail, yearly reporting) comes from
  short cycles at a modest run time; a variable-cycle engine is better
  built after the testing pass.

### D292. A Markov model run person by person — Adopted

- **What:** new R/pex_microsim_f.R: `pex_microsim(model, n, seed)`
  reuses `.pex_prepare()`‘s compiled cells (`st$cells`, `st$sv`,
  `st$ev`, `st$bv`) with each person as one entry of the formulas’
  vectors: per cycle the calculations in order, the transitions of each
  person’s state (complements as 1 minus the rest), a draw of the next
  state, values with the start, end or trapezoid weights of the start
  and end states, entry values on arriving, values at the start, the
  model’s discount factors and category weights; `cycle_in_state` and
  `time_in_state` are each person’s own, untruncated. Starting states
  are drawn from the cohort’s starting shares. Refused: rates, Simpson’s
  rule, the general population’s floor and utility norms. The seed is
  local (the session’s random numbers are restored). Counts of past
  events as formula variables are not added (gap L41). The results
  page’s card *Person by person (microsimulation)*.
- **Why:** person-level time in state without tunnel states; agreement
  with the cohort within Monte Carlo error is the built-in check.
- **Not added (11.206, L41):** counts of past events as formula
  variables. A cohort cannot hold them, so a model using them would be
  refused by the base case, the DSA, the PSA and every other analysis,
  which run the cohort; models whose risks depend on past events are
  patient-level simulations (`type = "des"`), whose items count events
  (the example `exacerbations`).
  [`pex_microsim()`](https://pexeasy.ipen.page/reference/pex_microsim.md)
  stays a check of a Markov model’s time in state.

### D293. A state-transition check of a partitioned survival model — Adopted

- **What:**
  `pex_psm_to_stm(data, arm, pfs_time, pfs_event, os_time, os_event, distribution, unit, cycle_length, n_cycles)`:
  progression = a PFS event that is not a death at the same time; death
  before progression = a PFS event at the time of death; death after
  progression on the time from progression (clock time_in_state, a
  semi-Markov model); each fitted by
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  with the arm as group (no death before progression: probability 0);
  transitions out of progression-free as
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  of the two cause-specific probabilities, complements C, utility 1 in
  alive states, no discounting, fits added with
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
  the fits kept as an attribute. `pex_compare_psm(psm, stm)`:
  undiscounted life years by alive state (matched by order) and in all,
  per shared strategy, with differences. Page 6a’s panel uses the file’s
  columns and the group column, compares with the current model when it
  is a PSM, and saves the check model.
- **Why:** TSD 19 asks for a state-transition comparison because a PSM’s
  curves are not linked structurally; fitting the three moves from the
  same data is the standard check.

### D294. Which inputs drive the uncertainty — Adopted

- **What:** `pex_psa_drivers(psa, strategy, comparator, outcome, wtp)`:
  y = the incremental INMB at the threshold (or cost or QALYs); the
  parameters that vary, standardized; one least-squares fit (`lm.fit`)
  for the standardized coefficients and the total R squared; each
  parameter’s squared correlation with y; each one’s partial R squared
  as the full R squared minus that without it; sorted by the
  coefficient’s size. Needs more samples than parameters. The PSA page’s
  panel shows the ten largest.
- **Why:** a linear metamodel of the PSA is the usual way to show which
  inputs matter, beside the EVPPI’s value of each.

### D295. The value of information of each scenario and subgroup — Adopted

- **What:** `pex_voi_by(x, wtp, parameters, population)`: for each run
  of a scenario or subgroup PSA,
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) and,
  with `parameters`,
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)’s
  values as columns. The app’s tables `psa_all_voi` and `psa_sub_voi`
  (EVPI for the VOI population) under the PSA of every scenario and of
  every subgroup.
- **Why:** research may matter more in some settings or groups; the PSAs
  of every scenario and subgroup already hold the samples.

### D296. The value of a trial with a survival endpoint — Adopted

- **What:** two designs of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md).
  `"survival"`: one parameter, a yearly event rate lambda; n people
  followed for `followup` years; statistic log(lambda) + qnorm(u) /
  sqrt(d), d = n (1 - exp(-lambda f)) expected events.
  `"trial_survival"`: one parameter, a hazard ratio; two groups of n
  people followed for `followup` years, the comparator’s yearly rate
  `rate` (a number); statistic log(hr) + sqrt(1/d0 + 1/d1) qnorm(u). The
  large-sample distribution of the exponential model’s estimates, with
  administrative censoring at the follow-up and no other losses; one
  uniform per sample, the same for every size, as for the other designs.
  `.pex_evsi_arms` gives a design’s groups of people (2 for the trial,
  which informs one parameter); `.pex_evsi_followup_designs`; the ENBS
  keeps `rate`; report, methods and the app’s card (follow-up,
  comparator’s rate) name them.
- **Why:** the value of a new trial with a time-to-event endpoint is the
  commonest EVSI question in HTA; the normal approximation of the log
  hazard ratio is the standard one (Schoenfeld) and needs no simulation
  of patients. A rate that varies in the PSA, a Weibull shape or dropout
  are not modeled (gap).

### D297. Structural uncertainty: scenarios averaged inside the PSA — Adopted

- **What:** `pex_structural_psa(x, weights, wtp, seed)` on a
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  result: weights named by runs (default equal), scaled to 1, at least
  two above 0; each structure gets floor(w n) samples plus the largest
  remainders, in an order drawn with the seed (session’s random state
  restored); every per-sample field (matrices, arrays, data frames with
  n rows: params, costs, QALYs, life years, yearly costs, natural
  outcomes) is taken from the drawn structure’s row; field `structure`;
  attributes `structures` and `structure_value` = sum_s w_s max_j
  NB_sj - max_j sum_s w_s NB_sj from all the runs’ samples (exact, no
  regression). The app’s panel under Every scenario: lines
  `name = weight`.
- **Why:** Bojke et al. (2009)’s parameter approach: the structure as an
  uncertain parameter; the runs share the parameter draws, so mixing
  rows is a valid draw from the mixture; stratified shares lower the
  noise of the mixture’s means.

### D298. IMIS and MCMC for Bayesian calibration — Adopted

- **What:** `.pex_calibrate_sir(..., method)` for SIR, IMIS and MCMC,
  sharing the chunked evaluation (`evaluate()`: shares and
  log-likelihoods, -Inf outside the bounds or where the model cannot
  run) and the result. Priors’ joint density: `.pex_log_density()` per
  parameter (as `.pex_quantile()` draws: normal, beta and gamma by mean
  and SE, lognormal, uniform, triangular, PERT, truncated normal) plus,
  for correlated calibrated parameters, the Gaussian copula’s log
  density with the sub-matrix of `.pex_correlation_matrix()`
  (`.pex_cdf()`). IMIS: n_sim prior samples, then up to `rounds` (20)
  rounds of `n_round` (n_sim/10, at least 100) draws from N(best sample,
  weighted covariance of its n_round nearest by the prior’s Mahalanobis
  distance, weights w + 1/N); weights L x prior / mixture density; stop
  when sum(1 - (1 - w)^n_post) \>= (1 - 1/e) n_post. MCMC: `chains` (10)
  chains side by side (one engine call per step), n_sim runs in all
  (20,000), starts drawn from 50 x chains prior samples by likelihood,
  proposals N(0, 2.38^2/d S), S the prior covariance then the burn-in
  states’ every 50 steps from step 100, burn-in = half, posterior
  thinned evenly, R-hat and acceptance (warnings above 1.1 or below 5%).
  Results keep `sir` (ess, unique, infeasible, IMIS rounds) or `mcmc`
  (acceptance, rhat, steps, burn). `.pex_bayes_methods` replaces every
  SIR test; print, sentence, methods text and references (Raftery and
  Bao 2010, Haario et al. 2001), app choices.
- **Why:** SIR wastes runs when the posterior is narrow; IMIS is the
  method of Menzies et al.’s tutorial; MCMC is the standard alternative.
  THR with targets 10 times tighter: SIR 20,000 runs give ESS 152, IMIS
  2,900 runs give ESS 746 and the same posterior.

### D299. Sobol points for the PSA — Adopted

- **What:** `sampling = "sobol"` in `.pex_psa_uniforms()`:
  `.pex_sobol(n, k)`, Sobol points in natural order (point i: the
  exclusive-or of the direction numbers of the bits of i - 1), 31-bit
  integers (`bitwXor`, `bitwShiftL`), dimension 1 van der Corput,
  dimensions 2 to 500 from Joe and Kuo’s new-joe-kuo-6.21201 (degree,
  polynomial, initial m; the recurrence of their sobol.cc), each
  dimension XORed with a random 31-bit shift (k uniforms after the
  seed), coordinates (x + 0.5) / 2^31. More than 500 uncertain
  parameters: an error that names Latin hypercube sampling. The copula
  and Dirichlet steps follow as for the other samplers;
  `.pex_psa_draws()` still skips n x k numbers (more than the k drawn).
  Data: inst/COPYRIGHTS with the BSD-3 licence; fetched rows validated
  (integers, order, m odd and below 2^i).
- **Why:** randomized quasi-Monte Carlo makes the PSA’s means converge
  faster than random or Latin hypercube samples, in two-dimensional
  projections too; the random shift keeps them unbiased with a seed.
  Check: the unshifted first 8 points equal Joe and Kuo’s published
  ones.

### D300. Survival fits with patient characteristics — Adopted

- **What:** `pex_fit_survival(..., covariates, at)`:
  `.pex_covariate_design()` makes a column for each numeric covariate
  and each value but the first of other columns (0/1), centred for the
  fit; their coefficients follow the groups’ on the location parameter
  (gamma0 for splines), so the start values carry them (0 at first;
  source fits’ coefficients transformed as the groups’); after the fit,
  the location intercept goes back to raw columns (theta = A theta_c,
  cov = A cov_c A’); the curves’ formulas (one per group) take `at`
  (default the means, a value column’s shares) through the patterns’
  design; cure fits name them `<location>(<covariate>)` in
  flexsurvcure’s order; the fit keeps `covariates` and `at`. The app’s
  multi-select `fit_covariates` (saved as the new input kind `multi`).
- **Why:** adjusted curves are standard with patient-level data (TSD
  14); the formula at the average covariates is the usual
  simplification. Not built: standardized curves over the patients from
  pex_fit_survival() (as D219’s for flexsurv fits; continuous covariates
  make one pattern per patient), and the simulation builder’s use of the
  coefficients with each patient’s values (gap L42).

### D301. Long-term data and expert opinion in the extrapolation — Adopted

- **What:** (1) `pex_fit_survival(..., external)`: rows of `time`,
  `survival`, `se` and an optional `group` (blank: every group), checked
  by `.pex_external_survival()`; each parametric and cure fit adds 0.5
  sum(((S(t) - s) / se)^2) to its negative log-likelihood, S(t) from the
  distribution’s own log-survival (`.pex_mle_logfs`) at the group’s
  parameters and the covariates’ values `at`, a cure fit’s from its cure
  fraction (mixture or non-mixture); the reported log-likelihood adds
  the term back, so it and the AIC are the data’s at the constrained
  estimates; the covariance includes the term’s curvature; splines with
  `external` are refused. Page 6a: `fit_external` (lines
  `time, survival, SE[, group]`, `.pex_parse_external()`). (2) Exported
  formula helpers `surv_blend(s1, s2, time, from, to, shape1, shape2)` =
  s1^(1 - w) s2^w and
  [`blend_weight()`](https://pexeasy.ipen.page/reference/surv_blend.md)
  = pbeta((time - from) / (to - from), shape1, shape2) clamped to 0 and
  1, in the sandbox and the app’s formula help.
- **Why:** NICE TSD 14 and 21 ask for external data and clinical opinion
  to support extrapolations; a normal term per time is the simplest way
  to fit a registry estimate or an elicited range, and blending (Che,
  Green and Baio 2023) hands a trial’s curve over to long-term data
  without a hazard jump.

### D302. Relative survival fits, with cure — Adopted

- **What:** `pex_fit_survival(..., background)`: the column’s hazards
  (numbers of at least 0, per unit of the data’s times) at the events;
  the distributions’ log survival is computed at every time and
  `.pex_relative_loglik()` gives the log-likelihood sum over events of
  log(h_b S + f) plus sum over censored of log S, with S and f a cure
  model’s own (mixture or non-mixture), as flexsurv’s and flexsurvcure’s
  `bhazard`; each curve gets `curve$relative = TRUE` (its print says to
  combine it with the population’s survival); splines with `background`
  are refused. Page 6a: `fit_background`. Also fixed here: since D300
  the likelihood’s local list `p` hid the covariate count `p`, so every
  cure fit stopped (`k + n_coef + p`); the count is now `n_cov`.
- **Why:** relative survival (Lambert et al. 2007) separates the
  disease’s excess hazard from background mortality, the usual way to
  model cure and long-term survival in cancer; flexsurv fits could be
  read before, now they can be made in the app. Not built: combining a
  relative curve with the model’s life table automatically (gap L43).

### D303. Curve uncertainty by resampling patients — Adopted

- **What:**
  `pex_bootstrap_fit(data, time, event, name, distribution, group, n_boot = 500, seed, progress, ...)`:
  the curve fitted to the data by
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  (with `...`: unit, clock, cure, covariates, background, external),
  then `n_boot` resamples of the patients with replacement within each
  group (sizes kept), each refitted; resamples whose fit fails or does
  not converge are left out (a warning above 5%); the result: `curve`,
  `samples` (the parameters’ natural values, a row per resample),
  `failed`, and `table` (estimate, normal SE and bootstrap SD on the
  estimation scale, log for lognormal parameters, and percentiles).
  Seeded, the session’s random numbers restored. Page 6a: `boot_n`,
  `boot_run` (the last fit’s arguments kept in `fit_args`),
  `boot_result`, `boot_use`
  ([`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  then `pex_set_samples(..., "Bootstrap <name>")`).
- **Why:** NICE TSD 14 lists the bootstrap beside the normal
  approximation; with small samples or cure fractions near a bound the
  joint distribution of the parameters is not normal, and sets of
  samples (D127) already let the PSA draw parameters together.

### D304. Adjustment for treatment switching (RPSFTM) — Adopted

- **What:**
  `pex_rpsftm(data, time, event, arm, experimental, treated_time, censor_time, interval)`:
  U = T_off + exp(psi) T_on; with `censor_time`, recensoring at min(C, C
  exp(psi)) (U above it censored there); psi where the log-rank
  statistic of U between the randomized arms crosses 0, its 95% interval
  where it crosses -1.96 and 1.96, each found on a grid of 601 points
  over `interval` (default -3 to 3) and refined by 40 bisections; the
  base-R `.pex_logrank_z()` (at-risk counts by
  [`findInterval()`](https://rdrr.io/r/base/findInterval.html), ties’
  hypergeometric variance); the result: psi, acceleration factor,
  interval (NA outside the range), switchers and the data with
  `adjusted_time`/`adjusted_event` (control: counterfactual,
  experimental: observed). Page 6a: `sw_*` selects, `sw_run`, `sw_use`
  (adds the columns and selects them as time and event).
- **Why:** switching biases a trial’s overall survival comparison; NICE
  DSU TSD 16 (Latimer and Abrams 2014) names RPSFTM, IPCW and two-stage
  estimation, and RPSFTM is the one most used in appraisals. Not built:
  IPCW and two-stage estimation, and the bootstrap of the adjusted
  hazard ratio (gap L44).

### D305. Patient histories and the spread of outcomes per patient — Adopted

- **What:** `.pex_des_patients()` keeps `histories`
  (`.pex_des_histories()`: strategy, patient, event, time of each event
  of patients 1 to 50 of each strategy, from WARDEN’s patient-level
  data), passed by `.pex_des_results()`.
  `pex_plot_histories(results, strategy, n = 20)`: lines from 0 to each
  patient’s last event, a mark per event (palette colours and shapes by
  event), legend, the pointer’s readout naming patient, event and time.
  `pex_patient_spread(x, probs, discounted)`: mean, SD and percentiles
  of each patient’s cost, QALYs and life years by strategy, from a
  simulation’s `patients` or a microsimulation’s `people`. App:
  `res_des_spread`, `res_hist_strategy`, `res_des_histories`.
- **Why:** a timeline of single patients is the quickest check that
  events happen in a sensible order and the easiest way to explain a
  simulation; the spread between patients is what a patient-level model
  adds over a cohort’s means. Fifty patients per strategy keep the
  results small.

### D306. Plot colors — Adopted

- **What:** the plots, the distribution calculator and the tree diagram
  read `.pex_palette()` (the option `pexeasy.palette`, default
  `.pex_pal`) in place of the constant; `.pex_palettes`: default,
  colorblind (#0072B2, \#E69F00, \#009E73, \#D55E00, \#CC79A7,
  \#56B4E9), grey (four shades, so that series past four change line
  type); `pex_plot_style(palette)` sets the option and returns the old
  palette. App: `plot_palette` on Settings; `.pex_readout_plot()` sets
  the option around each drawing and download only, as R’s options are
  shared by the sessions of one process.
- **Why:** item 48 asked for restyled plots; colors are the part that
  needs code (strategy names come from the model’s strategies, which can
  be renamed). The color-blind palette passes the dataviz checks
  (lightness band, chroma floor, adjacent CVD separation 9.6,
  normal-vision floor 16.4); its orange and sky blue are below 3:1
  contrast on white, which the readout line under each plot and the
  report’s tables relieve; Okabe and Ito’s black and yellow failed the
  checks. Not built: titles and axis ranges per plot (gap L45).

### D307. Named versions with results side by side — Adopted

- **What:** `pex_compare_versions(old, new, labels, wtp)`: models (run)
  or results; for each strategy of either, cost, QALYs and NMB at the
  new version’s threshold in each version and the change. App (Changes
  card): `ver_name`/`ver_save` keep `full_model()` under a name in the
  session (`versions`), `ver_pick`, `ver_compare` (the version becomes
  the changes’ reference, and `ver_results` shows both results),
  `ver_restore` (`set_model()`, so Undo returns).
- **Why:** comparing an analysis before and after a change of inputs is
  routine (a committee’s request, a corrected value); the changes
  listing already existed (D80), the results beside it were missing.
  Versions live in the session only; a saved file keeps one version
  (save each to keep them).

### D308. Formula help while typing — Adopted

- **What:** `.pex_formula_probe(model, text, curve)` (R/pex_expr_f.R):
  `.pex_parse()` and `.pex_check_ast()` with the compiler’s names (no
  time variables in trees; a simulation’s formulas only parsed), then
  the value in an environment like the engine’s base case (parameters at
  their values with unit scales, cycle 1, time 0, tables, calculations
  in order; a name without a value says so). `.pex_formula_functions()`:
  names suggested after the model’s. App: input `pex_formula_probe`
  {text, section, nonce} answered by the message `pex-formula-probe`;
  `pex-formula-names` on each change of the names. pex-grid.js: formula
  cells send their text 250 ms after a change; one box under the focused
  cell (`#pex-formula-hint`, role status, the cells’ aria-describedby)
  with the value or the mistake and up to eight names that start with
  the word before the cursor (a mousedown puts one in, keeping the
  focus); a mistake adds `pex-formula-bad` (wavy underline) and
  aria-invalid.
- **Why:** item 55; R’s own checks give the messages, so the box and 8.
  Check never disagree. Not built: keyboard selection of a suggestion
  (Tab and Enter keep the grid’s meaning).

### D309. The “i” buttons with referenced definitions — Adopted

- **What:** `.pex_term_sources` (17 sources: citation and link; the
  articles checked in PubMed, D309’s list in progress 11.177),
  `.pex_glossary_sources` (each glossary term’s source; the complement C
  has none, as PExEasy’s own notation), `.pex_term_source()` (a line
  under each glossary definition), `.pex_term(label, term)` (the label
  and a
  [`bslib::popover()`](https://rstudio.github.io/bslib/reference/popover.html)
  “i” button with the definition and source). Buttons on Cycle length,
  Time horizon, Within-cycle correction, Discount rate for costs,
  Willingness to pay, the PSA’s Number of samples, Value of information
  and Value of information by parameter. The language layer translates
  text nodes one by one, so labels with a button still translate.
- **Why:** item 73; sources a reviewer recognizes (ISPOR-SMDM task
  forces, the Second Panel, Drummond et al.) rather than many. Not
  built: buttons on every label (more can be added with `.pex_term()`).

### D310. Exercises for courses (teaching mode) — Adopted

- **What:** R/pex_exercise_f.R. Checks are declared, of six kinds
  (`setting`, `has`, `count`, `parameter`, `runs`, `answer`); answers
  are cost, QALYs, life years, ICER or INMB of a strategy (the last two
  against the comparator), within a relative tolerance (1% by default);
  a wrong answer never shows the result. Built in: discounting and the
  ICER (HIV), counting within a cycle (HIV), a three-state model of
  one’s own. Files: JSON read as models are (UTF-8, depth limit,
  `parse_json()`), at most 1 MB and 100 steps, every field checked
  (`.pex_exercise_valid()`). App: card on 1. Start (`ex_pick`,
  `ex_start`, `ex_file`, the step, an answer box for answer steps,
  `ex_check`, feedback and Next step); starting replaces the model with
  the exercise’s example.
- **Why:** item 62; declared checks keep teachers’ files safe on the
  website and in R alike. Not built: a teacher’s view of students’
  progress (nothing leaves the browser).

### D311. Dark mode and a phone and tablet layout — Adopted

- **What:** `bslib::input_dark_mode(id = "dark_mode", mode = "light")`
  in the navbar (it starts light, whatever the system’s choice, until
  the switch is used); pex.css: the app’s own colors under
  `[data-bs-theme="dark"]` through Bootstrap’s variables, plots (PNG),
  diagrams (SVG) and the digitizer’s view on white; under 768 px wide,
  tables and grids scroll sideways, the formula box fits the screen,
  smaller card padding and history buttons (the navbar folds and columns
  stack by Bootstrap and bslib).
- **Why:** item 60. Plots stay white because the palettes were checked
  on white and the downloads are white; a dark plot theme would be a
  second set of colors to check.
- **Also:** the D307 commit named its list of kept versions `versions`,
  the name of the grids’ row versions (D119) in the same server
  function, so every grid update failed from that commit until this one
  (found by this batch’s browser walk); the list is now `kept_versions`.

### D312. The model drawn with the mouse — Adopted

- **What:** `pex_diagram_svg(..., interactive = TRUE)` (Markov only):
  `<g class="pex-node" data-state>` around each state,
  `<g class="pex-edge" data-from data-to>` around each arrow with a
  14-pixel invisible stroke (`.hit`) under it, and a mark for the state
  an arrow starts from (`.pex-from`). pex-app.js sends clicks on
  `#diagram svg` as `diagram_click` {kind, from, to, state}; the server:
  an arrow opens a dialog with its formula (checked by
  `.pex_formula_probe()` before it is kept; Remove sets 0; optionally
  every strategy), a state then another opens the new arrow’s dialog
  (the first is marked through `pex-diagram-from`; the same state twice
  cancels), *Add a state* asks a name and whether it is death. Edits go
  through `set_model()` (so Undo works): `.pex_set_transition()` (adds
  the row where there is none) and `.pex_add_state()` (the states grid’s
  own path).
- **Why:** item 54 at its contained size: drawing on the diagram is the
  way into the model for those who think in pictures; positions stay
  automatic (the layout in rows), so a drawn model needs no saved
  coordinates. Not built: dragging states, keyboard access to the
  diagram (the grids are the keyboard path), partitioned survival models
  (their arrows are curves).

### D313. QALYs from repeated utility measurements — Adopted

- **What:** `pex_qaly_auc(data, id, time, utility, group, discount)`:
  per patient, trapezoids between the measurements, from the first to
  the last (deaths as a row with utility 0 at the time of death),
  utilities discounted before the area where `discount` \> 0; by group,
  `.pex_adjusted_means()`: means and differences from the first group by
  least squares, plain and with the baseline (centered), with standard
  errors (Manca, Hawkins and Sculpher 2005, doi 10.1002/hec.944, checked
  in PubMed).
- **Why:** item 69; baseline utility is part of the area and seldom
  balanced between arms, so the adjusted difference is the one to
  report. Not built: imputation of missing visits (multiple imputation
  is the analyst’s step before this).

### D314. Cost-effectiveness alongside a trial — Adopted

- **What:**
  `pex_trial_cea(data, group, cost, qaly, baseline, comparator, n_boot, seed, wtp, currency)`:
  arm means of costs and of QALYs (with `baseline`: least squares on the
  arm and the centered baseline, so each arm’s mean is at the sample’s
  mean baseline, Manca et al. 2005); a non-parametric bootstrap of
  patients within arms (Briggs, Wonderling and Mooney 1997) gives the
  increments’ 95% percentile intervals and, through
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md), a PSA
  made elsewhere of the arms’ means, for the CEAC, the plane, the EVPI
  and the app’s PSA-from-files tools.
- **Why:** item 68 (Ramsey et al. 2015, the ISPOR task force on CEA
  alongside trials). Costs are not adjusted (a baseline cost column can
  be added later); missing data and censored costs are the analyst’s
  steps before this.

### D315. League tables and expansion paths under a budget — Adopted

- **What:**
  `pex_league_table(data, intervention, cost, effect, group, budget)`:
  from doing nothing, each step takes, over all groups, the open option
  with the lowest (cost - current cost of its group) / (effect - current
  effect), ties to the larger gain; an option no better than its group’s
  current choice closes; programs of different groups add up. Output:
  steps with `replaces`, increments, ICER, cumulative cost and effect,
  `within_budget` (up to the first step past the budget); attributes
  `left_out` and `chosen` (each group’s last choice within the budget).
  App: `.pex_priority_panel()` and `.pex_priority_server()`
  (R/pex_app_priority_f.R), tables typed or pasted
  (`.pex_read_table_text()`: commas, tabs or semicolons, names first,
  numbers in decimal notation only).
- **Why:** item 70 (Hutubessy, Chisholm and Tan-Torres Edejer 2003, doi
  10.1186/1478-7547-1-8, checked in PubMed). The greedy path is the
  standard expansion path; a budget that falls inside a step is not
  filled by a cheaper later program (knapsack optimization is not done),
  which the note says.

### D316. Multi-criteria decision analysis — Adopted

- **What:** `pex_mcda(performance, weights, direction, worst, best)`:
  values 0 (worst) to 100 (best) by linear value functions (defaults:
  the options’ worst and best; a criterion with no spread scores 0),
  weights scaled to add up to 1, the weighted total and rank; for each
  criterion, the weight’s range (grid of 0.01, the others keeping their
  proportions) over which the best option stays best. App: the same
  panel as D315.
- **Why:** item 25, the simplest MCDA of the ISPOR task force’s report
  (Thokala et al. 2016). Not built: other value functions (piecewise,
  elicited), swing weighting or pairwise comparisons (the weights are
  given).

### D317. Unit costs from a table, without shipped national lists — Adopted

- **What:** `pex_unit_costs(table, to_year, to_country, measure)`
  (R/pex_prices_f.R): a data frame or CSV with `item`, `cost`, `year`,
  `country` (and optional `unit`, `source`, `license`); each row
  inflated with
  [`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  in its own country, or with `to_country` converted by
  [`pex_convert_currency()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  (PPP); `value` and `note` added.
  `pex_add_unit_costs(model, table, to_year, items, names, ...)`: a
  parameter per item (names `c_<item>` by default), the description with
  the unit, the source with the table’s source, the conversion and the
  license.
- **Why:** item 67 asked for unit costs by country and named its own
  catch: licenses and yearly updates. Shipping numbers without checked
  licenses and a yearly update process would put stale or unlicensed
  figures into models, so the mechanism ships and the lists wait (gap
  L46).

### D318. Item 45: what the builder leaves to the simulation’s pages — Adopted

- **What:** treatment sequences already have the start page’s dialog
  (D230). Characteristics that people gain during a simulation, and
  shared resources with queues, stay on the simulation’s own pages
  (items set by reactions; resources, D90), which already make them; the
  builder’s step 3 now says so. Gap L47.
- **Why:** in the builder a gained characteristic changes the person’s
  hazard ratios mid-state, so every pending move must be re-drawn. That
  is exact by memorylessness only for constant rates; the builder’s
  first-year rates (D165), effect durations (D167) and fading (11.31)
  would each need their own re-draw, and the re-scheduling must keep
  other states’ events. Built with minimal checks in a tool for
  newcomers, an error there would be silent, so the call is to keep the
  builder to the common case until that design is done (practical and
  robust, to revisit).

### D319. The Philips and AdViSHE checklists — Adopted

- **What:** R/pex_checklists_f.R:
  [`pex_philips()`](https://pexeasy.ipen.page/reference/pex_philips.md)
  (S1-S9, D1, D2a-c, D3, D4a-d, C1, C2; Philips et al. 2006, doi
  10.2165/00019053-200624040-00006) and
  [`pex_advishe()`](https://pexeasy.ipen.page/reference/pex_philips.md)
  (A1-A2, B1-B2, C1-C4, D1-D4, E1; Vemer et al. 2016, doi
  10.1007/s40273-015-0327-2), both from `.pex_checklist_facts()` and of
  class `pex_quality_checklist` (columns as
  [`pex_cheers()`](https://pexeasy.ipen.page/reference/pex_cheers.md)).
  The items’ names are short paraphrases: AdViSHE’s wording is in the
  article’s Fig. 4, which PMC’s text does not carry (a subagent read
  PMC4796331: 13 questions; the conceptual model, input data,
  implemented software, outcomes, and a last part for other techniques).
  App: the CHEERS card is now *Checklists*, with `chk_which`.
- **Why:** item 53. Validation questions point to what PExEasy already
  does (pex_verify()’s extreme-value and trace checks, observed values
  and calibration targets, the engine’s cross-checks), so the answers
  are factual where the model can give them.

### D320. A summary in plain words — Adopted

- **What:** R/pex_lay_f.R:
  `pex_lay_summary(model, results, psa, file, format)` from
  `.pex_lay_blocks()` (the report’s blocks, so Markdown, HTML and Word
  as
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)):
  life years and QALYs undiscounted, told in months below a year
  (`.pex_lay_time()`), the QALYs as time in full health; costs
  undiscounted per person; good value judged on the discounted ICER
  against the willingness to pay, as in the report; with a PSA, how
  often each strategy was best at that price (those ever best, most
  often first); amounts with the currency’s sign where common
  (`.pex_money()`). The model’s description is left out (seldom plain);
  the text is a draft for the authors to edit. App: a card on Save and
  export with a preview and three downloads, from `base_run()` and the
  fresh PSA.
- **Why:** item 51. Words such as QALY, ICER and discounting are not
  used (the test checks).

### D321. Submission tables in NICE’s layout — Adopted

- **What:** R/pex_submission_f.R:
  `pex_submission_tables(model, results, psa, dsa, scenarios, intervention, thresholds = c(20000, 30000), file, format)`,
  a list of data frames with captions (class `pex_submission`) or a
  document (the report’s blocks). Base case from
  [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)
  (dominated and extendedly dominated rows against the previous strategy
  on the frontier); pairwise and incremental NHB (QALYs) against the
  comparator; PSA means and the chance of being cost-effective at the
  two thresholds; the one-way table in
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)‘s
  order with the ICER at each bound; scenarios’ ICERs; the variables
  from `.pex_parameter_table()` (distribution, uncertainty and one-way
  range in one column, the source). All discounted. App: a card with
  three downloads using the analyses that have run.
- **Why:** item 50 (NICE first; other agencies’ layouts later, as the
  item says). Column headings follow the template’s usual tables without
  claiming its table numbers, and the note asks users to check the
  template’s current version.

### D322. Models imported from Excel, CSV and heemod’s tabular files — Adopted

- **What:** R/pex_import_f.R. A base-R `.xlsx` reader
  ([`utils::unzip()`](https://rdrr.io/r/utils/unzip.html) of the parts
  it needs, at most 256 MB each, and regular expressions: shared and
  inline strings, numbers as the shortest exact text, booleans, errors
  as blanks, cells without references, entities and `_xHHHH_` escapes).
  [`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
  reads About (name, description, type by its label `.pex_type_labels`),
  Settings (each value read as its default’s kind; blank or NA keeps the
  default) and the sheets named as sections;
  [`pex_read_csv()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
  the same as CSV files (the apostrophe before formula-like text
  dropped). A list becomes a model as the JSON reader does
  (`.pex_list_model()`: unknown names warned).
  `pex_write_xlsx(template = TRUE)`: About with how to use it, Settings
  and every section of the type (`.pex_template_sections`), empty ones
  with their columns.
  [`pex_read_heemod()`](https://pexeasy.ipen.page/reference/pex_read_heemod.md)
  (and `.pex_heemod_import()` for uploads, found by name): rows given
  once apply to every strategy and rows given once per strategy are each
  strategy’s, as heemod’s `parse_multi_spec()`;
  `model_time`/`markov_cycle` -\> `cycle`, `state_time` -\>
  `cycle_in_state`, each cycle a year; the `cost` value as a category
  and the `effect` as utility, values written out from the values they
  use; `.discount.<v>` rates (or `discount(x, r)`) as the discount rates
  from the start; method beginning/end/life-table -\>
  start/end/trapezoid; heemod’s default of 1 cycle; numbers as
  parameters (PSA: normal, gamma, lognormal, beta, triangle; binomial
  and Poisson as a beta and a gamma of the same mean and SE; centered on
  the base value with a note when heemod’s mean differs), formulas as
  calculations (ranges as two scenarios), multinomials as Dirichlet
  groups; `look_up()` on one number column, or one number and one text
  column picked by a text or an
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html) of texts (the text
  helper dropped when nothing else uses it), as `lookup()` tables;
  `rescale_prob`/`prob_to_prob` (heemod’s argument order),
  `rate_to_prob(r, to, per)`, `or_to_prob`, `rr_to_prob`,
  `combine_probs`, `dispatch_strategy()` (in transitions and values);
  survival functions and `get_who_mr()` kept as written, with a note;
  reserved names renamed; a death state found (absorbing, named so or
  worth nothing); demographics as weighted subgroups. Formulas are
  parsed and rewritten, never evaluated; numbers come from literal
  arithmetic only. App: a file input and a template link on the start
  page; notes in a dialog, or in a notification when the replace
  question is asked first.
- **Why:** item 52. heemod’s tabular THR model reproduces heemod’s base
  case and weighted profiles to 15 significant digits (the validation
  CSV’s heemod numbers).

### D323. PowerPoint slides of the key results — Adopted

- **What:** R/pex_slides_f.R:
  `pex_slides(model, file, results, psa, dsa, scenarios, intervention)`
  builds the slides (`.pex_slides_raw()`: each a title and bullets, a
  table in parts of at most 12 rows, or one or two plots with a note)
  and writes a 16:9 PresentationML package in base R (`.pex_pptx()`: one
  master, one blank layout, a plain theme with the colorblind palette’s
  colors and Calibri, core properties; text boxes, filled rectangles,
  DrawingML tables with a dark header and bands, pictures from
  `.pex_plot_png()` at 150 dpi), zipped by the Word writer’s
  `.pex_zip_raw()`. The base-case table is
  [`pex_submission_tables()`](https://pexeasy.ipen.page/reference/pex_submission_tables.md)’s
  without life years; the meaning is the results summary’s sentences;
  the acceptability curve uses the report’s grid (`.pex_wtp_grid()`).
  App: a card with one download, with the analyses that have run.
- **Why:** item 49. Checked: python-pptx reads every slide and shape;
  LibreOffice converts it to PDF and the rendered slides look as
  intended.

### D324. The patient’s number is pat_i — Adopted

- **What:** both engines (R/run_engine.R, R/run_engine_constrained.R)
  set `pat_i` in each patient’s environment beside `i`;
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)‘s and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)’s
  forbidden names and PExEasy’s `.pex_warden_names` add `pat_i`; the
  translation maps the formulas’ `patient` to `pat_i`, and the generated
  look-ups of patient data and first-patient checks use it. The engine’s
  own loop variable stays `i`.
- **Why:** item 90 (the user’s earlier to-do). `i` stays so that
  simulation code written for WARDEN keeps working.

### D325. Reviewers’ notes kept in the model — Adopted

- **What:** a section `review_notes` (`section`, `row`, `note`, `reply`,
  `status`, `author`): rows without a note dropped, a status other than
  resolved is open (`.pex_norm_review_notes()`); in `.pex_sections`
  (files, links, workbooks, scripts),
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), the
  change list (keys section, row and note; labels Reply, Status, Author)
  and the results-neutral sections (`.pex_same_results()`), so editing
  notes keeps the analyses.
  [`pex_add_note()`](https://pexeasy.ipen.page/reference/pex_add_note.md)
  in R/pex_changes_f.R. App: an accordion on Build \> 8. Check with the
  notes’ grid (part of the model as a select of the sections’ labels,
  status as a select) and a title counting open notes. Report: a Review
  notes section, open notes first.
- **Why:** item 57. Notes are text the reviewers write; the app does not
  mark the rows in other grids (a later step if wanted).

### D326. Calibrating a patient-level simulation — Adopted

- **What:**
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  takes a simulation with a `state_item`: `traces_at()` runs it
  ([`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), its
  seed, warnings kept quiet) with the values tried and
  `.pex_des_target_shares()` reads each target’s share from the state
  trace, linear between its times (a state it lacks stops with its
  states); targets’ states are not checked against `states`
  (`.pex_target_problems()`), as a simulation’s are its state item’s
  values. Only Nelder-Mead and Brent’s method: the shares move in steps
  as events cross the times, which gradients do not follow; the Bayesian
  methods are refused (a run per sample). The kept traces carry `time`,
  which
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  uses with the trace’s states (y axis: share of the patients).
  [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  reads simulations’ shares the same way (NA for a state they lack).
  App: the Calibration card shows for simulations, with a note, and the
  targets’ state is typed.
- **Why:** item 43. Each step is a full simulation: with Sick-Sicker at
  200 patients, Brent took 30 runs in 35 seconds and found 0.147 for a
  true 0.15 (the plateau of equal shares).

### D327. The website offline after the first visit — Adopted

- **What:** tools/build_pexeasy_web.R rewrites the exported
  `shinylive-sw.js`: `useCaching` on; the cache named
  `pexeasy-<version>-<build time>` (the new worker deletes older
  caches); Shinylive’s cache rule widened from its own files to every
  file of the app, successful answers only; at install, every file of
  the build (but the editor page, backups and pyodide) fetched eight at
  a time into the cache, as on the first visit the page and webR’s
  worker load before the worker controls them; HEAD requests, which
  webR’s file system sends before each read, answered from the cached
  copy with its size. Each rewrite needs its line to match once, or the
  build stops (a new Shinylive version may change the worker). Files
  added after the build (the workflow’s simulation engine) are cached
  when first used.
- **Why:** item 61. Checked on a local build: after one visit (218 files
  cached), a reload with the network off starts the app and it responds,
  with no page errors. The first visit downloads the whole build (about
  91 MB) in the background.
- **Changed (11.199):** the worker cached every file at its install,
  which the first visit waits for (Shinylive reloads the page once the
  worker is ready), so a first visit downloaded the whole build (108 MB)
  before the app started. Now the worker installs at once and caches the
  files in the background, four at a time and skipping those cached,
  from ten seconds after the app’s own page is asked for. Its listener
  comes before Shinylive’s, whose answered requests reach no later
  listener. Checked on a local build: the worker is ready at once, 218
  files are cached about 25 seconds after the app starts, and a reload
  with the network off starts the app. Offline use now needs the first
  visit to last that long.

### D328. Nine more reference cases of HTA bodies — Adopted

- **What:** `.pex_hta_presets` gains HIQA (4%, scenarios 0, 3, 5 and
  10%, 20,000 EUR), HTAIn (3%, 0 and 5%), HITAP (3%, 0 and 6%, 160,000
  THB), Conitec (5%, 0%, 40,000 BRL), HIRA (4.5%, 0 and 3%), NOMA (4%
  falling to 3% after 40 years and 2% after 75, 275,000 NOK), KCE (3%
  costs, 1.5% effects, 0, 3 and 5%), AOTMiT (5% costs, 3.5% effects, 0%,
  270,624 PLN) and IETS (5%, 0, 3.5, 7 and 12%). The table is built in
  [`local()`](https://rdrr.io/r/base/eval.html) with the changing rates
  and the scenarios’ rates named by preset (a check that the names
  follow the rows), so a new row cannot shift another’s values; the
  first eleven rows are unchanged.
- **Calls:** a body’s range sets its lower end, as for NICE: Norway’s
  275,000 to 825,000 NOK by severity (from the agency’s January 2026
  report; under review). Ireland names no threshold but asks for results
  at 20,000 and 45,000 EUR (the lower set). Poland’s 3 times GDP per
  capita is computed from the statistics office’s notice of 29 October
  2026 (3 x 90,208); it changes each autumn. China is left out: its 2025
  edition could not be read and the values found (4.5%, at most 2 times
  GDP per capita) are from a draft. Sources are in English and ASCII.
- **Why:** items 75 and 77, from a research pass of the bodies’ own
  documents on 25 December 2026.

### D329. Truncated gamma and lognormal distributions — Adopted

- **What:** `dist` takes `"truncgamma"` (mean `value`, standard error
  `se` before the cut, shape and scale by the method of moments) and
  `"trunclognormal"` (median `value`, log-scale `se`), cut at `min` and
  `max` as the truncated normal is (D209). One quantile helper,
  `.pex_qtrunc()`, serves all three (the normal’s arithmetic unchanged);
  checks: a value above 0, a standard error, min below max, a max above
  0, the value between the bounds, a warning without bounds.
  Calibration’s priors (distribution function, density, support), the
  app’s interval note, the distribution calculator (value and SE as for
  the distribution cut), the report’s column and the methods text know
  them.
- **Why:** item 91, a gap the tools comparison found: six surveyed tools
  truncate more than the normal (costs capped, ratios held below 1). Not
  a generic truncation of every distribution: beta, uniform, triangular
  and PERT are bounded already.

### D330. Patients who arrive over time in a simulation — Adopted

- **What:** `settings$arrival`, a formula worked out once per patient
  before the items of the level `patient` (the same in every strategy),
  checked to be one number of years, 0 or more, and kept for each
  patient. The engine runs on the analysis’s clock: at the end of the
  start’s rows every event time moves by `arrival`, so discounting,
  results by year and the constrained engine’s shared resources follow
  calendar time. Formulas keep the patient’s own clock: the translation
  reads `time`, `previous_time` (at least 0) and
  [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md) less
  the arrival, and adds it to the times that formulas schedule or change
  and to the start of an outcome’s cycles (an absent start defaults to
  the arrival).
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)’s
  discount-weighted mean and qtimecov() need no change, as their times
  are on the clock the formula gives. Survival and the state trace
  subtract the arrival; the warning about a first event after time 0
  compares with it. Refused with values accumulated backward (the first
  event would count the time before arrival) and where a model already
  uses the name `arrival`; a cycle start item at the run level is
  refused. Checked: everyone arriving at 2 years gives discounted costs
  and QALYs times 1.035^-2, unchanged undiscounted results and survival,
  and results by year two years later; in the shared-beds example with
  20 beds, later arrivals queue more (92% against 72%).
- **Why:** item 92, a gap of the tools comparison (Simul8 and simmer);
  budget impact already convolves cohorts, so the value is in
  discounting across cohorts and in resources that patients share over
  time.

### D331. Several browser workers for a simulation’s PSA on the website — Adopted

Item 87. On the website a simulation’s PSA (the PSA button; not the PSA
of every scenario or subgroup, repeated runs or the two-way PSA) runs in
browser workers when it is worth it: each worker is a webR of its own
that installs the simulation engine from the site’s wasm folder, runs
some of the samples and closes when the PSA ends, as each holds an R in
memory.

- The samples are split into consecutive groups. Each keeps its
  parameter row and its own random numbers (`rng_states()` by sample
  number, D103), so the merged results are exactly those of one run
  (`run_sim(simulations = )`, `.pex_des_worker_job()`,
  `.pex_des_merge_jobs()`; `.pex_psa_start()` and `.pex_psa_end()`
  around them, the same as
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)).
- Workers: one fewer than the browser’s cores, at most 4, 1 on a device
  with under 4 GB (`navigator.deviceMemory`), at least 10 samples each;
  one when the PSA would take under 15 seconds at the base case’s speed,
  as starting the workers takes about 4.
- The job (prepared model and the samples’ values) is sent once as
  base64 text of [`serialize()`](https://rdrr.io/r/base/serialize.html),
  with each worker’s samples apart; the results come back the same way.
- A failure of the workers runs the PSA in one, and in one for the rest
  of the visit; an error of the simulation in a worker is shown as a run
  in one shows it.
- A worker builds its own formula sandbox (`.pex_sandbox()`): the one
  sent holds functions that the website’s R defines in its global
  environment, which a worker does not have.
- Shinylive gives the app’s frame a cross-origin embedder policy, which
  stops workers started from files served without one, as webR starts
  its own; for the one call that makes a webR, `Worker` starts it from a
  script in memory that imports webR’s worker file, which takes the
  frame’s policy.
- The desktop keeps its cores (future, D88); nothing changes there.

### D332. The Mori package is not used for the engine’s parallel runs — Adopted

- **What:** item 89 (WARDEN’s own to-do) is not built. mori 0.3.0 (CRAN,
  15 December 2026) keeps one copy of an R object in shared memory that
  other R processes on the machine read without copying.
- **Why:** the engine’s parallel runs
  ([`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md))
  already send each worker its inputs once per chunk, two chunks per
  core, and those inputs are 0.1 to 0.3 MB for every simulation example
  (measured for D331), so shared memory would save milliseconds against
  seconds of simulation; PSA results come back as small summaries. mori
  needs R 4.3 or later (PExEasy needs 4.1) and compiled code, is three
  weeks old, and cannot run on the website, whose parallel PSA now uses
  browser workers (D331). The desktop’s real overhead is starting the R
  sessions of future’s multisession plan for each analysis, which mori
  does not change; keeping those sessions between analyses would, with
  future alone, if ever needed.
- **Revisit:** if users run models whose patient data tables reach
  hundreds of megabytes on many cores.

### D333. hesim’s partitioned survival vignette as an example — Adopted

- **What:** `pex_example("lines_psm")`: hesim’s vignette “Partitioned
  survival models” (hesim 0.5.8): states progression-free on the first
  line, progression-free on the second line, progressed and dead from
  three Weibull curves fitted by `flexsurvreg()` to `psm4_exdata` with
  age, sex and strategy as covariates (coefficients typed to 10
  significant digits); yearly drug costs by strategy and medical costs
  from the vignette’s regression; utilities 0.85, 0.75, 0.65 (uniform
  ranges for the PSA); the vignette’s three patients (a man of 45, a man
  of 50, a woman of 60) as equally weighted subgroups, the base case the
  second. Cycles of 0.1 year over 12 years, 3% a year discounted at the
  middle of each cycle, trapezoid rule.
- **Calls:** hesim matches its cost regression’s states (state1 to
  state3) to its state names in alphabetical order, so its first state
  takes the second state’s cost and so on; the example gives each state
  its own cost, as the vignette intends, and the cross-check mirrors
  hesim’s order to compare (to be reported to hesim’s author, T22).
  hesim discounts continuously and point by point; the example discounts
  3% a year at the middle of each cycle, and the cross-check matches
  hesim exactly with the mean of runs counted at each cycle’s start and
  end at the rate exp(0.03) - 1. The PSA uses each coefficient’s
  standard error and the correlations of 0.1 or more in absolute value
  (hesim’s vignette bootstraps). Two cost differences drawn from normal
  distributions can be negative, as regression differences may, and the
  validation warns about them; a crossing of curves by 1.6e-6 near year
  11.4 is warned about too, as hesim warns.
- **Checked:** undiscounted QALYs, life years and drug costs equal
  hesim’s for all nine patient-strategy pairs; with hesim’s order of
  medical costs, costs too (within 0.05); the cross-check block
  `hesim_lines_psm` (27 rows) agrees within one part in a million.

### D334. An example of the severity weight and the distributional analysis — Adopted

- **What:** `pex_example("cancer_severity")` is `"cancer_psm"` with
  `general_qalys = 11.7552`
  (`pex_general_qalys("United Kingdom", 65, pex_utility_norms())`,
  discounted at the model’s 3.5%) and `population_people = 2000` in its
  analysis settings, so the app, the report,
  [`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  and [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)
  show both analyses without setup.
- **Why:** no example used them; the user asked for the examples
  proposed on 25 December. A variant of the illustrative model rather
  than a new one: the analyses need only these settings, and the same
  model shows the weight changing the decision (ICER 32,158 to 26,798
  against 30,000). The value is typed, with the call that gives it in
  the code, so that the example does not depend on the life tables when
  it is built; a test checks that the call still gives it.

### D335. Distribution functions and linear lookups in formulas — Adopted

- **What:** items 94 and 95 (tools survey 2: 7 tools each). Every
  formula takes the d, p and q functions of the normal, lognormal,
  gamma, beta, Weibull, exponential, logistic, uniform, binomial and
  Poisson distributions with all their arguments (`.pex_stats_funs`);
  `lower.tail`, `log` and `log.p` only as TRUE or FALSE as written, and
  an argument without a default must be given. Simulation formulas,
  which had r, q and p, also get d. `lookup_linear(table, x)` reads a
  table between its keys by straight lines
  ([`stats::approx()`](https://rdrr.io/r/stats/approxfun.html), the last
  value beyond the last key, below the first key refused as `lookup()`
  refuses it).
- **Why:** a quantile or density of a fitted distribution is common in
  input formulas; one value per call for
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) and
  [`plogis()`](https://rdrr.io/r/stats/Logistic.html) was only to stay
  elementwise over runs, which the numbers stay anyway: only the flags
  would take the first run’s value, and as written they are the same in
  every run. Interpolation is a new function rather than a table
  setting, so that tables, files and grids keep their columns.
- **Changed:** test-pex_expr_f.R’s test of
  [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) (progress.md, Changed
  tests).

### D336. Discount rates in the one-way analyses and the PSA — Adopted

Item 109 (tools survey 2, G16). A parameter called `discount_costs` or
`discount_effects` in a Markov or partitioned survival model holds that
rate. The settings stay the source of the base value: normalizing a
model gives the parameter the setting’s value, so the settings page, the
presets, the discounting scenarios (D188) and
[`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md) work
as before, and the parameter adds only a DSA range and a distribution.
The engine gives each run its own rate where the runs differ (factors of
runs x cycles), checked to be at least 0 and below 1. A scenario or
subgroup that changes the parameter changes the setting. The later rates
of D249 stay fixed. A simulation takes its rates from the settings, and
the checks warn that such a parameter does not change them; a decision
tree is not discounted. Considered and not taken: new settings naming a
parameter (more fields in the app, files and script for the same thing),
and the parameter as the source of the base value (every change of the
setting, in scenarios, presets and checks, would have needed to change
the parameter too). Guidance: a beta distribution cannot give a rate of
0, so a uniform or PERT distribution from 0 suits a range such as 0% to
6%.

### D337. Functions written once and used in many formulas — Adopted

Item 99 (tools survey 2, D06). A model’s `functions` section holds a
name, the arguments’ names and a formula. A call in a formula is
expanded where formulas are parsed (`.pex_compile()`,
`.pex_tree_compile()`, the app’s formula probe, the age at the start,
and the formulas of scenarios and subgroups): the function’s formula
with the call’s arguments, each in brackets, in place of its arguments,
after the arguments are expanded, so that functions can use functions.
The expanded formula then goes through the same checks as any formula
(`.pex_check_ast()`), so the sandbox is unchanged: a function can do no
more than its formula written out, and a function body can use the
parameters, calculations and time as the formula using it could. A
function that calls itself, directly or not, stops at a depth of 25.
Arguments are positional. Considered and not taken: functions as R
closures in the sandbox (each body would need its own check and
environment, and the checker would need the model’s names). Simulations’
formulas are WARDEN’s and do not take functions; the checks refuse
functions in a simulation.

### D338. The website’s home page shows the tool — Adopted

The user (26 Dec): the home page “looks very packagey … more like a
documentation page than a website”; make it better without losing
details, which may move to other pages.

- **Home:** `pkgdown/index.md` replaces the README as the site’s home
  (pkgdown reads it first), without pkgdown’s sidebar
  (`home: sidebar: FALSE`) and styled by `pkgdown/extra.css`: a hero
  with the app’s results, four numbers (kinds of model, examples,
  results checked, nothing to install), the three steps (build, check,
  analyze and report), the four kinds of model each opening an example
  in the app, three features with screenshots, an HTA panel, notes on
  data, R and learning, and the no-warranty line with links to About.
  Nothing external: system fonts and pkgdown’s own Font Awesome.
- **Details on other pages:** every README section was already on About
  (status, data, use of results, problems, credits, citation, license);
  the full feature list is a new article, *Features*; installation and R
  code are in *For R users*; the README stays for GitHub, with links to
  the new pages.
- **Menu:** Features, Examples, Guide, Validation, About, and For R
  users (install and use, function reference, run times, changes); *Open
  PExEasy* is a button at the right.
- **Examples:** the *Examples* article lists
  [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)’s
  models by kind, each with its first sentences and a link
  `../app/index.html#example=<name>`; `pex-web.js` sends the name to R
  once (`input$example_link`), which opens a known example and refuses
  any other name with a message, and the name leaves the address, as
  with `#model=` (D73).
- **Screenshots:** from the desktop app at twice the screen’s resolution
  by `tools/pex_site_shots.js`, as WebP files (1800 or 1400 pixels wide,
  29 to 73 KB) in `pkgdown/assets/img`; remade by hand when the app’s
  look changes.
- **Checks:** `check_pexeasy_live.js` also fetches the new pages and the
  hero’s image.

### D339. Statistics of the resources the patients share — Adopted

- **What:** a simulation’s
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md) becomes
  `.pex_res_seize(r, "r")` and a release
  `.pex_res_release(r, "r", resume_event)`; both call the engine’s
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md) and
  [`release()`](https://pexeasy.ipen.page/reference/release.md) with
  [`eval()`](https://rdrr.io/r/base/eval.html) in the reaction’s
  environment, so the engine reads the patient (`i`) and the time
  (`curtime`) there as before. Every run with resources of units gets
  the two functions among its common inputs (`.pex_res_inputs()`), and
  `.pex_res_log`: NULL, or in a base case (`keep_patients`) an
  environment where each strategy’s resource keeps, from its first
  change, a log of each change (time, units in use, queue, units), the
  patients who joined the queue and the waits of those who got a unit
  after queuing (`.pex_res_entry()`, `.pex_res_record()`).
  `.pex_res_summary()` gives, per strategy and resource, the units at
  the start, the mean (over time, from 0 to the last change) and most
  units in use, the share in use, the mean and longest queue, the
  patients who queued and the mean and longest wait; `$resources` of the
  results, shown by the app (*Simulated patients*), the report and the
  workbook (*Resource use*).
- **Why:** item 107. The constrained engine gives each strategy a copy
  of each resource with a wrapper of its own, so nothing attached to the
  resource made in the inputs reaches the copies: the log starts at a
  copy’s first change, keyed by strategy and name. The functions travel
  with the run’s inputs rather than being looked up in PExEasy’s
  namespace, because the web version’s app and its engine are separate
  copies of PExEasy (the engine’s version string does not tell builds
  apart). Results are unchanged: `beds_sim`’s costs, QALYs and life
  years agree to the last digit with the run before the change, in R
  loaded with `load_all()` and installed.
- **Left out:** the waits of patients still waiting at the end;
  statistics in the PSA or other analyses (the base case only);
  statistics of a simulation whose patients do not share the resources
  (not constrained), whose patients each have a clock of their own (T6).

### D340. Gamma, beta and trigonometric functions in formulas — Adopted

- **What:** `.pex_special_funs` (gamma, lgamma, digamma, beta, lbeta,
  choose, factorial, lfactorial, sin, cos, tan, asin, acos, atan, sinh,
  cosh, tanh) is allowed wherever `.pex_math_funs` is (the formula
  checker, the simulation formulas, the sandbox, the grid’s suggestions,
  the names user functions cannot take) but is left out of
  `.pex_reserved_names()`. The app’s formula reference has a row for
  them.
- **Why:** item 116. Models often name a parameter beta or gamma (a
  regression coefficient, a curve’s parameter); reserving these names
  would refuse such models. R looks up the function of a call past any
  value that is not a function, so `gamma(x)` finds the function even
  beside a parameter `gamma`; checked with the HIV example given a
  parameter `beta` and a formula using `beta` and `gamma(2)`.

### D341. Find and replace in the formulas — Adopted

- **What:** `.pex_formula_replacements()` gives every formula that would
  change: the columns of `.pex_formula_columns` and the scenarios’ and
  subgroups’ values for calculations, with a label of the row and
  whether the new formula can be read. A `find` that is one name or one
  number replaces whole tokens as R’s parser reads them (names, called
  functions, numbers; never argument names or parts of longer tokens, by
  the same `.pex_rename_tokens()` that renames use, D27; a number is
  `.pex_number_pattern` without a sign, as R reads a sign as an
  operator); any other text, a signed number included, is replaced
  literally.
  [`pex_replace_in_formulas()`](https://pexeasy.ipen.page/reference/pex_replace_in_formulas.md)
  applies them, refuses unreadable results, and returns the model with
  the changes in its attribute `"replacements"`. The app’s *Replace*
  button opens a dialog that lists the changes as the text is typed (the
  first 200), and *Replace* applies them with `set_model()` (one Undo)
  and pushes every grid.
- **Why:** item 113. Whole names by default because a literal
  replacement of a short name corrupts longer names (`p_d` in `p_death`)
  and numbers (`0.03` in `0.035`); a multi-word `find` such as `* 12`
  has no token meaning, so it stays literal. Names of rows are not
  renamed: renaming a parameter or calculation in its grid already
  rewrites the formulas (D27).

### D342. A formula’s value over time — Adopted

- **What:** `.pex_base_env(model, cycles)` builds the values a base
  case’s formulas see: parameters at their base values (scaled as the
  engine scales them), tables, the time variables with one value per
  cycle (cycle k at time (k - 1) x cycle length; `cycle_in_state` and
  `time_in_state` equal to them) and the calculations in their order
  (with the model’s functions expanded). The formula probe (D308) uses
  it for cycle 1, as before;
  [`pex_formula_over_time()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  uses it for every cycle of the horizon (or `cycles`), as every formula
  function is elementwise, and gives `cycle`, `time` and `value`;
  [`pex_plot_formula()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  draws it. In the app, *8. Check* has the card for Markov and
  partitioned survival models.
- **Why:** item 112. One evaluation over all cycles is fast enough to
  redraw as the formula is typed. Time in a state cannot be known
  without a state and a strategy, so it counts from the start, which is
  the time of someone who entered the state at the start; trees have no
  time and simulations’ formulas are their patients’, so both are
  refused.

### D343. Following one simulated patient — Adopted

- **What:** the base case’s histories (D305) of the first 50 patients of
  each strategy add, from the engine’s patient-level data, the time of
  the patient’s next event (`until`), the discounted life years to it
  (`life_years`) and each outcome’s discounted value from the event to
  the next (an outcome counted at events included).
  [`pex_patient_history()`](https://pexeasy.ipen.page/reference/pex_patient_history.md)
  takes one patient’s rows in time order and adds the costs (weighted as
  the perspective counts them, `.pex_cat_weights()`), QALYs and life
  years so far; the app’s *Follow patient* number shows it for the
  strategy chosen for the histories’ plot.
- **Why:** item 111. The values come from the engine’s own rows, so the
  running totals end at the patient’s results (checked on `ssd_sim`);
  the items’ values at each event are not in those rows (only items kept
  for each patient, at the end), so the steps show what the patient
  gains, not every value the reactions set.
- **Review (T6):** when outcomes accumulate backward, each row’s values
  cover the time from the previous event to the event, so the row gives
  that time (`from`) in place of `until`, and the attribute `backward`
  says which (the app’s column is *Previous event at*).

### D344. Kept versions stay in the browser — Adopted

- **What:** each version kept under a name (D307) is also written to the
  browser’s storage (`pexeasy_versions`: name, the model’s file text,
  the time), and the versions of earlier visits are read back once the
  app connects (a name kept in this visit stays as it is; a text that is
  not a model is skipped). *Forget it* removes the chosen version; the
  Save card’s button, renamed *Forget what this browser keeps*, removes
  the stored versions with the last model’s copy (D83) and, as before,
  keeps nothing for the rest of the visit (versions stay in the
  session). A full store keeps the version for the visit and says so.
- **Why:** item 115, a version history that survives closing the page,
  without a server. The versions are the user’s explicit choices and,
  like the last model’s copy, stay in the user’s browser only; the About
  page and README say so. The desktop app takes a new port at each
  start, so its browser finds none (as with D83).
- **Detail:** Shiny turns an input sent as a JSON array into one vector
  ([`unlist()`](https://rdrr.io/r/base/unlist.html)), so the browser
  sends `{items: [...]}`. A version kept without a name is *Version k*,
  the first number no kept version has, so it never replaces one (T6).

### D345. Ready-made pieces of a cohort model — Adopted

- **What:** three pieces for Markov and partitioned survival models,
  each a function and a choice in the app’s *Pieces* dialog. An adverse
  event adds fixed parameters `p_<event>_<strategy>`, `c_<event>`,
  `drop_<event>` and `weeks_<event>` (unit weeks, so formulas read it in
  years), the cost category `adverse_events` if missing, and start
  values (D98) in each strategy’s starting states: `p * c` and
  `-p * drop * weeks` QALYs; a second event adds its terms to the same
  cells (`+`, `-`), as each cell takes one formula. A waning effect adds
  `<hr>_wane_start`, `<hr>_wane_years` and the calculation
  `<hr>_waned = waning_hr(<hr>, time, ...)`; in a Markov model it takes
  the ratio’s place in every formula
  ([`pex_replace_in_formulas()`](https://pexeasy.ipen.page/reference/pex_replace_in_formulas.md),
  D341) by default. Death from other causes adds the life table from the
  start age (D191) and sets `mortality_table` and `start_age` (D225).
- **Why:** item 114 (survey L14). Names come from the builder’s keys
  (`.pex_wizard_key()`); a name the model has already refuses the piece
  rather than numbering a copy. A piece that leaves the model with
  errors it did not have
  ([`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md))
  is refused with them, so a time-dependent ratio cannot reach a value
  counted once at the start, for instance.
- **Not done:** a waning ratio is not put in a partitioned survival
  model’s curves: a curve raised to a ratio that changes over time,
  `S(t)^hr(t)`, is not a survival curve (it can rise when the ratio
  falls), so the ratio must go in a curve built cycle by cycle with
  `surv_from_tp()`, which the user writes. No tunnel piece: time in
  state (D54) does that.

### D346. Decisions inside a tree as policies; logic nodes as conditions — Adopted

- **What:** `pex_tree_policies(model, decisions)` replaces each strategy
  by one strategy per combination of options at the decision nodes (at
  most 50), named `<strategy>: <options>`: the strategy’s tree values,
  with the probabilities of the decision nodes’ branches replaced by 1
  for the chosen branch and 0 for the others (written in, so no warning
  of a missing probability, D119); a policy whose name would pass 60
  characters is refused; rows of the budget tables and calibration
  targets copied to each policy; the comparator and the threshold
  analysis’s strategy become their strategy’s first policy. The tree
  page has a box for the decision nodes and a button. A logic node needs
  nothing new: a branch’s probability can be a condition,
  `ifelse(age >= 65, 1, 0)`, with `C` on the other branch, which the
  page’s note says.
- **Why:** item 106. Each policy is a full set of choices, compared by
  the frontier, the PSA and the value of information as any strategy,
  rather than an optimal choice inside the tree, which would change with
  the threshold and, in a PSA, from sample to sample (choosing with
  information the decision maker lacks). The engine and its checks are
  unchanged.
- **Not done:** linked subtrees, where one subtree is used in several
  places and an edit changes all; copies (item 105) and *Replace* (D341)
  edit several copies at once.

### D347. Resource capacity that changes over time — Adopted

- **What:** a resource of units can have a schedule (column `schedule`
  of `resources`, *Units over time* in the app): `"time: units"` pairs,
  `"2: 700; 5: 600"`, years from the start of the analysis, increasing,
  whole units. PExEasy puts a plan in the run’s inputs
  (`.pex_capacity_plan`: times, changes, each scheduled resource’s
  resume event; `.pex_des_args()` adds the function that applies a
  time’s changes, so the plan a browser worker receives holds no
  function, D331), and the constrained engine applies each time’s
  changes before the patients’ events at or after it (it looks at the
  next event with
  [`next_event()`](https://pexeasy.ipen.page/reference/next_event.md),
  which pops and pushes back the same event, so the order is unchanged),
  outside every patient’s events, so no history, event count or accrual
  changes. A rise adds units (first keeping units still due to go) and
  gives a free unit to the first patient in line through the event the
  resource’s releases name; a patient who gets a unit while units are
  still free and others wait passes the event on, as the engine gives a
  free unit only to the first in line (`.pex_res_seize()`). A fall
  removes free units at once and the rest as they are released
  (`.pex_pending` on the strategy’s copy of the resource,
  `.pex_res_release()`), so no patient loses a unit it holds (the
  engine’s `remove_resource()` would take them). The checks refuse a
  schedule on a shared value, one that cannot be read, one in a model
  whose patients do not share the resources (not constrained), and a
  scheduled resource whose releases name no event or several. A time’s
  changes are applied only before a patient’s event at a finite time, so
  none after the last event; a change to the units the resource already
  has is not logged; the statistics end at the last time a patient took
  or gave back a unit (the log’s fifth column marks the scheduled
  changes). The R script of a model with a schedule says that it needs
  PExEasy’s engine (T6).
- **Why:** item 117 (survey C28), built after the user’s “why don’t we
  try 117?” once the first analysis (no events outside patients,
  first-in-line only, preemption) was answered by the plan in the
  engine. Runs without a schedule take the old paths: `beds_sim` gives
  identical results.
- **Checked:** a four-patient model worked out by hand: 3 units falling
  to 1 at year 1, the fourth patient starts at year 4, not 2; 1 unit
  rising to 3, patients 2 and 3 start at year 1 one after the other; a
  rise while units are still due to go keeps them; a fall to 0 and back.

### D348. The survey’s remaining gaps: built or deferred — Adopted

- **What:** of the comparison page’s *Where PExEasy falls short* (202
  features at the survey), the ones Claude proposed are built:
  notes/MASTER.md items 118 to 142, with linked subtrees (item 106). The
  rest are deferred with their reasons, as items 143 to 154 (154 keeps
  the codes of 102 features of less value for HTA). Tests are written
  with the code but not run until the user starts the testing pass
  (D157; the user, 26 December 2026: “I never asked you to do tests
  now”).
- **Why:** the user, 26 December 2026: “Work on all features and
  document those you deferred as deferred somewhere so we remember
  later”. New packages, servers, other kinds of model and anything
  against the formula sandbox stay out unless the user agrees
  (CLAUDE.md).

### D349. Survival diagnostics and curves with their PSA interval — Adopted

- **What:**
  [`pex_fit_estimates()`](https://pexeasy.ipen.page/reference/pex_fit_estimates.md)
  (intervals from the fit’s covariance, on the log scale for lognormal
  parameters, whose `se` is on that scale), Cox-Snell residuals (each
  person’s cumulative hazard under their group’s curve; refused with
  covariates or background mortality, where each person has a curve of
  their own) with a Nelson-Aalen plot, the hazard ratio over time (a
  plot beside the data’s in three intervals with equal numbers of
  events, and `pex_survival_predict(type = "hazard_ratio")` with
  intervals from the same draws), spline knots at chosen times (boundary
  knots stay at the first and last event times), the accuracy of rebuilt
  patient data from the attributes
  [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
  already keeps, and curves with their PSA interval:
  [`pex_psa_curves()`](https://pexeasy.ipen.page/reference/pex_psa_curves.md)
  runs the PSA’s samples again with the engine’s `keep_trace` (chunks of
  250), for Markov and partitioned survival models;
  `pex_formula_over_time(psa =)` evaluates a formula with each sample’s
  values.
- **Why:** items 118, 119, 120, 134 (survey E36, E45, E34, E43, E51,
  E12). The PSA keeps no traces, so the curves need a second run, done
  on request in the app.

### D350. Weighted and left-truncated fits, the generalized F and multi-state fits — Adopted

Items 122, 141 and 138 of the survey’s gaps (D348).

1.  Case weights multiply each person’s contribution to the likelihood,
    as flexsurv’s `weights`; the log-likelihood, AIC and BIC are those
    of the weighted likelihood. Standard errors are robust (sandwich,
    H^-1 B H^-1 with B the weighted scores’ outer products, scores by
    central differences of each person’s contribution) by default with
    weights, as weights are not counts of people; `robust = TRUE` gives
    them without weights too. Weighted spline knots are flexsurvspline’s
    weighted quantiles (each log event time repeated round(E 100 w /
    sum w) times). Delayed entry divides each person’s contribution by
    their survival (net survival in a relative survival fit; a cure
    model’s mixture) at entry, as `Surv(entry, time, event)`;
    Kaplan-Meier curves, numbers at risk and the data’s hazards count
    people from entry. Checked against flexsurv: Weibull, lognormal and
    generalized gamma with both, the spline with each.
2.  The generalized F (Prentice 1975) in flexsurv’s parametrization (mu,
    sigma, Q, P; log scale for sigma and P): log T = mu + sigma / delta
    log F. Its survival is a beta tail and s1, s2 are computed so that
    they keep their digits where P is small. It is not among the default
    fits (slow, and its likelihood often has no maximum: it rises as P
    falls to 0, towards the generalized gamma, which the fit’s note then
    says). Starting values: the generalized gamma’s with P = 0.01, or
    the log-logistic’s at Q = 0, P = 1. pgenf/qgenf/rgenf for
    simulations compute s1 and s2 as flexsurv does, so a seed gives
    flexsurv’s draws. Checked: likelihood, estimates, survival, density,
    quantiles and draws equal flexsurv’s.
3.  Multi-state data in mstate’s long form: each move fitted with
    [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
    the other moves out of the state as censoring (cause-specific
    hazards); clock reset fits the time in the state (formulas use
    `time_in_state`, tunnels in the model), clock forward the time since
    the start with delayed entry (formulas use `time`). The model: the
    data’s states, every state with no way out dead unless named, the
    ways out of a state through
    [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
    alive states with utility 1 (QALYs are life years), the curves’
    parameters added for the DSA and PSA. Moves without events are left
    out (their hazard’s estimate is 0). Checked: bosms3, clock forward,
    within 0.0004 of flexsurv’s `pmatrix.fs()` at a cycle of a week;
    clock reset within Monte Carlo error of flexsurv’s
    `pmatrix.simfs()`.

### D351. Constraints, chosen inputs, DSA links and screening, left-out strategies, one-page summary, distributions from data — Adopted

Items 123-126, 133 and 121 of the survey’s gaps (D348).

1.  Constraints (123): a model section `constraints` (`lower`, `upper`),
    checked (parameters of the model, not from sets of samples, kept by
    the base case; a pair of fixed parameters warns), wired like
    correlations (JSON, script, changes, workbook templates, grid,
    renames). Enforced by rejection in
    [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md):
    samples that break one are drawn again, all drawn parameters with
    independent uniforms whatever the sampling (a Latin hypercube or
    Sobol design is then not kept for those rows), sets of samples keep
    their rows; the result counts the redraws, the PSA’s checks report
    them, and draws that keep the orders less than once in 1,000 stop
    it. Rejection gives the joint distribution restricted to the orders;
    swapping the pair was rejected, as it changes both marginals without
    that meaning. Not results-neutral (as correlations).
2.  Chosen inputs (124): `pex_run_psa(parameters =)` fixes every other
    uncertain parameter at its value (dropping its correlations,
    Dirichlet rows and samples), whole Dirichlet groups and sets or
    none. Extremes:
    [`pex_psa_extremes()`](https://pexeasy.ipen.page/reference/pex_psa_extremes.md)
    compares each input’s mean in the top or bottom share of samples by
    INMB, incremental cost or QALYs with its mean over all, in standard
    deviations of all.
3.  DSA (125): parameters no formula uses (as pex_validate() traces
    them, through calculations, functions and Dirichlet groups) are left
    out by default; `linked` groups move together, a minus sign for the
    opposite direction (perfect correlation of the bounds), each group
    one tornado row with no single value.
4.  Left out (126): strategies’ column `excluded`; analysis entry points
    read the model with `.pex_read_model(..., analysis = TRUE)`, which
    drops excluded strategies and their rows in every section with a
    strategy column; editing and export functions keep them. The app’s
    base case drops them too. The comparator cannot be left out.
5.  Summary (133):
    [`pex_plot_summary()`](https://pexeasy.ipen.page/reference/pex_plot_summary.md),
    four panels; legends size to the current figure (`par("fin")`)
    instead of the device, the same for a plot alone.
6.  Data (121):
    [`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)
    by maximum likelihood (normal and lognormal closed form, gamma by
    the shape’s profile likelihood, beta by BFGS; checked against the
    MLE equations); a parameter’s distribution from data is that of the
    mean (`pex_distribution(data =)`, SE sd / sqrt(n)), the fits
    describing the values themselves, with `r*()` formulas for a
    simulation’s patients.

### D352. More value of information: nested EVPPI, regression checks, individualized care, EVSI methods — Adopted

Items 127 and 142 of the survey’s gaps (D348).

1.  Nested EVPPI: outer draws of the chosen parameters, inner draws of
    the others with the PSA’s sampler, runs of the engine in blocks of
    about 5,000; the chosen parameters may not be correlated, in a
    constraint, in a Dirichlet group or a set with others (the others
    are drawn independently). The standard error is that of each outer
    draw’s gain over the strategy best on average. Cohort models and
    trees only (it runs the model n_outer x n_inner times); R only in
    this version. Smoke check: hiv, rr_comb at 8,000: 50 to 55 against
    the regression’s 40, the expected upward bias of the inner loop.
2.  Regression checks:
    [`pex_voi_check()`](https://pexeasy.ipen.page/reference/pex_voi_check.md)
    refits the EVPPI’s regression (or the EVSI’s for one size, by the
    same statistic as
    [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)),
    with residuals, R2 and plots.
3.  Individualized care (Basu and Meltzer 2007): with subgroup results,
    the weighted mean of each subgroup’s best net benefit less the best
    weighted mean; with a subgroup PSA, the samples’ means, and also the
    value with perfect information on the parameters (the mean over
    samples of the subgroups’ best). Groups are the model’s subgroups.
4.  EVSI methods:
    [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) was
    refactored into the study’s statistic (`.pex_evsi_statistic()`) and
    the regression (`.pex_evsi_fit()`). Importance sampling: the first
    `n_datasets` (1,000) samples’ studies, posterior means by likelihood
    weights over all samples, in blocks of 100. Gaussian approximation:
    the parameter shrunk to its preposterior spread, sqrt(k) times its
    distance from the mean with k = prior variance / (prior + data
    variance), on the log scale for the survival designs, the regression
    read there by interpolation; one-parameter designs. Moment matching:
    q (30) datasets spread over the parameter’s values, posteriors by
    sampling-importance-resampling of the PSA’s values (no conjugacy
    needed), the model run on each dataset’s own n_inner (1,000) prior
    draws (draws shared by the datasets gave every dataset the same
    error and the estimate fell to 0 in a first trial), the EVPPI
    regression rescaled to the variance left to learn and capped at its
    own (EVSI at most the EVPPI). Smoke check, thr, a study of the
    utility (sd 0.2) at 2,200: n = 50 gives 3.16 (regression), 3.50
    (importance), 3.56 (Gaussian), 3.64 (moment matching); n = 250 gives
    4.52 to 4.79.

### D353. Cohort engine and transparency: varying cycles, expected results, cycle matrices, one script, kept results, decimal commas, combined probabilities — Adopted

Items 128, 131, 135, 137 and 140 of the survey’s gaps (D348).

1.  Cycles that change length (item 137): settings `cycle_after` (years,
    increasing) and `cycle_length_after` (one per change or one for
    all), as `discount_after` (D249). Each change falls on a cycle
    boundary (whole cycles of the length before; an error otherwise), so
    the boundaries are exact: each period’s start plus whole cycles of
    its length (`.pex_cycle_times()`); with one length, (0:N) h as
    before, so no result changes (a check: a change to the same length
    gives identical results). `n_cycles` counts all the cycles; the app
    keeps the horizon in years when the schedule changes. The engine
    uses each cycle’s length for QALYs, life years, costs and outcomes
    per year, rates (the matrix exponential again when the length
    changes), the general population’s floor and utility norms; formulas
    see each cycle’s `cycle_length` and `time` (cells using
    `cycle_length` become time-dependent). Discount times, budget years,
    horizons, survival means, traces, calibration targets and the
    formula over time follow the boundaries. Refused: simulations and
    trees, Simpson’s rule (equal cycles), tunnels (time in a state
    counted in cycles). Warned: a transition probability or a cost per
    cycle that does not use `cycle_length`, `time` or `cycle` (directly
    or through calculations), as it is the same in a short and a long
    cycle. Smoke check: yearly rates with monthly cycles in year 1 then
    yearly: the trace equals the yearly model’s at every whole year.
2.  Expected results (item 128, M19): a section `expected` (strategy,
    outcome, value, tolerance, note), results-neutral, warnings in the
    checks; outcomes are the summary’s totals, a category’s cost or an
    outcome in its own units; a blank tolerance is half a unit in the
    sixth significant digit.
    [`pex_set_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md)
    fills it from the results; the app checks it at every base run
    (Check page) and keeps the current results with a button.
3.  Each cycle’s matrix (M09): the engine records the effective matrix
    of the single run (a tunnel’s row averaged over its cycles in the
    state, by occupancy), so the trace at the end of a cycle is the
    trace before times the matrix (`check` is the largest difference,
    about 1e-17 in the examples). Markov only.
4.  One script (M20): `pex_to_r_script(all = TRUE)` uncomments the
    analyses (except the price lines, which need the user’s choice),
    draws the figures into one PDF and writes the report, methods and
    workbook into `pexeasy-results`. Ran end to end on hiv. The script’s
    [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) line
    lacked `patients` when the model has no population: fixed (1,000,
    the app’s default).
5.  Kept results (item 140): the app’s Save writes the current PSA, DSA,
    scenarios and simulation base case into the app part of the file, as
    data only (numbers as 17-digit text, text, logicals, dimensions,
    names, PExEasy’s classes; functions and environments are left out;
    each result’s own model as a model file, read by pex_from_json());
    never code, so reading a file runs nothing (D83’s rule kept). A
    fingerprint (MD5 of the model’s JSON without the results-neutral
    parts, tools::md5sum) must match the opened model, else the results
    are not shown. At most 30 MB. A tick box on the Save page. Round
    trips are identical (PSA, DSA, scenarios, a scenario’s PSA, a
    simulation’s output).
6.  Decimal commas (item 135): `decimal_mark` in the analysis settings,
    a choice in the app: the grids show numbers with a comma and read
    0,5 (text with both marks is no number); `pex_read_csv(dec = ",")`
    reads semicolon-separated files. The other paste boxes (matrix,
    utilities) keep the point.
7.  [`combine_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
    (item 131): 1 - prod(1 - p) by log1p sums, in every formula.

### D354. Linked subtrees, inserting a node and risk profiles in decision trees — Adopted

Items 106 (its last part) and 132 of the survey’s gaps (D348).

1.  Linked subtrees: the nodes table’s column `link` names the node
    whose branches a node takes. Before the checks, the run and the
    diagram, `.pex_tree_expand()` copies the template’s branches, and
    the nodes below them, under the linked node, named “ ()”, with the
    template’s probabilities and values; a node_values row for a copied
    name replaces the template’s (a local difference). So an edit of the
    original changes every copy at the next run, which is what keeping
    them in step means, and the model file keeps one subtree. A copied
    node that is itself linked is expanded in the next pass, up to 20
    deep. Errors: an unknown template, a linked node with branches of
    its own, a template that is the node or above it (no end), a
    template without branches, a copy’s name taken by another node.
    Policies (D346) work on the expanded tree. The other tools that
    offered this (TreeAge’s clones) were the model; PExEasy keeps the
    copy rule simple and visible in the names.
2.  Inserting a node (A09):
    [`pex_insert_node()`](https://pexeasy.ipen.page/reference/pex_insert_node.md)
    puts it after a node, with probability C in every strategy, and
    gives it the node’s branches. Results do not change. Node types do
    not exist in PExEasy (a decision is chosen by policies, a logic node
    is a condition, D346), so switching types is not needed.
3.  Risk profiles (A28): from pex_run()‘s paths (each end node’s
    probability and the payoffs along its path), each strategy’s
    distinct payoffs with their chance, cumulative chance and the chance
    above; the means equal the results’. A step plot of the cumulative
    profiles.

### D355. Simulation queues: priorities, a warm-up and costs of resources — Adopted

Item 136 of the survey’s gaps (D348).

1.  Priorities (C29): `seize(r, priority)` passes the priority to the
    engine’s attempt_block() (WARDEN’s resources already order their
    queues by it, lower first); a whole number, checked where written
    and as it runs. Pre-emption (a patient losing a unit to a higher
    priority) is not done: WARDEN’s resources never take a unit back,
    and D347 kept that (no patient loses a unit it holds).
2.  Warm-up (C32): `warmup` (years) in the settings of a simulation; the
    statistics of resources of units count from it: averages over the
    time after it, the largest values from it, the patients who joined a
    queue and the waits that ended after it. Patients’ costs and QALYs
    are not changed: a health-economic simulation counts every patient.
    Guidance on choosing its length is not given (the use over time is
    in the table).
3.  Costs of resources (K13): columns `cost_per_use` (each unit taken),
    `cost_in_use` (per unit in use per year) and `cost_per_unit` (per
    unit the resource has per year, used or not) of a resource of units;
    the base case’s use of the resources adds the units taken,
    unit-years in use and unit-years, and their cost, after the warm-up.
    Reported beside the results, not added to the patients’ costs, which
    the model’s outcomes count (adding both would count twice). Smoke
    check (beds, 300 patients, warm-up 1 year): 200 uses x 100 + 2,235.7
    unit-years in use x 3,650 + 12,196.8 unit-years x 500 = 14,278,757.

### D356. A presenter view, templates of one’s own, inputs from another model — Adopted

Items 129 and 130 of the survey’s gaps (D348).

1.  Presenter view (L23, L25, L26): a page *Present*: up to 8 parameters
    as sliders (the DSA range, else half to one and a half times the
    value; 0 to 1 for a value of 0; a probability kept within 0 and 1;
    gamma and lognormal values at least 0), the model run again 250 ms
    after a slider stops (debounced) with the results’ sentences, a
    table of costs, QALYs and ICERs and the frontier plot. The sliders
    change a copy: the model keeps its values until *Keep these values*
    (one step Undo takes back); *Back to the model’s values* moves the
    sliders back. Markov, partitioned survival and trees only (a
    simulation runs on demand). Questions that collect stakeholders’
    input (part of L26) are not done.
2.  Templates of one’s own (L14): kept in this browser (localStorage
    `pexeasy_templates`, as the versions of D344 are, and forgotten with
    them), offered under *Your templates* in *Start a new model*. Own
    pieces are covered by importing inputs from a kept template (a small
    model as a piece); sealed components are not done.
3.  Inputs from another model (D15):
    `pex_import_inputs(model, from, parameters, calculations, tables, replace)`:
    rows of the same name replaced (or kept), others added; a name of
    another kind in the two models refused; what the imported formulas
    need is left to the checks. The app’s dialog takes a model file or a
    kept template or version, with the names to import ticked.

### D357. A decision variable optimized — Adopted

Item 139 of the survey’s gaps (D348), the last of those Claude proposed.

`pex_optimize(model, parameters, lower, upper, strategy, objective, wtp, max_cost, n_grid)`:
one to three parameters; the objective is the strategy’s net monetary
benefit at the willingness to pay, its QALYs or its cost (minimized); a
budget (`max_cost`) excludes values that cost more. The model runs on a
grid (41, 15 or 7 points per parameter) in one pass of the engine (runs
as rows, as the PSA), then the grid’s best point is refined: Brent’s
method (optimize()) within one grid step on each side for one parameter,
L-BFGS-B within the bounds for more; the refined value is kept only when
it is no worse than the grid’s best, so a corner or a rough objective
cannot make it worse. A best value on a bound is flagged (the best may
lie beyond it). Cohort models and trees only: a simulation’s results
move with its random draws. Smoke check: a dose that lowers the risk of
death by exp(-0.5 dose) at a cost of 2,000 dose^2 per year gives
1.28601, against 1.286 on a grid of steps of 0.001. Not done:
constraints on outputs other than the cost, and objectives over the PSA
(expected net benefit under uncertainty).

### D358. More survival fits: effects on the shape, cure links and covariates, fixed values, interval censoring — Adopted

Items 155 to 158 (survey E19, E16, E24, E21), the first of the survey’s
other gaps picked after the user’s “Please work on more features, not
testing”.

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md):
`on_shape` names the group and covariates that act on each
distribution’s shape too (flexsurv’s `anc`): the shape of the Weibull,
Gompertz, log-logistic and gamma, the lognormal’s `sdlog`, the
generalized gamma’s and F’s `sigma` (one parameter per distribution, the
one users name with a group effect; the exponential has none). Not for
splines (their effects on gamma1 and up are another model). Cure models
take the `link` logistic, probit or log(-log) (not the identity, whose
cure fraction is not bounded) and `cure_covariates`; the likelihoods
work on the logit computed from log(theta) and log(1 - theta) whatever
the link, so no likelihood code changed. With covariates on the cure
fraction, the floor at 0.0001 (D111) watches each group’s cure fraction
at the covariates’ means, not each person’s, as extreme covariates can
give a person a tiny cure fraction at a true maximum. `fixed` and
`start` name a parameter (its own scale), `theta` (0 to 1) or a
coefficient as the curve’s parameter names end; a parameter that
centered covariates act on cannot be held (its value moves with them);
held estimates are fixed parameters of the curve, with no SE, and not
counted in the AIC; only the curves asked for take them. `time_upper`:
an event row whose upper time differs from its time is
interval-censored, log(S(time) - S(upper)) (a mixture’s (1 - theta)
times the distribution’s difference, a non-mixture’s difference of
theta^(1 - S)), the time may then be 0; not with splines or background
hazards; the plots and residuals take each interval’s middle. Smoke
checks against flexsurv 2.4 and flexsurvcure 1.3.3: group on the shape
of the Weibull, lognormal and generalized gamma on `bc` (log-likelihoods
-810.3090, -790.4402, -786.2172, equal); a covariate on the Weibull’s
shape (-811.4645, equal); probit and log-log cure (-805.5808, equal);
cure covariates with the logistic and probit links, mixture and
non-mixture (equal); a Weibull shape held at 1.2 (-815.8425, equal);
interval-censored Weibull and lognormal (-820.7388, -810.599, equal).
Found on the way: a name clash in the new starting values (the
lognormal’s start took an extra value); fixed before commit.

### D359. Survival curves and data: fractional polynomials, the general population, exported draws, reshaping, cure summaries, hazard tables, odds ratios, simulated data, curve combinations, series and dependence, multi-state checks, contrasts — Adopted

Items 159 to 170 (survey E57, E26, E47, E52, E55, E62, E68, E78, E73,
E75, E76, E35, E44, E38).

Fractional polynomial curves
([`tp_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md),
[`surv_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md)): log
h = b0 + b1 f(t, p1) + b2 g(t), the repeated power taking f(t, p1) log
t; the cumulative hazard is the hazard summed at the middles of equal
steps of at most `step` (default one unit of the curve’s time), as
fractional polynomial NMAs derive survival (Jansen 2011), rather than an
exact integral, which diverges at 0 for some powers and coefficients;
[`tp_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md) sums
over the cycle (one step per cycle when the cycle is the step),
[`surv_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md) from
0, so in a PSM `surv_from_tp(tp_fp(...))` is faster. Checked: p1 = 0, b2
= 0 gives the Weibull-type closed form to 1e-6 with step 0.001.
`apply_or_surv(S, or)` = S / (S + or (1 - S)), the proportional odds
curve.

`pex_general_survival(country, age, times, male_share)`: each sex’s
hazard constant through each year of age (the life table’s q), the last
age’s for ever; the group’s survival weighted by the shares at the start
(checked against the life table’s product to 1e-10).
`plot(fits, general =)` draws it dotted on the survival and hazard plots
(hazard per unit of the data); page 6a has a country, age and share of
men.

[`pex_export_curves()`](https://pexeasy.ipen.page/reference/pex_export_curves.md):
draws as the PSA draws them
([`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
of the curve’s parameters), a column per draw; CSV or workbook
(`.pex_xlsx`).
[`pex_multistate_data()`](https://pexeasy.ipen.page/reference/pex_multistate_data.md)
/
[`pex_pfs_os_data()`](https://pexeasy.ipen.page/reference/pex_multistate_data.md):
a progression-free event at the time of death is death without
progression; progression at the last follow-up adds no progressed row.
[`pex_hazard_table()`](https://pexeasy.ipen.page/reference/pex_hazard_table.md):
-log ratio over the width, smoothing by a centred moving average
weighted by width.
[`pex_simulate_survival()`](https://pexeasy.ipen.page/reference/pex_simulate_survival.md):
inverse transform on a log-spaced grid of the curve to `max_time`,
uniform accrual, administrative and exponential censoring; refitting
4,000 people recovered a Weibull’s shape 1.18 and scale 6.07 (true 1.2,
6). Cure summaries and contrasts as types of
[`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)
(difference, ratio, rmst, rmst_difference, quantile), draw by draw, so
standardized curves give marginal contrasts with intervals; the cure
fraction column no longer shows as a profile. Curve combinations:
`pex_add_curve_scenarios(model, curve, ...)` takes several averages and
adds every combination but the base case’s. Series:
`pex_fit_distribution(data.frame)` fits each numeric column (complete
rows) with Spearman correlations;
[`pex_set_rank_correlations()`](https://pexeasy.ipen.page/reference/pex_set_rank_correlations.md)
writes them as `kind = "rank"` through
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
(its checks). Multi-state: the Aalen-Johansen estimate counts each
person in a state once (the rows of the first move out of it) and starts
from those entering at time 0;
[`pex_check_multistate()`](https://pexeasy.ipen.page/reference/pex_aalen_johansen.md)
interpolates the model’s trace at the data’s times (the data’s unit
given);
[`pex_cumulative_incidence()`](https://pexeasy.ipen.page/reference/pex_aalen_johansen.md)
integrates S dH_k on 2,000 steps from the moves’ curves of lowest AIC.
Smoke check: with exponential rates 0.3 and 0.1 out of Well, the
estimate of Well at about 3 years is within sampling error of exp(-0.4
t), and the cumulative incidence of illness by 5 years 0.640 against
0.648.

### D360. Uncertainty and value of information: EVPPI methods, calculations as inputs, variance VOI, metamodels, stress test, nearest correlation, antithetic pairs, PSA subsets, joint bootstrap, MCMC plots, optimization over the PSA, constraints — Adopted

Items 171 to 182 (survey I08, I09, I29, H51, G18, G11, H16, H30, K10,
K11, L49, H19, H21, F06, F07, J18).

EVPPI: `method = "linear"` (lm.fit of each strategy’s INB on the group’s
parameters) and `"binning"` (Strong and Oakley 2013: samples sorted by
the parameter, round(sqrt(n)) groups by default, each group’s means as
fitted values; single parameters only); neither has standard errors.
Smoke check on hiv (2,000 samples, WTP 6,300): regression 677.2, 400.7,
251.3; binning 682.5, 408.9, 269.3; linear 677.2, 400.7, 242.8.
Calculations as inputs: computed for every sample from its parameters at
cycle 1 (`.pex_base_env(values =)`), refused if they differ at cycles 2,
3, the middle or the last (`rr` of hiv, which holds for 2 cycles, is
refused); EVPPI, the drivers’ regression, the variance VOI and the
metamodel take them.
[`pex_evppi_variance()`](https://pexeasy.ipen.page/reference/pex_evppi_variance.md):
Var(E\[Y\|theta\]) by the same regressions (Jackson et al.).
[`pex_metamodel()`](https://pexeasy.ipen.page/reference/pex_metamodel.md):
fitted NMB per sample for one (smooth) or two (tensor) inputs; the plot
of two shows samples colored by the best strategy rather than a gridded
surface, as the fits give values at the samples only.
[`pex_stress_test()`](https://pexeasy.ipen.page/reference/pex_stress_test.md):
each parameter’s quantiles at p and 1 - p from its distribution
(`.pex_quantile()`), its worst end the one that lowers the INMB alone,
all worst together and all best together, two engine passes;
distributions of their own only (not fixed, samples or Dirichlet
shares).
[`pex_nearest_correlation()`](https://pexeasy.ipen.page/reference/pex_nearest_correlation.md):
Higham’s alternating projections with Dykstra’s correction, eigenvalues
floored at 1e-6, diagonal 1. Antithetic: ceiling(n/2) rows of uniforms
each followed by 1 - u before the copula, so normal scores mirror;
`.pex_psa_draws()` counts ceiling(n/2) per parameter.
[`pex_psa_subset()`](https://pexeasy.ipen.page/reference/pex_psa_subset.md):
every per-sample matrix or array of the PSA cut to the rows.
`pex_bootstrap_fit(also =)`: every endpoint refitted on each resample;
one failing endpoint drops the resample. MCMC: the chains (after
burn-in) kept as `mcmc$chains`; trace with R-hat, mean autocorrelation
to lag 50. `pex_optimize(psa =)`: each grid value run with every sample,
the mean cost and QALYs; dose example: 1.2586 over 200 samples against
1.2860 at the base values; the frontier is the grid’s non-dominated
points by cost.
[`pex_best_strategy()`](https://pexeasy.ipen.page/reference/pex_best_strategy.md):
max NMB among strategies within `max_cost` and above `min_qaly`, base
case or share per PSA sample (with the share where none is allowed).

### D361. Trees: best policies, decision rules, node kinds and diagram options (items 183-186) — Adopted

Batch 13 of the survey’s other gaps. (1)
[`pex_best_policy()`](https://pexeasy.ipen.page/reference/pex_best_policy.md)
builds the policies with
[`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md),
runs them once and keeps, per original strategy, the policy with the
highest NMB (or QALYs, or least cost); the reduced tree is the diagram
with `reduce = TRUE`, which hides branches whose probability is written
as 0 (the unchosen branches of a policy) and everything after them. (2)
[`pex_decision_rules()`](https://pexeasy.ipen.page/reference/pex_decision_rules.md)
works on the paths of the base case: expected, worst, best and largest
regret over the end nodes that anyone reaches (strategies share the
tree, so end nodes play the part of states of nature); the certainty
equivalent uses the exponential utility, CE = -R log(sum p exp(-x/R)),
shifted by the worst outcome against overflow. Trees with summation
nodes are refused, as by
[`pex_risk_profile()`](https://pexeasy.ipen.page/reference/pex_risk_profile.md):
their path weights are not chances. (3) Node kinds in a new `kind`
column of `nodes`: blank (chance), `sum` (every branch happens, its
probability a multiplier, blank 1, negative refused as it runs, C
refused by the checks) and `label` (exactly one branch, taken by
everyone; a probability written for it is ignored with a warning). The
engine multiplies reach by the multipliers, so values below a summation
node count as many times as it says, for example events per person. (4)
Diagram options: `collapse` (nodes whose subtrees are hidden, drawn with
a plus), `reduce`, `labels = "description"` with
[name](https://github.com/christopherkenny/name) replaced by the base
value of a parameter or calculation (from `.pex_base_env()`). Zooming
the diagram was already possible by the browser; a drag-to-zoom of plots
is item 204. Smoke checks only.

### D362. Cohort, simulation and data tools (items 187-195) — Adopted

Batch 14 of the survey’s other gaps. (1)
[`pex_lifetime_horizon()`](https://pexeasy.ipen.page/reference/pex_lifetime_horizon.md)
runs the model over `max_years` (cycles doubled until the cycle times
reach it, so cycles that change length work) and takes the first cycle
at which the largest share alive among the strategies is below the
threshold (1% by default): a stopping rule that makes a lifetime horizon
a number; `set = TRUE` writes `n_cycles`. (2) The base case of a
simulation keeps each resource’s log of changes as `resource_log`;
[`pex_resource_use()`](https://pexeasy.ipen.page/reference/pex_resource_use.md)
averages it over periods weighted by time, with the step in effect at
each period’s start. (3) `leave_queue(resource)` (reactions only)
removes the patient from the queue with the engine’s
`attempt_free(remove_all = TRUE)` when the patient waits and holds no
unit, and returns TRUE; patience is the model’s own event (set when the
patient queues), as WARDEN’s engine has no timers of its own; the log
counts `left_at`, and the summary `left_queue`. (4)
[`pex_patient_statistics()`](https://pexeasy.ipen.page/reference/pex_patient_statistics.md)
reads `results$patients`: mean, sd, se, median, min, max, percentiles
`pNN` (type 7) and shares above or below values. (5)
[`pex_carbon_footprint()`](https://pexeasy.ipen.page/reference/pex_carbon_footprint.md):
emission factors per unit of currency by cost category times
undiscounted costs (environmentally extended input-output), discounted
on request. (6)
[`pex_transition_counts()`](https://pexeasy.ipen.page/reference/pex_transition_counts.md)
pairs consecutive visits of each patient;
[`pex_add_transition_counts()`](https://pexeasy.ipen.page/reference/pex_add_transition_counts.md)
writes `p_<from>_<to>` with `dist = "dirichlet"` and groups
`from_<state>` (counts plus an optional prior), a single destination as
1, and a state no one left (death) as absorbing unless the model has its
transitions. (7)
[`pex_fit_mlogit()`](https://pexeasy.ipen.page/reference/pex_fit_mlogit.md)
maximises the multinomial logit per starting state by BFGS with the
analytic gradient and gives the inverse of the analytic information as
the covariance; it matched nnet::multinom to 8 digits on simulated data
(coefficients, log-likelihood 700.2073, standard errors).
[`pex_add_mlogit()`](https://pexeasy.ipen.page/reference/pex_add_mlogit.md)
writes coefficients as normal parameters with their covariance
(pex_set_covariance), covariates as fixed `x_<name>` at a profile,
linear predictors as calculations, transitions as the softmax with the
reference by C. (8)
[`pex_forecast()`](https://pexeasy.ipen.page/reference/pex_forecast.md):
lm on the identity, log or logit scale with prediction intervals. (9)
Tables have a column `by`: each value a table of its own,
`lookup(table, x, by)` matching `by` exactly; every place that builds
tables passes it, and
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
keeps the other tables’ columns. Smoke checks only.

### D363. App: animation, run on demand, watch window, tints, stepping, charts, templates, precomputed results, zoom, clinic example, developer guide (items 196-206) — Adopted

Batch 15 of the survey’s other gaps. (1) The state diagram takes
`shares` (a row of the trace): a second line with the share and a box
filled from the bottom; the results page’s card has a slider with
Shiny’s animation and Previous/Next buttons (items 196, 200). (2) Run on
demand (item 197): a checkbox in the Status panel; then base_run()
returns the structure checks with `on_demand = TRUE` and no results
until Run, whose run is kept with its model (`cohort_res`), as a
simulation’s run is; messages say Press Run. (3) The watch window (item
198) is in the Status panel, which stays in view on every page: chosen
parameters’ and calculations’ base values (`.pex_base_env()`) and each
strategy’s cost and QALYs. (4) Tints (item 199) by CSS: formula inputs,
the value cell of rows whose `dist` is not fixed (the grid sets
`data-dist` on each row and on change), and results tables; transparent
colors read in dark mode too; a key on the parameters page. (5) Stepping
through a patient’s events (item 200): Previous, Next and All events
show the first k rows of Follow patient. (6) The chart builder (item
201):
[`pex_chart_data()`](https://pexeasy.ipen.page/reference/pex_chart_data.md)
and [`pex_chart()`](https://pexeasy.ipen.page/reference/pex_chart.md)
(base graphics through `.pex_frame()`, with readouts), a card on the
results page. (7) Templates (item 202):
[`pex_fill_template()`](https://pexeasy.ipen.page/reference/pex_fill_template.md)
with placeholders `{what:argument}`; unknown ones are left and listed.
(8) Precomputed results (item 203):
[`pex_precompute()`](https://pexeasy.ipen.page/reference/pex_precompute.md)
runs the combinations in one vectorized engine call (at most 10,000) and
writes CSV or an HTML page grouped by the first parameter in `<details>`
sections, with a CSP that allows no scripts. (9) Zoom (item 204): every
app plot with a readout gets Shiny’s brush and double-click; the box’s
ranges are applied through
[`pex_plot_frame()`](https://pexeasy.ipen.page/reference/pex_plot_frame.md)
while that plot draws, so every plot drawn with `.pex_frame()` zooms.
(10) The clinic example (item 205): arrivals over a week on the
analysis’s clock, three doctors (a parameter, so a scenario can have
four), patience of an hour with `leave_queue()`, nurse triage resolving
30%. (11) A developer guide article (item 206). Smoke checks only: usual
care 67 of 1,400 patients left unseen and nurse triage 10; mean waits
19.5 and 3.7 minutes.

### D364. Survival fits: Bayesian fits, poly-Weibull, distributions of one’s own, right truncation, competing risks mixtures, MCMC diagnostics (items 147, 209, 210, 211, 216, 226) — Adopted

Batch 16, the first of the survey’s gaps the user chose on 26 December
2026 (“Build all of recommended, optional, and large”).

1.  Right truncation (item 211): `truncation` names a column of times;
    each person’s contribution is divided by F(R) = 1 - S(R), from the
    same entry-survival helper as delayed entry (`.pex_entry_logS()`);
    `Inf` is no truncation; the likelihood then takes the
    person-by-person path. Not with splines. The test compares
    flexsurv’s `rtrunc`.

2.  Poly-Weibull (item 209): S = exp(-(t/b1)^a1 - (t/b2)^a2), four
    parameters on the log scale,
    [`tp_polyweibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)/[`surv_polyweibull()`](https://pexeasy.ipen.page/reference/pex_survival.md).
    Not in the default list (its two hazards are often not identified:
    the breast cancer data collapse it to one Weibull, which the fit
    reports as no maximum). Starts: the Weibull’s shape split by
    exp(+-s), each half the cumulative hazard at the median, s = 0.5, 1,
    1.5, 0.25, the best kept; the smaller shape first unless values are
    held. Groups, covariates, cure, shape effects, background hazards
    and external survival give a note (“fit it to each group’s rows
    alone”) instead of a fit: one location parameter cannot carry a
    group effect on both hazards.
    [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
    takes it from published parameters.

3.  Distributions of one’s own (item 210):
    `pex_survival_distribution(name, cumhaz, start, positive, location, hazard, label)`.
    The cumulative hazard is a formula of `t` and the parameters checked
    by the formula sandbox; the hazard is
    [`stats::D()`](https://rdrr.io/r/stats/deriv.html) of it when D can
    take it and the result passes the sandbox, else central differences.
    `pex_fit_survival(custom = )` adds them to local copies of the
    fitter’s tables (`.pex_mle_dists`, `.pex_mle_logfs`,
    `.pex_mle_fit_order`), so every path of the fitter (groups,
    covariates on `location`, fixed and start values, entry, truncation,
    interval censoring) works for them; cure, shape effects, background
    and external survival give a note. The curve’s formulas are the
    cumulative hazard written out (substitute(), each value in
    parentheses): exp(-H(t)) and 1 - exp(H(t) - H(t + h)); its hazard
    plot differentiates log S numerically. A Weibull written by hand
    gives the built-in fit’s log-likelihood, estimates and standard
    errors.

4.  Bayesian fits (item 147): `bayes = TRUE` or a list (draws 2000, burn
    1000, chains 2, seed 1, prior_sd 10, prior by estimate name).
    Random-walk Metropolis on the free estimates with proposals from the
    maximum likelihood covariance (eigen root), scale tuned by
    Robbins-Monro steps to 0.25 acceptance in the burn-in; chain 1
    starts at the MLE, the others at draws from its normal
    approximation. Values are posterior medians (invariant to the log
    scale), standard errors and correlations the posterior’s, and the
    draws (`samples`) become a set of samples named after the curve when
    [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
    adds it, so the PSA draws the posterior jointly. DIC = 2 D-bar -
    D(posterior mean). Refused with `weights` (no posterior from a
    weighted likelihood); spline curves stay maximum likelihood. The
    random state is put back after.

5.  MCMC diagnostics (item 216): split R-hat (each chain halved) and the
    effective sample size by Geyer’s initial positive sequence (BDA3,
    11.4-11.5);
    [`pex_mcmc_diagnostics()`](https://pexeasy.ipen.page/reference/pex_mcmc_diagnostics.md)
    reads a Bayesian curve, an MCMC calibration (`x$mcmc$chains`) or an
    array; calibration keeps its own Gelman-Rubin R-hat in its info.

6.  Competing risks mixture (item 226):
    [`pex_fit_competing()`](https://pexeasy.ipen.page/reference/pex_fit_competing.md):
    shares by multinomial logit (log odds against the first cause), each
    cause’s distribution on flexsurv’s scales, started from the shares
    of the events and each cause’s distribution fitted to its own event
    times; censored rows add log sum of pi_k S_k. Parameters
    `<name>_<cause>_logodds` and `<name>_<cause>_<parameter>`; formulas
    per cause; shares’ 95% intervals from 10,000 draws of the log odds.
    No groups or covariates (fit each group). Its class is its own;
    [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
    takes it.

### D365. Best policies of Markov models: Markov decision processes (item 146) — Adopted

The user chose the plain Markov decision process on 26 December 2026
(“It looks very relevant … this is an option, not forced, right? So why
not build it?”); POMDPs and reinforcement learning were deferred (item
262).

1.  Actions are the model’s strategies: choosing a strategy in a state
    for a cycle brings that state’s row of its transitions and its
    values for the cycle, applied to everyone who starts the cycle
    there, the values at the cycle’s end (the within-cycle correction)
    included. So the policy needs no new model sections and every model
    with two or more strategies can be solved.

2.  The rewards come from the engine itself:
    `.pex_engine(keep_rewards = TRUE)` (one run, Markov, no tunnels)
    keeps, per strategy and cycle, the matrix and the cycle’s discounted
    cost and QALYs per person starting it in each state, computed by the
    engine’s own occupancy, entry values, cost categories (with their
    weights), population utilities and discounting applied to one person
    in each state (a cycle’s values are linear in its starting shares),
    and the values at the start per state. A policy that follows one
    strategy throughout reproduces the engine’s results (`check`: 7e-12
    on the HIV model, 6e-11 on Sick-Sicker).

3.  Backward induction: Q\[s, a\] = net benefit of a’s cycle in s + a’s
    row times the next cycle’s values (the start values of a added in
    cycle 1); the best in each decision state, ties (within 1e-9
    relative) to `default`; states without a choice follow `default`.
    The margin to the next best is kept. The values are counted from the
    starting shares of `start`.

4.  Tunnels (time in a state) are refused for now: the policy would need
    the expanded states. Partitioned survival models, trees and
    simulations are refused (no transitions to choose between).

5.  The app’s card is shown for Markov models only, like the optimizer
    it is not part of the report or the R script. Smoke checks: HIV at
    20,000 per QALY, combination therapy in the first two cycles (after
    them the strategies are the same); Sick-Sicker at 100,000, both
    treatments while Sick, none once Sicker, treatment A in Healthy (for
    those who fall sick within the cycle), a gain of 119,478 per person
    over strategy B.

### D366. Formulas, parameters and distributions: matrix functions, Weibull from a probability, vectors, wide tables, copulas, shifted and combined distributions, the PSA’s generator (items 208, 212, 224, 225, 227, 230, 231, 232) — Adopted

Batch 17 of the survey’s gaps chosen on 26 December 2026.

1.  Simulation formulas (item 208): base R’s solve, det, chol,
    crossprod, tcrossprod, outer, rowSums, colSums and kronecker join
    the allowed functions; mat_pow(M, k) (repeated squaring) and
    pick_value() are put among each run’s inputs (common_all_inputs), as
    the resources’ helpers are, so they work without the package
    attached; both names are reserved.

2.  tp_weibull_prob(time, cycle_length, p, period, shape) and
    surv_weibull_prob() (item 212): scale = period / (-log(1 -
    p))^(1/shape), so S(period) = 1 - p; shape 1 is the constant rate.

3.  Vectors (item 224): pick_value(i, …) rather than a new kind of
    parameter: each element stays a parameter with its own distribution,
    DSA range and source, and the formula language needs no indexing.
    The position is a whole number of at least 1, the last value past
    the end. Named pick_value, as dplyr exports pick().

4.  Wide tables (item 225): pex_add_wide_table() adds one table per
    value column, \_, rather than text keys in formulas (formulas take
    no text but waning_hr’s type).

5.  Copulas (item 227): the correlations’ kind takes “clayton”, “gumbel”
    and “frank”, the value Kendall’s tau; the parameters they link form
    groups (one kind and one tau each, checked), drawn by Marshall and
    Olkin’s algorithm from the PSA’s own uniforms (E = -log(1 - u)) and
    a frailty per sample drawn after them (gamma; positive stable by
    Kanter’s representation; logarithmic series), so that the other
    parameters’ draws are unchanged; a Frank pair with negative tau by
    the conditional inverse. Clayton and Gumbel take only positive tau.
    The setting psa_copula = “t” (psa_copula_df, 4) divides the normal
    scores of the normal and rank correlations by sqrt(chi-squared /
    df), one per sample drawn after the uniforms. pex_fit_copula() fits
    the five copulas to two variables: parameters from Kendall’s tau
    (Gaussian and t rho = sin(pi tau / 2), t df by profile over 1 to
    30), pseudo-log-likelihoods on ranks / (n + 1), AIC. Smoke:
    Kendall’s tau 0.498, 0.492, 0.499 for target 0.5; -0.398 for -0.4.

6.  Shifted distributions (item 230): new distributions shiftedgamma and
    shiftedlognormal: min plus a gamma (mean value - min, SE) or a
    lognormal (median value - min, log-scale SE); in the quantile, CDF,
    density, value checks, interval-to-SE note, methods and report. Not
    in the distribution calculator.

7.  Combined distributions (item 231): pex_add_combined_distribution()
    draws a mixture (weights), a sum, a splice (two parts cut at `at`
    through their distribution functions, with weights) or a compound
    sum (a Poisson number of the first part’s draws, the Poisson’s mean
    drawn from the second part) n times and keeps them as the
    parameter’s set of samples (pex_set_samples(value = “mean”)), adding
    the parameter if needed. No new distribution kind in the parameters
    table.

8.  The PSA’s generator (item 232): the setting psa_rng (R’s RNGkind
    kinds) is set before the seed in pex_sample_parameters() and the
    session’s kind and state are put back after. Simulations keep their
    generator. Settings missing from older files read as the defaults.

### D367. Engine and analyses: exact time in each state, optimizer limits, table versions in the DSA, a node’s value of information, logic nodes, a stopping rule (items 207, 213, 215, 217, 219, 220) — Adopted

Batch 18 of the survey’s gaps chosen on 26 December 2026; item 216 (MCMC
diagnostics) was built in batch 16.

1.  The exact time in each state (item 207): the correction “exact”,
    only with transitions = “rates” (checked): with A = Q h, the
    engine’s Taylor series with scaling and squaring computes exp(A) and
    phi1(A) = sum A^k / (k + 1)!, doubled as phi1(2A) =
    phi1(A)(exp(A) + I) / 2 (.pex_rates_expm_phi()); the cycle’s
    occupancy is the start of the cycle’s shares times phi1, the average
    of exp(Q s) over the cycle. Computed wherever the rates’ exponential
    is (static rows, rows that change by cycle, cycles that change
    length, the general population’s floor). Discounting stays per
    cycle. The three-state illness-death model gives the analytic QALYs
    to ten digits at cycle lengths 0.5, 1 and 3. Methods, report and
    checklist describe it; microsimulation of Markov models refuses it
    as it refuses Simpson’s rule.

2.  Optimizer limits (item 213): limits = list(name = c(lowest,
    highest)) for cost, qaly, ly, inc_cost, inc_qaly, inc_nmb (against
    the comparator, at wtp); values breaking one are infeasible, as over
    the budget; with PSA samples, the means.

3.  Table versions in the DSA (item 215): tables = list(name = c(low,
    high)) multiplies all the table’s values (both keys); each version
    is a run of its own model (the tables are not parameters of the run
    matrix), its rows named “table ” in the runs and the tornado; a
    version that cannot run is refused with the table’s name. The app’s
    DSA card reads “name low high; …”.

4.  A node’s value of information (item 217): pex_tree_node_voi() runs
    the tree once per outcome with its branch probability 1 and the
    others 0 in every strategy; p_b from the base case’s shares reaching
    the node and its branches (keep_cycles’ reach), which must agree
    across the strategies that reach it, else refused (the outcome would
    not be one fact). Value = sum p_b max_s NB_s(b) - max_s sum p_b
    NB_s(b). Only plain chance nodes.

5.  Logic nodes (item 219): kind “logic”, two or more branches; each
    branch’s probability formula is a condition (non-zero holds), C is
    otherwise; the engine takes the first that holds per run, and stops
    with a message naming the run when none does. The diagram marks the
    node ? and shows Condition: in place of Probability.
    pex_tree_policies’ note on conditions by ifelse stays valid.

6.  A stopping rule (item 220): pex_lifetime_horizon(condition = )
    evaluates a formula of the shares in the states (names made
    syntactic by make.names), alive, time and cycle at each cycle
    boundary, through the formula sandbox; the horizon is the first
    boundary where it holds in every strategy.

### D368. Data and statistics: regressions into models, statistics and tests of a table, smoothing and ARIMA forecasts, EVSI designs of one’s own, SMAA, results as JSON (items 214, 228, 229, 233, 234, 235) — Adopted

Batch 19 of the survey’s gaps chosen on 26 December 2026.

1.  Regressions (item 214): pex_fit_regression() calls stats::glm()
    (gaussian, binomial, poisson; exposure as log offset; weights),
    refusing missing values in the columns used, outcomes not 0/1 for
    logistic and non-counts for Poisson, and inestimable coefficients;
    glm’s warnings are passed on with the function’s name. A formula
    given as text goes through a whitelist (names, numbers, ~ + - \* : /
    ^ ( ), I, log, exp, sqrt) before it is evaluated, as it may come
    from the app; the app builds its formula from the chosen columns’
    names, never from text. pex_add_regression() writes b\_ *(normal,
    SE, covariance by pex_set_covariance()), x* *fixed at the profile’s
    design values (model.matrix of the profile, factor levels from the
    fit), eta* and = the inverse link (identity, 1 / (1 + exp(-eta)),
    exp(eta)); a linear regression adds sigma\_. A numeric column that
    enters the regression only as itself may take a formula of the
    model’s inputs (such as start_age + time) in place of x\_;
    transformed or interacting columns must have numbers.

2.  Statistics and tests (item 228): pex_describe_data() and
    pex_test_data() (base stats; auto choice by the columns’ types;
    Fisher’s test of tables larger than 2 x 2 by 10,000 simulated tables
    with seed 1, the session’s random numbers restored). App: an
    accordion panel on the parameters page (R/pex_app_data_f.R) reading
    a CSV file or pasted text through the uploads’ reader
    (.pex_read_data_file()), with the summary, correlations, a test, and
    a regression added with the data’s means and most common values as
    the profile.

3.  Forecasts (item 229): pex_forecast(method = “smoothing”) is
    stats::HoltWinters(gamma = FALSE) with its prediction intervals;
    “arima” is stats::arima(order, xreg = years), predictions with
    newxreg and normal intervals. Both need equally spaced years and
    forecasts on the same spacing, and work on the scale given (natural,
    log, logit).

4.  EVSI designs of one’s own (item 233): design may be a
    function(inputs, n) of the PSA’s samples (a data frame of every
    parameter) returning one number per sample or two columns; the
    regression method only (smooth of one, tensor of two; the two-column
    case needs the samples a two-dimensional fit needs); the function’s
    random numbers start at the same state for every size when a seed is
    given (the state past the study’s uniforms, as the standard errors’
    draws). Results carry design “own” and are accepted by the report,
    methods and ENBS (one group of n people).

5.  SMAA (item 234): pex_smaa() draws weights uniformly on the simplex
    (normalized exponentials), sorts them to an order of importance (the
    ordered criteria take the largest weights; the others share the rest
    at random) and keeps those within intervals by rejection; exact
    weights only with uncertain performance (normal draws per option and
    criterion). Values follow pex_mcda()‘s linear scale from the
    options’ (mean) worst to best, without cutting draws beyond it;
    given worst and best are cut at 0 and 100. Outputs: rank
    acceptability, central weights, confidence factors; print and plot
    methods; the app’s MCDA panel adds weights that are any, in the
    order of those given, or within a percentage of them.

6.  Results as JSON (item 235): pex_write_results_json() writes the
    workbook’s tables (.pex_xlsx_sheets() without the sheet size limit)
    with format, version, model, type, written and each table’s
    description, rows as objects, null for missing and non-finite
    values; the app downloads it beside the workbook.

### D369. Simulation: clock units and start dates, group sessions, joined simulations, animated states, cluster plans, run-time profiles, rules on the event diagram (items 221, 222, 223, 240, 241, 242, 243) — Adopted

Batch 20 of the survey’s gaps chosen on 26 December 2026.

1.  Clock units and start dates (item 221): pex_settings(time_unit) for
    simulations (years by default; months 12, weeks 365.25/7, days
    365.25 units a year, .pex_unit_per_year). The engine runs on that
    clock: the discount rates passed to it are (1 + r)^(1/k) - 1,
    parameters with a unit are scaled to the clock (durations f/y, rates
    f\*y, y the years per clock unit, .pex_par_scale()), and after each
    run .pex_des_clock_years() turns the results into years: event
    times, arrival, life years and the util_ongoing outcomes divided by
    k (total_qalys reduced by the excess of the ongoing parts only, per
    run and per patient), instant and cycle QALYs and all costs
    unchanged. Results by year, survival and the trace of states then
    read years. Refused for cohort models and with resources of units
    (their statistics are in years). A day clock reproduces a year clock
    exactly (smoke check). start_date (year-month-day, any model) adds a
    date column to pex_by_year() and the app’s tables by year: whole
    years by the calendar, parts of years as 365.25 days.

2.  Group sessions (item 222): resources of kind “sessions”: expression
    = places per session (whole, at least 1, per run), schedule =
    “interval” or “interval; first” in the clock’s unit. The sessions
    are a shared_input in constrained mode whose value holds seats,
    interval, first and the bookings per session; book_session(g) in a
    reaction (event-only) calls .pex_book_session(g, curtime), which
    books the first session at or after the current time with a free
    place and returns its time; with patients who arrive over time the
    booking uses the analysis’s clock and the time returned is the
    patient’s (.pex_des_since_arrival()). Needs constrained (checked),
    so patients book in the order of their events. Chosen over waking
    queued patients when a group fills, which the engine cannot do for
    other patients’ events.

3.  Joined simulations (item 223): pex_join_simulations(a, b, prefixes,
    shared, utility) prefixes every name of each model (parameters,
    calculations, tables, items, events, resources, outcomes, set
    targets, patient data), rewrites formulas with
    .pex_rename_symbols(event_calls = TRUE), binds the sections, keeps
    a’s settings (constrained if either is), and drops scenarios,
    subgroups, budget and calibration rows. utility = “product” needs
    one ongoing QALY outcome in each: they become kind other and
    qaly_joint = their product is an item and is set after every event’s
    reactions; “sum” keeps them. Names in shared keep a’s definition.

4.  Animated states (item 240): a slider (with play) over the state
    trace’s times draws boxes of the states filled by their shares
    (.pex_state_shares_svg()), under the trace plot of a simulation.

5.  Cluster plans (item 241): cores = “plan” runs
    run_sim_parallel(use_plan = TRUE), which leaves the session’s future
    plan as it is (a cluster, say), with as many chunks as
    future::nbrOfWorkers(); refused for cohort models and on the web.

6.  Run-time profiles (item 242): .pex_eval() times each formula when
    .pex_timer\$on (one test otherwise); pex_profile() runs the base
    case with it on, and optionally a PSA. A simulation’s event formulas
    run inside the engine and count as its time.

7.  Rules on the event diagram (item 243): rules = TRUE writes the items
    each event sets under it (cut at 26 characters) and each rule, item
    = formula (if condition), in its hover text; the app’s diagram card
    has a checkbox.

### D370. App and sharing: a Present page designed by the modeler, its buttons and questions, sealed parts, more pieces, a formula debugger, who kept each version (items 218, 236-239, 244, 245) — Adopted

Batch 21 of the survey’s gaps chosen on 26 December 2026.

1.  Present page (items 218, 238, 239): a model part `present` (kind,
    name, label, min, max, step, choices; kept in the file, no result
    uses it, so it is in the results-neutral lists) edited as a grid on
    Build \> 8. Check. When it has rows the Present page shows them in
    order in place of the parameter picker: text paragraphs, sliders of
    parameters (blank lowest and highest: the parameter’s DSA range, as
    before), buttons and questions. A button named psa runs
    pex_run_psa() of the shown values (its samples in the column max,
    500 by default, at least 10, seed 1) and shows its acceptability
    curve; a button named after a scenario switches it on and off
    (.pex_apply_changes() of .pex_scenario_rows()), and the sliders
    apply on top of it. A question with choices separated by ; is
    answered by choosing, else in a box; Save the answers writes
    question, answer, model and time to a CSV file. The checks of the
    part are warnings (it changes no result): an unknown kind, an input
    that is not a parameter, a lowest not below the highest, a step not
    above 0, a button that is neither psa nor a scenario, a text or
    question without words. A link `#present=<payload>` (the same
    payload as \#model=) opens the model on the Present page and hides
    Build, Results, Sensitivity and Save and export for that visit; Save
    and export shows it under the model’s link with its own copy button.
    The hidden pages are hidden, not locked: the session is the user’s
    own, so this is a simpler view, not access control.

2.  Sealed parts (item 236): a model part `sealed` (section, name,
    content, by, note): pex_seal() keeps the canonical JSON of what it
    seals (the named rows of a section whose rows have names, else the
    whole section, or the settings) and pex_seal_status() compares it
    with the model now (unchanged, changed, removed). The app’s
    set_model() refuses a change that breaks a seal unchanged before
    (opening a file is not refused), with a note naming the parts, and
    the Check page has a panel to seal, unseal and list. pex_validate()
    warns of seals broken in R or in the file. pex_import_inputs()
    carries the seals of the parameters, calculations and tables it
    imports, so sealed pieces stay sealed in templates and other models.
    The copy is text, not a hash: exact, readable, and a seal guards
    against mistakes, not against someone who edits the file (said in
    the help).

3.  More pieces (item 237), each refused if it adds errors:
    pex_add_screening() (Markov; every strategy’s initial shares set:
    screened strategies prevalence x sensitivity found, the rest missed;
    others all missed; tests and false positives counted at the start,
    per person starting in each state, in the cost category screening);
    pex_add_stopping_rule() (Markov or partitioned survival; on\_ = 1
    until the cycle whose middle passes `at`, then the share who
    continue; the strategy’s values in the chosen cost categories
    multiplied by it; a hazard ratio replaced in every formula by on x
    hr + (1 - on), the cohort’s average ratio, Markov only, as for
    waning); pex_add_tunnel() (Markov, probabilities only: in the
    cycles’ last, cycle_in_state \>= n, the stay goes to the target;
    with the stay as the complement C the target takes 1 minus the other
    exits, else the stay becomes 0 and the target gains it;
    max_cycle_in_state raised to n). D345’s “no tunnel piece” stands
    corrected: the piece writes the time-in-state formulas for the user.

4.  Formula debugger (item 244): pex_formula_parts(model, formula,
    cycle, cycle_in_state, values): the whole formula, then each call
    and each name of the model it uses, in writing order, with their
    depth and value at the cycle (.pex_base_env() gains in_state, so
    calculations that use time in state follow it); numbers written in
    the formula are not listed; Markov, partitioned survival and trees
    (no cycle); simulations refused (their formulas are their patients’
    own). Under the app’s formula over time: a cycle and a cycle in the
    state, and a table of the parts.

5.  Who kept each version (item 245): the versions box takes a name,
    kept with the version in this browser (localStorage, with the time)
    and remembered for the next visit (pexeasy_author; forgotten with
    the versions); a table lists the versions, who kept each, when, and
    how many rows changed from the version before (pex_changes());
    comparing with a version names who kept it.

Smoke checks only: the designed page’s sliders change the results, the
scenario button changes the table, the PSA button runs 200 samples, the
answers download; the Present link opens its model; a seal survives a
file round trip, flags a changed price, refuses the app’s change and
lets it after unsealing; screening, stopping and tunnel pieces run on
sick_sicker and hiv (the stopping rule lowers the combination’s cost,
the tunnel lowers QALYs); the parts of a formula equal the formula over
time at the cycle; the versions table names Ann and Bo with 1 change.

### D371. Large projects: pre-emptive resources and the priority order, cohort then simulation, a tree in front of a Markov model, a simulation from an event log, units through formulas (items 246-250) — Adopted

Batch 22, the last of the items chosen on 26 December 2026 (recommended,
optional and large).

1.  Priority order, a correction found while building pre-emption:
    WARDEN’s compiled queue (resource_constrained.cpp) serves larger
    priorities first (its comparator, its own tests and the jump to the
    front by the largest priority plus one agree), while WARDEN’s
    seize() help, PExEasy’s D355 and the app’s help say lower numbers
    first, and PExEasy passed the priority unchanged. PExEasy’s models
    keep the documented order: .pex_res_seize() passes minus twice the
    priority (.pex_res_rank()); the help of WARDEN’s seize() now says
    what its queue does (input_f.R notice, inst/COPYRIGHTS). Models that
    use priorities now serve them as documented; their results change.

2.  Pre-emption (item 246), in R around the compiled queue, with no
    change to it: a resource’s column preempt; the event whose reactions
    release the resource (one, checked) ends a use. When a patient would
    queue and is first in line, the user with the lowest priority
    (largest number; of those, the one who began last) loses the unit if
    its priority is lower: its end event is taken from the queue
    (get_event/remove_event with its patient id), its time still needed
    kept, and it waits with the rank one above its priority’s, so at the
    front of its priority. A released or new unit goes first to such a
    patient, who resumes at once with its end event set that much later;
    others get the release’s event as before (.pex_res_give(), also for
    units over time). The priorities in use and the times still needed
    are kept on each strategy’s copy of the resource. The base case
    counts units taken by a higher priority (resources table). Needs
    constrained; a use whose end is not set ahead is not interrupted.
    Smoke check: a clinic with 20% urgent patients (priority 1): urgent
    waits fall from 1.3 to 0 minutes, routine waits rise from 1.03 to
    1.11, all 600 patients finish (costs equal), units never above 3.

3.  Cohort then simulation (item 247): pex_hybrid(cohort, simulation,
    at, start_item, states) runs the cohort to `at` (a whole number of
    cycles), and the simulation once: each patient’s start state is
    pick_value() of one uniform number (a new item u_handover, common to
    the strategies) against the strategy’s cumulative shares among
    living states at `at`. Results: cohort part + share alive x (1 +
    r)^-at x the simulation’s mean (exact for its continuous
    discounting); undiscounted parts add without the factor. Same
    strategies and discount rates needed. Events added to a Markov model
    (the item’s other half) are covered by the wizard’s repeated events
    (D164) and not built further.

4.  A tree in front of a Markov model (item 248, submodels at two
    levels): pex_tree_front(markov, tree, leaves) writes each strategy’s
    initial shares as sums of path products of the branch probabilities
    (C expanded to one minus the siblings), and the tree’s costs, QALYs
    and shared natural outcomes, reach x value summed over nodes, as
    start values in every starting state (shares add to one, so the
    totals are exact). The tree’s parameters, calculations, tables,
    functions and cost categories are added (same names must be the same
    rows). Chance and label nodes only; linked subtrees expanded; the
    tree’s life years are not carried. Checked: shares 0.42/0.28/0.30
    and one-off cost 1,400 + 100 and QALYs -0.007 as computed by hand.

5.  Simulation from an event log (item 249):
    pex_simulation_from_log(log, patient, activity, time, distribution,
    costs, utilities) orders each patient’s records, counts the next
    activity after each (and the ends), fits the times between each pair
    (exponential by its mean, gamma PSA with SE mean/sqrt(n); Weibull by
    maximum likelihood or lognormal in closed form for pairs of at least
    min_n times above 0, fixed), and writes a simulation: one uniform
    number per event picks the next activity or the end by cumulative
    chances; the chances after an activity are a Dirichlet group of the
    log’s counts. Costs per activity are instant, utilities hold until
    the next activity, counts per activity are outcomes in their own
    units. Checked on a simulated log: chances 0.41/0.59 recovered,
    Weibull shape 2.17 and scale 0.53 against 2 and 0.5.

6.  Units through formulas (item 250): parameter units gain probability,
    ratio, utility, count and cost (not scaled); pex_check_units()
    infers each formula’s unit as powers of years and money (a number
    written adapts; an unknown unit checks nothing), with rules for
    sums, products, powers, comparisons, ifelse, min/max, exp/log,
    rate_to_prob, prob_to_rate and the apply\_ functions, calculations
    in their order; expected units: no unit for probabilities, shares,
    utilities and curves (per year for a model of rates), cost for
    costs, years for one-off QALYs and life years. pex_validate() warns
    of mismatches when any parameter has a unit. Checked: a cost added
    to a transition is found; hiv and sick_sicker with every unit given
    give none.

Smoke checks only; tests written, not run (D157).

### D372. Password-locked model files: AES-256-GCM in the browser and in R, openssl in Suggests (item 251) — Adopted

Item 251, built on 27 Dec 2026 after the user’s go-ahead (“work on 251
and 262”), which is also their OK for openssl in Suggests (CLAUDE.md
asks before any new dependency).

- Format: JSON whose first key `pexeasy_locked` names it (“PExEasy
  locked model 1”), with the cipher (AES-256-GCM), the key derivation
  (PBKDF2 with HMAC-SHA-256, 600,000 iterations, OWASP’s figure for this
  hash), a 16-byte salt, a 12-byte nonce and the cipher text with its
  16-byte tag, in base64. The marker is also the cipher’s additional
  data, so a file of another kind or version cannot pass for one. A
  wrong password and a changed byte both fail the tag: “the password is
  wrong, or the file was changed”.
- The app locks and opens files in the browser (WebCrypto,
  `pex-app.js`), in both builds. The password boxes have no id, so Shiny
  never sends the password to R. R gets the model’s text only once the
  browser has opened the file, and keeps no copy of that model in the
  browser: the kept copy and versions stop for the visit, as after
  Forget. WebCrypto needs a secure origin (https, or localhost, which
  the desktop app’s 127.0.0.1 is).
- R: `pex_write_json(password =)` and `pex_read_json(password =)`. The
  cipher is openssl’s (`aes_gcm_encrypt()`, `aes_gcm_decrypt()`, called
  by name, Suggests only; the web version leaves locking to the
  browser). openssl exports no PBKDF2, and R’s loop over its HMAC took 3
  seconds per 100,000 steps, so PBKDF2 is PExEasy’s own C++
  (`src/pex_crypto.cpp`, SHA-256 per FIPS 180-4): 0.4 seconds for
  600,000 steps. Checked against RFC 7914’s vectors and against the loop
  over openssl’s HMAC (also a password longer than a block, and an empty
  one).
- Checked: a file locked in R opened by the app’s browser code (run in
  Node’s WebCrypto) and the other way round, with a non-ASCII password
  and model name; wrong passwords refused on both sides; the app’s open
  and save flows (testServer).
- Passwords have at least 8 characters. A lost password cannot be
  recovered; the Save card says so.

### D373. Policies when the state is hidden (POMDPs) and policies learned by simulation (reinforcement learning) (item 262) — Adopted

Item 262 (split from item 146 and deferred on 26 Dec), built on 27 Dec
2026 at the user’s request.

- `pex_pomdp(model, observe)`: the strategies are the actions, as in
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) (whose
  setup, backward induction and evaluation are now helpers they share;
  its results are unchanged, checked on both examples). What is seen at
  the end of each cycle has chances per state: one matrix, or one per
  strategy, so that a strategy can test and another not; dead states are
  seen. The policy chooses by the belief. Point-based value iteration
  (Pineau et al. 2003) builds plans backward at beliefs of each cycle:
  the states, a grid over the states that the observations confuse, and
  beliefs reached by random choices and then by the first policy found
  (`beliefs` in all). The plans that follow one strategy throughout are
  always kept, so the policy is worth at least its plan at the start,
  which is worth at least the best strategy throughout. With
  observations that show the state it equals
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md)
  (difference 5e-10).
- Its value is the plan’s exact value plus what the later choices gain
  over the plan’s next steps (never negative): summed over the cohort’s
  beliefs while at most 20,000 are distinct, then averaged over
  `simulate` people. Following people for the whole value gave a
  standard error of 5,500 on Sick-Sicker, a third of the value of
  knowing the state; the gains alone gave 0.12. While exact, the value
  is also summed directly, and `check` holds the difference.
- `pex_rl(model)`: people simulated in batches, choosing epsilon-greedy
  (strategies not yet tried first), and after each batch backward
  induction over the counts of all the transitions seen (batch
  Q-learning with certainty equivalence). Two strategies with the same
  net benefit in a state and cycle, and next states a chi-squared test
  cannot tell apart (p above 0.05), are the same choice and the default
  is kept: in HIV after year 2 the strategies are identical and the map
  flipped on noise. A rule that kept the default unless another was
  better by twice the standard error was tried and dropped:
  Sick-Sicker’s loss per person rose from 24,307 to 83,789 at 20,000
  people. Results: HIV’s best policy learned exactly from 5,000 people;
  Sick-Sicker within 1.1% at 20,000 and 0.7% at 100,000.
- Learning by the last test result when the state is hidden was built
  and dropped: test results are not states, and the learned policy was
  worse than every strategy followed throughout (1,973,771 against
  2,020,285). Hidden states go to
  [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md).
- App: the card *Best policy* asks what is seen (the state, or test
  results typed as CSV, with a starting table where each living state is
  seen as itself) and has a button that learns the policy by simulation;
  its text, plot and download serve all three.

### D374. The master list regrouped by topic, one status for what will not be done, and the user’s choices of 27 December 2026 — Adopted

The user, 27 December 2026: cancel 145 and 252 if they are
infectious-disease or transmission modeling; move 143, 150 to 153, 253,
257 and 261 after the release; 108 to the pre-release task it was moved
to; asked whether 154 should go, whether “Not planned” should be
“Cancelled”, whether 255 is done, and for a cleaner list with a
clickable table of contents.

- 252 (interaction among simulated people, survey C23) and 145
  (agent-based, spatial and system dynamics models, C37 to C41) are
  cancelled: beyond the shared resources and queues PExEasy has, links
  between people are what transmission models are made of, and in health
  economics agent-based, spatial and system dynamics models are mostly
  transmission models; what is left is covered (patient-level
  simulations, rates in continuous time) or outside health (tanks and
  pipes, C41). In the survey, C37 to C40 become Out of scope, the mark
  for features left out with transmission models; C41 stays No; C23
  stays Partial (shared resources).
- 143, 150 to 153, 253, 257 and 261 are after the release (143 now also
  holds saving to cloud drives, which needs a server; the old “Not
  recommended” notes on servers and co-editing are these items). 108
  (videos) is T27, before the release. 154 only said where its features
  went (items 207 to 261) and is removed. “Not planned” (7 to 11,
  74, 89) and other cancellations are one status, Cancelled, in a
  section of their own, with T15 and L5 (the languages). 255 is done:
  every input and output has a name, and the builder names what it makes
  (survey D11: Yes).
- 144, 148, 254, 258 and 260 wait on the user’s choice, with Claude’s
  view in each row: 144 after the release, smaller (influence diagrams
  solved as trees); 148, 254, 258 and 260 cancel.
- Gaps closed by items built since they were written move to Done: L14
  (item 43), L28 (63), L29 (83, 84), L30 (75, 77), L40 (137), with L25,
  L36, L38, L43 and L45; L21 now says the website runs a simulation’s
  PSA in browser workers (D331).
- The list has six sections: Open (your choice; to build after the
  testing pass), Check, test and release, After the release, Gaps and
  limits (grouped by kind), Cancelled, Done (11 topic groups, from the
  survey’s areas, instead of groups by the date items were found). Done
  rows lost their value and size, and texts that described the state
  before the build. The page has a contents box listing every section
  and group with its count; links into Done show the done items.

### D375. Simulations run step by step, changed at set times or while paused, saved and resumed (items 254, 258, 260) — Adopted

- Both engines (one patient at a time, and the shared clock of
  resources) are split into a run that holds its state in an
  environment, a step that processes events up to a number, a time or a
  patient, and the output; the old engine functions are those three in a
  row, and all 19 simulation examples and a PSA give results identical
  to the commit before (tolerance 0).
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) hands
  its prepared arguments to the option `pexeasy.engine_hook` when it is
  set, so the stepper reuses every check and translation of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) instead
  of a copy.
- `clock = "model"` steps the model’s own engine (one patient at a time
  unless the model is constrained); `"shared"` steps the shared clock,
  where times mean the same for every patient. The stepper keeps its own
  L’Ecuyer random numbers and gives the session’s back as they were.
- A change is a row of the part `timed_changes` (time, input, value): it
  sets a parameter (calculations recomputed from the patient’s
  parameters) or an item (one number) from its time on, for every
  patient still in the simulation, through a hidden event that is
  removed when it is a patient’s only event left, so a patient’s
  timeline never grows because of it; changes at time 0 apply at the
  start, before the items, as an edited input would. A change made while
  paused is such a row and can be kept in the model. Optional: a model
  without rows runs as before.
- A save keeps plain data only (numbers as base64 doubles, text, lists,
  random streams, whitelisted attributes and classes), the model as JSON
  and the version; loading re-translates the model through the sandbox,
  checks every piece and never runs code from the file. The resources’
  compiled state is exported and imported by two new functions of the
  engine’s C++ (whole queue entries, checked on import). A file is read
  only by the version that wrote it.

### D376. Bayesian networks and influence diagrams (item 144) — Adopted

- Networks are written as tables (nodes, probabilities by groups of
  parents’ states with the most specific group winning, values,
  restrictions), like the app’s other parts, with noisy-OR and noisy-MAX
  nodes for many causes. Inference is exact variable elimination (barren
  nodes pruned), checked against enumeration of the whole joint
  distribution; soft evidence is a likelihood vector.
- Influence diagrams are solved by rolling back their equivalent
  decision tree for each order of the decisions that the links allow (at
  most six decisions, 200,000 leaves), with decisions that reveal a node
  and options that cannot be chosen; the first decision’s options are
  compared as strategies
  ([`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)), and
  a PSA follows each with its policy. Checked against a hand calculation
  of a test-and-treat diagram.
- Learning is hill climbing with add, remove and reverse moves under
  forbidden and required links and a most-parents limit, scored by BIC
  or BDeu; on bnlearn’s learning.test data the scores equal bnlearn’s
  (bnlearn only in a scratch library, never a dependency).

### D377. EVPPI by MARS, BART and an INLA-SPDE approximation, in base R (item 148) — Adopted

- The three methods are written in base R so the website can run them,
  instead of the packages earth, dbarts and INLA (INLA is not on CRAN).
  MARS: forward pairs of hinges, backward deletion by GCV; BART: 50
  trees, grow and prune moves, the usual priors, at most 3,000 samples;
  INLA: a Matern field with smoothness 2 on a grid by the SPDE approach
  (one dimension, or two after a principal fitted components
  projection), its hyperparameters by marginal likelihood.
- On the HIV example’s PSA they agree with regression within a few
  percent; MARS correlates 0.999 with earth’s fit and BART 0.999 with
  dbarts’. BART is slow (about 10 seconds a group) and is marked so in
  the app.

### D378. System dynamics, access to care, continuous values and linked patients: the parts of items 145 and 252 outside transmission models — Adopted

- Your choice of 27 December 2026 (build them, as options): only what is
  not about infections or transmission. No contact rates, force of
  infection or compartments of susceptible and infected people, in code,
  examples or help.
- System dynamics: stocks, flows (from or to outside), variables,
  parameters by levels of named dimensions, lookups, outcomes and
  strategies; formulas through the sandbox, with step, ramp, pulse,
  delays and smoothing (hidden stocks) and total(); a feedback loop must
  pass through a stock. Solved by RK4 (or Euler) on a grid of dt plus
  the times at which steps, ramps and pulses change, the last stage
  evaluated just inside each step, so these are exact (checked against
  closed forms to 6 decimals); outcomes discounted continuously. PSA by
  normal, gamma, lognormal or beta draws.
- Access to care: places by x and y (km) or longitude and latitude
  (great circles); road networks with Dijkstra’s shortest paths (checked
  against Floyd-Warshall); capacities by an exact transportation problem
  (successive shortest augmenting paths, checked against brute force);
  site choice by trying every set up to 20,000, else greedy and
  Teitz-Bart swaps; regions by polygons with holes; the areas’ minutes
  as a simulation’s patient data.
- Continuous values in simulations:
  [`level_at()`](https://pexeasy.ipen.page/reference/level_at.md),
  [`time_to_level()`](https://pexeasy.ipen.page/reference/level_at.md)
  and [`mean_level()`](https://pexeasy.ipen.page/reference/level_at.md)
  for linear, exponential and logistic laws, so a threshold crossing is
  an event a reaction schedules and moves (`ckd_sim`).
- Linked patients: `group_item` (a patient item) on the shared clock;
  group functions only in reactions to events, reading the patients’
  environments the engine keeps for the strategy; the action `"signal"`
  gives the others an event after a delay. Draws after events are best
  made from patient items, as signals change the order of a patient’s
  events (`carers_sim`). All examples are illustrative, with made-up
  inputs.

### D379. A repository others can use: AGENTS.md, notes under dev/, pull requests into main, and most checks only before a release — Adopted

User, 28 December 2026: “Suggest a minimal test framework (most tests
only before new version release, and make a table artifact private to
understand)”; “3-5,8-9 as recommended; 6b; you merge”. - Checks: most
run only before a new version: all tests in two locales, R CMD check on
Linux, Windows and macOS, the full cross-check, the full browser check
in three browsers against R, code and security reviews, the people
checks, and for 1.0 the pilot. Day to day: the changed code run once,
and before-and-after results for engine changes (Claude); on every pull
request into main, the website build and one browser check, which must
pass before the merge; the same again at the merge, before the live site
is published. Previews only by hand. Shown on the private page “PExEasy
test framework” (artifact 685c2ef1-a6b9-41ec-91f1-3b64b5cb5c76). -
Contributors (3A): CONTRIBUTING.md, a code of conduct and a pull request
template; main protected so that changes come only through pull requests
whose check passes. - AI tools (4A): AGENTS.md holds the stable rules,
the map and the commands; CLAUDE.md points to it; status, decisions and
the function index in files of their own, the index generated by a
script. - Notes (5A): kept in this public repository under dev/: one
file per decision, a one-page status, the long logs archived. - Branches
(6B, 7A): main and short-lived branches; each round is a pull request
that Claude merges with a merge commit once its check passes, and each
merge publishes the live site. - Large files (8A): split by topic, at
most about 2,000 lines each, after the v1.0.0 checks give a passing
baseline. - Open work (9C): the master list stays the plan; GitHub
Issues collect bugs and ideas from others, and an item gets an issue
only if others could help. - Order (Claude’s call on question 10): the
structure first, with no code changes; then the v1.0.0 checks; then the
file splits; then the release.
