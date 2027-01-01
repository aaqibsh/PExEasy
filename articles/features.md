# What PExEasy does

PExEasy builds, checks and analyses the decision models of health
technology assessment, in the browser or in R. This page lists what it
does. [The guide](https://pexeasy.ipen.page/articles/pexeasy.md) shows
how, [the examples](https://pexeasy.ipen.page/articles/examples.md) open
in the app with one click, and [the validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.md) shows
how its results were checked.

## Four kinds of model

- **Markov cohort models.** Health states and strategies, with
  transitions as probabilities per cycle or as yearly rates (turned into
  probabilities with the matrix exponential), and `C` for the rest of a
  row. Transitions can change with time and with the time spent in a
  state: PExEasy builds the tunnel states. Each strategy can start its
  cohort in its own states. Several ways out of a state compete with
  each other.
- **Partitioned survival models.** The share of people in each state
  comes from survival curves, such as progression-free and overall
  survival, written as formulas: parametric, spline and cure curves,
  Kaplan-Meier curves with a parametric tail, and curves built cycle by
  cycle.
- **Decision trees.** Chance and terminal nodes with probabilities,
  costs and effects for each strategy, `C` for the rest of a node’s
  branches, subtrees copied in one step or linked and drawn open level
  by level, a tree in front of a Markov model drawn with its states, and
  the predictive values of a test from its sensitivity and specificity
  ([`test_positive()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`ppv()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`npv()`](https://pexeasy.ipen.page/reference/pex_conversions.md)).
- **Patient-level simulations**, on PExEasy’s simulation engine:
  patients with characteristics of their own, events and the times to
  them, what each event changes in each strategy, and outcomes counted
  at events or over time. Patients can arrive over time and share
  resources, such as beds, that they wait for, batches that start when
  full and stocks with a flow, and can move between places. Each patient
  draws from a random number stream of its own, and patient profiles can
  be drawn from trial data.

Across all four:

- **Treatment sequences**, lines of therapy built in one step
  ([`pex_sequence_model()`](https://pexeasy.ipen.page/reference/pex_sequence_model.md)).
- **Subgroups**, each run on its own and pooled into the population,
  with a time horizon of its own if needed.
- **A model built step by step from questions**, for each of the four
  kinds: plain questions about the decision, the states, the strategies
  and the evidence, with ranges for every number.

## Inputs and evidence

- **Parameters** with a source, a base value, a range for one-way
  analyses and a distribution for the probabilistic analysis: normal,
  beta, gamma, lognormal, uniform, triangular, beta-PERT, truncated
  normal, gamma or lognormal, a Dirichlet group of probabilities that
  add up to 1, or a set of samples.
- **A distribution calculator** that finds a distribution from a mean
  and a standard error, a confidence interval or a range, and draws it.
- **Correlations** between parameters, including rank correlations.
- **Calculations, lookup tables** (with interpolation) **and functions
  of your own**, used in any formula.
- **Formulas** in a safe language with survival functions in flexsurv’s
  parametrisations, conversions between rates, probabilities and odds,
  density and quantile functions, waning treatment effects and competing
  risks.
- **Death from other causes** from the life tables of 237 countries
  (United Nations, World Population Prospects 2024), with survival
  curves held at or below the general population’s.
- **Quality of life that falls with age**, from UK EQ-5D population
  norms.
- **Utilities from EQ-5D answers**, valued with the UK’s EQ-5D-3L or
  EQ-5D-5L value set, or mapped between the two by the NICE Decision
  Support Unit’s mapping, as NICE asks where only EQ-5D-3L answers
  exist.
- **Costs from other years and currencies**, with inflation and currency
  conversion; productivity and informal-care costs for a societal
  perspective.
- **Outcomes in their own units**, such as events avoided, alongside
  costs and QALYs.
- **Reference cases of 20 HTA bodies** applied in one click: discount
  rates, perspective, threshold and more.
- **Discount rates as parameters**, so they can vary in one-way and
  probabilistic analyses, and rates that change after some years.
- **Confidential values**, such as prices, hidden in the outputs you
  share.

## Survival curves

- **Curves fitted to patient data**, in the browser: exponential,
  Weibull, Gompertz, gamma, lognormal, log-logistic and generalised
  gamma distributions, cure models and splines, compared by AIC and BIC,
  and averaged by their weights.
- **Fitted models read from R**: flexsurv and flexsurvcure fits,
  including curves standardised over the patients, and survival
  predictions for covariate profiles.
- **Curves from published parameters**, including those that survreg,
  Stata or SAS report, and another strategy’s curve from a hazard ratio.
- **Patient data rebuilt from a published Kaplan-Meier curve** (the
  method of Guyot and colleagues), read off its figure in the app: set
  the axes and click the points, or trace the curve by its colour. The
  figure stays in your browser.
- **Plots** of survival, hazards (with the data’s smoothed hazard) and
  log cumulative hazards.
- **Treatment switching** adjusted with the rank-preserving structural
  failure time model or the two-stage method.

## Checks

- **Checks as you build**, with messages that name the section and the
  row.
- **Warnings** about likely mistakes, and a checklist of next steps.
- **Black-box verification checks**
  ([`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)),
  as in published checklists such as TECH-VER: the model run again with
  every utility at 1, every cost at 0 and no discounting, and with the
  treatment effects at their null values; its QALYs, life expectancy and
  quality of life compared with the general population’s; the
  probabilistic draws compared with the base case.
- **The model against observed data**, such as a trial’s survival curve.
- **Calibration** of inputs to targets, also Bayesian, by
  sampling-importance-resampling, with its posterior used in the
  probabilistic analysis.
- **The changes between two versions** of a model.

## Analyses

- **Base case**: costs, QALYs, life years and other outcomes of each
  strategy; incremental analysis with dominance and extended dominance;
  the efficiency frontier; net monetary benefit; results by health state
  and over time.
- **One-way analyses**: tornado and spider diagrams, threshold analysis,
  and the optimal strategy across each parameter’s range.
- **Two-way and multi-way analyses**: maps of the net benefit and grids
  of several parameters at once.
- **Scenarios**, with the usual discounting scenarios added in one
  click.
- **Probabilistic analysis**: Monte Carlo or Latin hypercube sampling,
  correlated draws, a number of samples set by the precision wanted, and
  convergence plots; the cost-effectiveness plane with the share of
  samples in each quadrant, acceptability curves and frontier, expected
  loss curves, net benefit across thresholds, and plots of the inputs
  and outputs. Each scenario and each subgroup can have its own. Samples
  can come from files, or from a probabilistic analysis made elsewhere.
- **Value of information**: the EVPI; the EVPPI of parameters and groups
  of parameters, with standard errors and across thresholds; the EVSI of
  study designs; the expected net benefit of sampling and the optimal
  study size, per person or for a population.
- **Budget impact**: the eligible population over the years, market
  shares, price changes, people already treated, outcomes and people in
  each state each year, with scenarios and a probabilistic analysis.
- **Equity**: NICE’s severity modifier from the QALY shortfall, and
  distributional cost-effectiveness analysis.
- **Prices**: the price at which a strategy is cost-effective, the
  headroom, and the value of implementation.

## Reports and files

- **Model files** that keep every number exactly, and **links** that
  hold the whole model.
- **An R script** that rebuilds the model and every analysis.
- **Reports** in HTML and Word, a short summary report, the methods
  written out with the CHEERS 2022 checklist filled in from the model,
  and PowerPoint slides of the key results.
- **An interactive value dossier** for payers: one web page without
  scripts, so that it opens anywhere and can be sent by email, with your
  text on the disease, the technology and the evidence around the model
  and its results, and buttons that switch the results between values of
  chosen inputs.
- **An Excel workbook** of the inputs, results and samples, and **CSV
  files**.
- **Parameters linked to cells of your own workbook**, such as an inputs
  sheet, updated again whenever the workbook changes.
- **The model as a live Excel workbook**, for every type of model: its
  formulas compute the model as PExEasy does, so that a change of an
  input changes every result. Excel’s data tables run the one-way,
  two-way and probabilistic analyses again, with the acceptability curve
  and the value of information, and a macro finds thresholds and runs a
  patient-level simulation again with PExEasy’s random numbers, patient
  by patient.
- **Models imported** from CSV files, PExEasy’s workbook or heemod’s
  tables.
- **Every plot** as PNG, SVG or PDF, with a title and axis ranges of
  your own.

## The app

- **Two views**: a guided view, with notes for those new to these
  models, and an expert view.
- **Undo and redo**, and the model kept in your browser until you forget
  it.
- **Values read off any plot** by pointing at it.
- **Exercises for courses**, one step at a time, each checked.
- **In the browser**, R and the app run inside the web page: nothing to
  install, the model never leaves your computer, and the app works
  offline after the first visit. A simulation’s probabilistic analysis
  runs in up to four browser workers at once.
- **In R**, the same app opens on your computer, and simulations can use
  several cores. See [PExEasy for R
  users](https://pexeasy.ipen.page/articles/r-users.md).
