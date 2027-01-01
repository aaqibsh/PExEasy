# Create a PExEasy model

Builds the specification of a Markov cohort model, a partitioned
survival model or a patient-level simulation. All tables are data frames
with one row per item, the same structure the PExEasy app edits and
saves as JSON. The function only normalizes the inputs; use
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
to check the model and
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) to run it.

## Usage

``` r
pex_model(
  name = "Untitled model",
  description = "",
  settings = pex_settings(),
  states = NULL,
  strategies = NULL,
  cost_categories = "cost",
  parameters = NULL,
  calculations = NULL,
  tables = NULL,
  transitions = NULL,
  state_values = NULL,
  entry_values = NULL,
  scenarios = NULL,
  correlations = NULL,
  type = c("markov", "psm", "des", "decision_tree"),
  curves = NULL,
  observed = NULL,
  parameter_groups = NULL,
  budget = NULL,
  analysis_settings = pex_analysis_settings(),
  items = NULL,
  events = NULL,
  reactions = NULL,
  outcomes = NULL,
  patient_data = NULL,
  subgroups = NULL,
  subgroup_values = NULL,
  resources = NULL,
  initial_shares = NULL,
  start_values = NULL,
  calibration_targets = NULL,
  calibration_parameters = NULL,
  nodes = NULL,
  node_values = NULL,
  samples = NULL,
  dirichlet = NULL,
  price_changes = NULL,
  budget_scenarios = NULL,
  budget_prevalent = NULL,
  natural_outcomes = NULL,
  review_notes = NULL,
  functions = NULL,
  constraints = NULL,
  present = NULL,
  expected = NULL,
  dossier = NULL,
  cell_links = NULL,
  front = NULL
)
```

## Arguments

- name, description:

  Model name and description.

- settings:

  A list from
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md).

- states:

  Character vector of state names, or a data frame with columns `name`,
  `description`, `initial` (proportion of the cohort starting in the
  state; defaults to everyone in the first state), `dead` (logical; dead
  states do not count towards life years) and `max_cycle_in_state` (for
  a state whose formulas use `cycle_in_state` or `time_in_state`, the
  number of cycles in the state that are told apart: after it,
  `cycle_in_state` stays at that number; `NA`, the default, tracks the
  whole time horizon).

- strategies:

  Character vector of strategy names, or a data frame with `name`,
  `description` and `excluded` (`TRUE` for a strategy kept in the model
  but left out of every analysis: the runs, DSA, PSA, scenarios, one-,
  two- and multi-way analyses and subgroups drop it and its rows; item
  126).

- cost_categories:

  Character vector or data frame (`name`, `description`, `unit`) of cost
  categories. Defaults to a single category `"cost"`. `unit` says
  whether the category's costs in `state_values` are per cycle
  (`"cycle"`, the default) or per year (`"year"`); models with cycles
  multiply a cost per year by the cycle length. One-off costs and costs
  at the start are counted once in either unit.

- parameters:

  Data frame of input parameters: `name`, `description`, `value` (base
  case), `dist` (`"fixed"`, `"normal"`, `"beta"`, `"gamma"`,
  `"lognormal"`, `"uniform"`, `"triangular"`, `"pert"` (beta-PERT),
  `"truncnormal"`, `"truncgamma"` and `"trunclognormal"` (a normal,
  gamma or lognormal distribution cut at `min` and `max`),
  `"shiftedgamma"` and `"shiftedlognormal"` (a gamma or lognormal
  distribution moved to start at `min`, with `value` its mean or median
  and `se` that of the distribution before the move; item 230),
  `"dirichlet"`, drawn with its group of the `dirichlet` table, or
  `"samples"`, drawn from the `samples`), `se` (standard error for
  normal, beta and gamma, and for a truncated normal or gamma before it
  is cut; standard error on the log scale for lognormal, whose `value`
  is the median, truncated or not), `min` and `max` (uniform, triangular
  and PERT, the last two with their mode at `value`; a truncated
  distribution's bounds, either left blank for none), `dsa_low` and
  `dsa_high` (bounds for deterministic sensitivity analysis), and
  `source`, where the value comes from (a study, a database, an
  assumption), which the report, the methods and the CHEERS checklist
  show.

- calculations:

  Data frame of calculated parameters: `name`, `description`,
  `expression`. They may be listed in any order.

- tables:

  Lookup tables used with `lookup(table, x)`, which returns the value
  for the largest key at or below `x`. Either a long data frame with
  columns `name`, `x` and `y`, or a named list of data frames with
  columns `x` and `y`. An optional column `by` gives a table a second
  key, such as sex coded 0 and 1 (item 195): its rows with each value of
  `by` are a table of their own, read by `lookup(table, x, by)` with an
  exact `by`. A simulation's items and reactions read tables too (survey
  C38), such as the minutes between places from
  [`pex_travel_table()`](https://pexeasy.ipen.page/reference/pex_travel_table.md),
  for patients who move during a run.

- transitions:

  Data frame with `strategy`, `from`, `to`, `expression` (a formula, or
  `"C"` / `"#"` for one minus the other probabilities in the row).
  Missing transitions are 0.

- state_values:

  Data frame with `strategy`, `state`, `value`, `expression`: the
  per-cycle value of each state. `value` is `"utility"` (annual QALY
  weight, multiplied by the cycle length) or the name of a cost category
  (a cost per cycle, or per year if the category's `unit` is `"year"`).
  Missing values are 0.

- entry_values:

  Data frame with `strategy`, `state`, `value`, `expression`: one-off
  values applied to people entering a state. `value` is `"qaly"` (QALYs
  gained or lost per person entering) or a cost category.

- scenarios:

  Data frame of scenarios for
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
  one row per change: `scenario` (its name), `input` and `value`.
  `input` is a parameter (`value` is its value in the scenario), a
  calculation (`value` is its formula, which can use the calculation's
  own name for its base-case formula, e.g. `p_sick * 1.2`) or one of the
  settings `discount_costs` and `discount_effects` (annual rates, e.g.
  `0.015`), `time_horizon` (years, rounded to whole cycles),
  `correction`, `discount_timing` and `discount_steps`. Values are
  stored as text.

- correlations:

  Data frame of correlations between parameters for the probabilistic
  analysis, one row per pair: `parameter_1`, `parameter_2`,
  `correlation` (strictly between -1 and 1) and, optionally, `kind`:
  `"normal"` (the default, a correlation between the parameters' normal
  scores) or `"rank"` (a rank correlation, Spearman's, such as
  spreadsheet tools for simulation take). Both parameters need a PSA
  distribution; parameters in no pair are sampled independently. See
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  for what each kind means for each distribution.

- type:

  Model type: `"markov"` (Markov cohort model, from `transitions`),
  `"psm"` (partitioned survival model, from `curves`), `"des"`
  (patient-level simulation, from `items`, `events`, `reactions` and
  `outcomes`) or `"decision_tree"` (decision tree, from `nodes` and
  `node_values`; see Details).

- curves:

  Data frame with `strategy`, `state`, `expression`: for a partitioned
  survival model, the share of the cohort in each alive state or an
  alive state listed before it, as a formula of `time` (see Details).

- observed:

  Data frame of observed survival to compare the model with, such as the
  Kaplan-Meier estimates of a trial, one row per point: `strategy`,
  `curve` (`"Overall survival"`, also when empty or written
  `"Alive (overall survival)"` as in the survival tables, or in a
  partitioned survival model an alive state, for the curve of that state
  or an earlier one), `time` (years since the start) and `survival` (a
  share between 0 and 1). The data change no result:
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them and
  [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
  compares the model with them.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports rows that cannot be used, which are left out.

- parameter_groups:

  Data frame of groups of parameters for the expected value of partial
  perfect information, one row per parameter of a group: `group` (its
  name) and `parameter`.
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  estimates the EVPPI of each group of two to 100 parameters with a
  distribution, what removing their uncertainty together would be worth
  (a group of five or more by Gaussian process regression). The groups
  change no result;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports those that cannot be used, which are left out.

- budget:

  Data frame of the people who start each strategy in each year, for
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md):
  `year` (whole years from 1), `strategy`, `current` (the number of
  people who start it that year without the new technology) and `new`
  (with it). It changes no result;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports rows that cannot be used.

- analysis_settings:

  A list from
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md):
  the choices of the app's analysis pages, saved with the model. They
  change no result.

- items:

  For a simulation, a data frame of the values patients have: `name`,
  `description`, `level` (`"run"`: the same for every patient of a run;
  `"patient"`: each patient's own, the same in every strategy;
  `"patient_strategy"`, the default: each patient's own in each
  strategy), `expression` (a formula; random numbers drawn at the
  patient levels differ between patients) and `output` (`TRUE` keeps
  each patient's last value in the results; such an item must be one
  number, `TRUE`, `FALSE` or `NA`, which the run checks). An item whose
  formula is `random_stream(n)` is a stream of n random numbers for each
  patient, used in formulas through `draw_n(stream)` (the next number)
  and `random_n(stream)` (the last one drawn or set, which must come
  first). A stream made for each patient is shared by the strategies,
  which draw from it in turn, and one made for each patient in each
  strategy holds other numbers in each strategy: numbers the strategies
  should share are drawn in items at the patient level, such as
  `runif(1)`.

- events:

  For a simulation, the names of the events (two characters or more), or
  a data frame with `name` and `description`. When events happen at the
  same time, the one listed first happens first.

- reactions:

  For a simulation, a data frame of what happens, one row per change, in
  order: `event` (empty for the start of each patient's simulation),
  `strategy` (empty for every strategy), `action` (`"set"` an item to
  the value of the formula; `"schedule"` an event at the time of the
  formula, in years since the start, replacing its time if it is
  scheduled; `"change_time"` of a scheduled event; `"remove"` a
  scheduled event; `"end"` the patient's simulation, after the other
  rows of the event, though its condition is tested where the row is;
  `"set_random_n"`: the last number drawn from a random stream, as in a
  luck adjustment; `"release"` a unit of a resource, see `resources`;
  `"signal"` the event `target` to the other patients of the patient's
  group still in the simulation, after the delay of the formula, 0 if it
  is empty, replacing any time they had for it: see `group_item` in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md);
  `"join"` a batch, its `expression` the event each of its patients has
  when it is full, see `resources`), `target` (the item, event, stream
  or resource), `expression` (the formula) and `condition` (a formula;
  the row applies only when it is `TRUE`). At the start only `"set"`,
  `"schedule"` and `"set_random_n"` can be used. An event's time is one
  number (`Inf` if it does not happen), the number `"set_random_n"` sets
  is one from 0 to 1, and the arguments of
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and
  conditional quantiles
  ([`qcond_exp()`](https://pexeasy.ipen.page/reference/qcond_exp.md) and
  the others) are numbers (those of
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)'s
  `prevsurv` and `cursurv` one or as many as its `luck`), and `condq` is
  `TRUE` or `FALSE`: a value that breaks these rules is refused before
  the run where it is written in the formula, and otherwise stops the
  run with a message (in items too).

- outcomes:

  For a simulation, a data frame of the items that are results:
  `variable` (an item at the patient or patient-and-strategy level),
  `kind` (`"cost"`, `"qaly"` or `"other"`), `accrual` (`"ongoing"`: a
  value per year, counted for the time it holds, see `accumulate` in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md);
  `"instant"`: counted once at each event, the value the reactions to
  that event give it, as it is reset to 0 before them, so a value set at
  the start never counts; `"cycle"`: counted once per cycle, for costs
  and QALYs, with the cycles in items named after the outcome,
  `<name>_cycle_l` (the length in years), `<name>_cycle_starttime` (when
  the first starts) and `<name>_max_cycles` (how many; `Inf` for no
  limit), which are a year, from time 0 and no limit when there is no
  such item) and `description`. Each outcome must be one number (`TRUE`
  counts as 1) after the rows of the start and of each event, or the run
  stops with a message. Ongoing values are discounted continuously, \\v
  (e^{-\rho t_1} - e^{-\rho t_2}) / \rho\\ between times \\t_1\\ and
  \\t_2\\ with \\\rho = \log(1 + r)\\, instant values as \\v (1 +
  r)^{-t}\\; QALYs and life years use the discount rate of effects,
  `"other"` outcomes too. A cost outcome may have a `perspective`:
  `"payer"` (the default) or `"societal"`, left out of the total costs
  under the payer's perspective (see
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)).
  An outcome of kind `"other"` may have `better`, `"fewer"` or `"more"`,
  to compare the strategies in its own units with
  [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  (L34).

- patient_data:

  For a simulation, a data frame of values for each simulated patient,
  such as the baseline characteristics of a trial's patients: `patient`
  (1, 2, ...), `variable` (a name) and `value` (a number). Every
  variable has one value for each patient from 1 to the last. A formula
  of an item at the patient or patient-and-strategy level, or of a
  reaction, reads the value of the patient being simulated with
  `patient_value("variable")`. Simulated patient i has the values of
  patient i, so there must be at least as many patients as the
  simulation simulates, unless the setting `patient_rows` of
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  draws the simulated patients from them, with or without replacement
  and weights. Other types of model keep it unused.

- subgroups:

  Data frame of the subgroups of patients that
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  runs one by one and pools: `name`, `description` and `weight`, the
  subgroup's share of the population (numbers of at least 0, scaled to
  add up to 1; every weight blank for equal weights).
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  writes this section and the next from a table with a row per subgroup.

- subgroup_values:

  Data frame of what each subgroup changes: `subgroup`, `input` and
  `value`, as text, as in `scenarios`: a number for a parameter, a
  formula for a calculation, in which the calculation's own name stands
  for its base-case formula. In a model with cycles, the input
  `time_horizon` gives the subgroup a time horizon of its own, in years,
  rounded to whole cycles, such as a lifetime horizon that follows its
  age; the subgroups share the other settings. The subgroups change no
  result of the model;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports rows that cannot be used.

- resources:

  For a simulation, a data frame of what the patients of a strategy
  share: `name`, `description`, `kind` (`"units"`, the default: a
  resource of whole units, such as beds, a
  [`resource_discrete()`](https://pexeasy.ipen.page/reference/resource_discrete.md),
  whose queue is first come, first served, with no limit; `"shared"`: a
  value the patients share, such as a counter, a
  [`shared_input()`](https://pexeasy.ipen.page/reference/shared_input.md))
  and `expression` (a formula of parameters, calculations and tables,
  evaluated for each run as calculations are: the number of units, a
  whole number of at least 0, or the starting value), and for a resource
  of units an optional `schedule` of the units it has from set times,
  `"time: units"` pairs separated by `;` (`"2: 700; 5: 600"`: years from
  the start of the analysis, increasing; whole units). At a time of its
  schedule a resource gains or loses units before the patients' events
  at that time: new units go to the patients in the queue, the first in
  line first, through the event its releases name (one event for all of
  them), and units in use are lost only as they are released. Each
  strategy has its own copy. In reactions to events, `seize(r)` asks for
  a unit of `r` for the patient (`TRUE` if the patient gets it, `FALSE`
  if the patient joins the queue), the action `"release"` gives it back
  (its formula is empty, or the name of the event the next patient in
  the queue then has, at the same time; a patient who holds no unit
  leaves the queue), `had_to_queue(r)` (1 if the patient queued for it,
  0 if not) and `queue_time(r)` (the time the patient has queued:
  missing if never, the whole wait once served) read the patient's use
  of it, and `shared_add(s, x)` adds `x` (one finite number, or `TRUE`
  or `FALSE`) to a shared value and gives the new value. Any formula of
  an item or a reaction can read `n_free(r)`, `n_using(r)`,
  `utilization(r)` (the share of units in use), `queue_size(r)` and
  `shared_value(s)`. The patients share the resources only in a model
  with the setting `constrained` of
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md),
  whose events of all the patients of a strategy are processed in time
  order. A resource of kind `"stock"` (survey C41) is a level the
  patients share, such as a tank, a waiting list or a budget, fed by an
  inflow and drained by an outflow in proportion to it (dx/dt = inflow -
  outflow x, exactly): `expression` gives its level at the start and
  `schedule` its flow, "inflow; outflow" per year (blank: none), on a
  clock in years; in reactions to events `stock_level(s)` reads it,
  `stock_add(s, amount)` adds to it and `stock_flow(s, inflow, outflow)`
  changes its flow from then on, each giving the new level, and
  `time_to_stock(s, level)` gives the years until the flow alone takes
  it to `level` (`Inf` if never), for an event. A resource of kind
  `"batches"` (survey C31) gathers patients into batches that start when
  full: `expression` gives the patients in each batch, a whole number of
  at least 1; a reaction's action `"join"`, with the batch as its target
  and an event as its `expression`, adds the patient, and when the batch
  holds its size each of its patients has that event at once, in the
  order they joined, and the batch is empty again (each goes on by
  itself from there). A resource of kind `"sessions"` (item 222) holds
  group sessions at set times: `expression` gives the places in each
  session, a whole number of at least 1, and `schedule` the time between
  sessions and optionally the first session's time, such as `"0.25"` or
  `"0.25; 0.1"` (in years, or the simulation's unit of time); in a
  reaction, `book_session(g)` books the patient a place in the first
  session at or after the current time that has one free, and returns
  that session's time, for an event of the session, so that the patients
  of a session are seen together. It needs `constrained`.
  `seize(r, priority)` gives the patient a priority in the queue, a
  whole number, lower numbers first (1 before 2). A resource of units
  with `preempt` ticked (item 246) is pre-emptive: a patient who asks
  for a unit when none is free takes one from the patient using it with
  the lowest priority, if lower than the patient's own; that patient
  waits at the front of its priority and, given a unit, goes on for the
  time it still needed. The event whose reactions release the resource
  (one event) is the end of a use, and it must be set ahead when the
  unit is taken. It needs `constrained`.

- initial_shares:

  Data frame with `strategy`, `state`, `expression`: for a Markov model,
  the share of the cohort that starts in each state in a strategy that
  does not start as `states` says (see Details).

- start_values:

  Data frame with `strategy`, `state`, `value`, `expression`: one-off
  values counted once at the start for the people who start in a state
  (see Details). `value` is `"qaly"` or a cost category.

- calibration_targets:

  Data frame of the targets of a calibration, one row per target:
  `strategy`, `state`, `time` (years since the start), `share` (the
  share of the strategy's cohort in the state at that time, from 0 to 1)
  and `weight` (at least 0; 1 when blank). The targets change no result:
  [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  compares the model with them,
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  draws them and
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  uses them by default.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports rows that cannot be used.

- calibration_parameters:

  Data frame of the parameters that
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  calibrates by default, one row per parameter: `parameter`, `lower` and
  `upper` (its bounds; none when blank) and `start` (text: blank for the
  base-case value, or one or more numbers separated by spaces or
  semicolons, a search from each; a parameter with one start keeps it in
  every search, and the others have the same number). They change no
  result;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  reports rows that cannot be used.

- nodes:

  For a decision tree, a data frame of its nodes, in the order the tree
  shows them: `name` (unique, at most 60 characters), `description` and
  `parent` (the node it branches from; empty for the root, the one node
  without a parent).

- node_values:

  For a decision tree, a data frame with `strategy`, `node`, `value`,
  `expression`. `value` is `"probability"` (of the branch into the node
  from its parent; `"C"` or `"#"` is one minus the other branches of the
  parent, at most once among them), a cost category (a cost per person
  who reaches the node), `"qaly"` or `"ly"` (QALYs or life years per
  person who reaches it). Missing values are 0.

- samples:

  For the probabilistic analysis, sets of samples of parameters, such as
  the posterior samples of a network meta-analysis, in a long data
  frame: `set` (the set's name), `sample` (1, 2, ...), `parameter` and
  `value`. Each parameter of a set has one value for each sample from 1
  to the set's last, and a parameter is in one set only. A parameter
  whose `dist` is `"samples"` is drawn from its set: in each sample of
  the PSA, the parameters of a set take one of its samples together (see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)),
  so they keep their joint distribution and cannot be in `correlations`.
  Their `value` is the base case.
  [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  puts a table with a column per parameter into the model.

- dirichlet:

  For the probabilistic analysis, groups of probabilities that add up to
  1, such as those of all the ways out of a state, drawn together from a
  Dirichlet distribution: one row per parameter of a group, `group` (its
  name), `parameter` (a parameter whose `dist` is `"dirichlet"`, in one
  group only) and `count` (a number above 0, such as the number of
  people who made that move in a study). A group has two or more
  parameters, whose values are strictly between 0 and 1 and add up to 1
  (within 0.001). The values are the means of the draws and the total of
  the counts their weight of evidence (see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).
  An analysis, scenario or subgroup that sets some parameters of a group
  shares what they leave of its total among the others, in proportion to
  their values in the base case.

- price_changes:

  Data frame of changes in costs with the calendar year, for
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  only, such as a price that falls when a patent ends: `strategy`,
  `category` (a cost category, or a cost outcome of a patient-level
  simulation), `year` (from this year of the budget on) and `multiplier`
  (0 or more: the category's costs in that strategy are multiplied by
  it, until a later year's row for the same strategy and category). It
  changes no other result.

- budget_scenarios:

  Data frame of scenarios of the budget table, for
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md):
  `scenario` (its name), `year`, `strategy`, `current` and `new`, as in
  `budget`. A scenario's rows replace the budget table's rows of the
  same year and strategy, and its other rows stay, so a scenario gives
  only the people it changes, in the years of the budget table. It
  changes no result.

- budget_prevalent:

  Data frame of the people already in a state at the start of the
  budget, for
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  in a Markov model: `strategy`, `state` (a state other than death),
  `current` (the number of people in it at the start of year 1 without
  the new technology) and `new` (with it, when some have moved to it).
  They follow the model from that state, from its first cycle and
  without the values counted at the start, and their costs count in
  every year of the budget. It changes no result.

- natural_outcomes:

  Data frame of outcomes counted in their own units (D255), such as
  strokes, hospital stays or cases detected: `name`, `description`,
  `unit` (`"cycle"`, the default, or `"year"`: how `state_values` give
  them, as for cost categories), `discount` (`TRUE`, the default:
  discounted at the effects' rate; `FALSE`: counted as they are) and
  `better` (`"fewer"`, the default, or `"more"`). Their names go in the
  `value` column of `state_values`, `entry_values` and `start_values`,
  and of a tree's `node_values`.
  [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  gives each strategy's total and the cost of each one avoided or
  gained.

- review_notes:

  Reviewers' notes on the model, kept in its file: one row per note,
  `section` (the part of the model, as
  [`pex_add_note()`](https://pexeasy.ipen.page/reference/pex_add_note.md)
  names it), `row` (the row's name or key), `note`, `reply`, `status`
  (`"open"`, the default, or `"resolved"`) and `author`. They change no
  result.

- functions:

  Data frame of functions written once and used in many formulas (item
  99): `name`, `arguments` (their names, separated by commas),
  `expression` (a formula of the arguments, which can also use the
  parameters, calculations and other functions) and `description`. A
  call such as `f(a, b)` in a formula of a Markov, partitioned survival
  or decision tree model stands for the function's formula with `a` and
  `b` in place of its arguments, and is checked as that formula is.

- constraints:

  Data frame of orders that every PSA sample keeps, one row per pair of
  parameters: `lower` and `upper`, such as the utility of a worse state
  and of a better one, for `lower` at most `upper` (item 123). A sample
  that breaks one is drawn again with all its drawn parameters, so the
  samples come from the parameters' joint distribution restricted to the
  orders
  ([`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).
  The base case must keep them; parameters drawn from sets of samples
  cannot be in them.

- present:

  The Present page as the modeller designs it (items 218, 238, 239),
  changing no result: a row per element, in order, with `kind` `"text"`
  (a paragraph, `label`), `"input"` (a slider of the parameter `name`,
  labelled `label`, from `min` to `max` in steps of `step`, blank for
  its DSA range), `"button"` (`name` `"psa"` runs a PSA of `max`
  samples, 500 by default; any other `name` applies that scenario) or
  `"question"` (a question for stakeholders, `label`, answered in a box
  or, with `choices` separated by `;`, by choosing; the answers are
  saved to a file). A link to the page alone opens it without the build
  pages.

- expected:

  Data frame of results the model is expected to give, kept with it as
  checks to rerun after every change (item 128): `strategy`, `outcome`
  (`"cost"`, `"qaly"`, `"ly"`, the same with `_undisc` for the
  undiscounted values, a cost category's name for its discounted cost,
  or an outcome in its own units), `value`, `tolerance` (the largest
  difference allowed; blank for half a unit in the sixth significant
  digit) and `note`.
  [`pex_check_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md)
  compares them with the model's results;
  [`pex_set_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md)
  fills them in from the current results. They change no result.

- dossier:

  The value dossier's parts as the modeller writes them (item 256),
  changing no result: a row per part, in order, with `part`, `name` (a
  heading of one's own, or an input's parameter) and `text`; see
  [`pex_dossier()`](https://pexeasy.ipen.page/reference/pex_dossier.md).

- cell_links:

  Parameters' fields linked to cells of a workbook (survey D19),
  changing no result until
  [`pex_update_from_xlsx()`](https://pexeasy.ipen.page/reference/pex_update_from_xlsx.md)
  reads them: a row per link, with `parameter`, `field` (`"value"`,
  `"se"`, `"min"`, `"max"`, `"dsa_low"` or `"dsa_high"`) and `cell`
  (such as `Inputs!C5`, or a name defined in the workbook).

- front:

  A Markov model's tree in front as
  [`pex_tree_front()`](https://pexeasy.ipen.page/reference/pex_tree_front.md)
  joined it (survey L13), drawn by
  [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  and changing no result: a row per strategy and node, with `strategy`,
  `node`, `parent`, `probability` (as written), `state` (where an end
  node leads) and `description`.

## Value

An object of class `pex_model`.

## Details

Formulas (in `calculations`, `transitions`, `curves`, `initial_shares`,
`state_values`, `entry_values` and `start_values`) use R syntax
restricted to arithmetic, comparisons,
[`exp()`](https://rdrr.io/r/base/Log.html),
[`log()`](https://rdrr.io/r/base/Log.html),
[`sqrt()`](https://rdrr.io/r/base/MathFun.html),
[`abs()`](https://rdrr.io/r/base/MathFun.html),
[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`round()`](https://rdrr.io/r/base/Round.html),
[`ifelse()`](https://rdrr.io/r/base/ifelse.html), the density,
distribution and quantile functions of the normal, lognormal, gamma,
beta, Weibull, exponential, logistic, uniform, binomial and Poisson
distributions as in R ([`dnorm()`](https://rdrr.io/r/stats/Normal.html),
[`pnorm()`](https://rdrr.io/r/stats/Normal.html),
[`qnorm()`](https://rdrr.io/r/stats/Normal.html),
[`qgamma()`](https://rdrr.io/r/stats/GammaDist.html) and so on; their
`lower.tail`, `log` and `log.p` only as `TRUE` or `FALSE`), such as
`plogis(b0 + b_age * age)` for the probability from a logit, the helpers
in
[`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
`lookup(table, x)` (the value of the largest key at or below `x`) and
`lookup_linear(table, x)` (read between the keys by straight lines, the
last value beyond the last key), each with a third argument for a table
with a second key, such as `lookup(life, age, sex)`. They can refer to
parameters, calculations and the time variables `cycle` (1, 2, ...),
`time` (years at the start of the cycle) and `cycle_length` (years).

`waning_hr(base_hr, time_on_tx, start, duration, type = "linear")` is a
hazard ratio that wanes, as
[`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md):
`base_hr` until `start`, then moving to 1, which it reaches at
`start + duration`, linearly (`"linear"`), linearly on the log scale
(`"exponential"`) or at once at `start` (`"instant"`); the type, in
quotes, is the only text formulas take. In a cycle, read it at the
middle of the cycle, as in
`apply_hr(p, waning_hr(hr, time + cycle_length / 2, 3, 2))`: an effect
that stops at year 3 then stops in the cycle that starts at year 3, and
a linear waning takes about the cycle's mean hazard ratio. Read at
`time`, the start of the cycle, an effect lasts a cycle longer.

The transitions from a state and its state values can also depend on the
time spent in the state: `cycle_in_state` is 1 in the first cycle in the
state, 2 in the second, and so on, and `time_in_state` is
`(cycle_in_state - 1) * cycle_length` years. People who arrive in a
state are in their first cycle there in the next cycle, the starting
cohort is in its first cycle, and leaving the state and coming back
starts the count again. A state whose formulas use either variable,
directly or through calculations, in any strategy, is split into tunnel
states, one per cycle spent in it (up to its `max_cycle_in_state`);
results are reported for the state as a whole. Entry values cannot use
these variables.

A strategy can start with shares of its own in `initial_shares`, such as
the outcomes of a test or of surgery before the cohort enters the Markov
model: a formula for each state, with `C` (or `#`) in one row for 1
minus the others; a state without a row starts with none. A strategy
without rows starts with the `initial` column of `states`. The formulas
are evaluated once for each run before the first cycle, so the
sensitivity analyses vary them, and cannot use `cycle`, `time`,
`cycle_in_state` or `time_in_state`, directly or through calculations.
The starting cohort does not count as entering its states, so it has no
values on entry, as with `states`. Partitioned survival models and
simulations do not use `initial_shares`.

One-off costs and QALYs counted at the start, such as an operation that
starts a strategy, go in `start_values`: for each strategy and state,
the value per person who starts in the state. They are counted once, for
the starting shares (at time 0 in a partitioned survival model), without
discounting or within-cycle correction, and are included in cycle 1 of
the results by cycle. Like the starting shares, they are evaluated once
for each run, so the sensitivity analyses vary them, and cannot use
`cycle`, `time`, `cycle_in_state` or `time_in_state`. Values on entry
count the people who enter a state during the model instead. Simulations
do not use `start_values`.

With `type = "psm"`, a partitioned survival model, the share of the
cohort in each state comes from survival curves instead of transitions.
For each strategy and each alive state, `curves` gives a formula of
`time` (years since the start) for the share of the cohort in that state
or in an alive state listed before it in `states`. With the states
progression-free, progressed and dead, the curve of progression-free is
the progression-free survival (PFS) and that of progressed the overall
survival (OS), so that progressed is OS - PFS and dead is 1 - OS;
[`surv_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and the other `surv_*()` functions give such curves. The curves are
evaluated at the start (`time` 0) and at the end of each cycle, where
`cycle` is the number of cycles completed; a curve above the curve of a
later state is lowered to it, with a warning, so that no share is
negative.

A curve can also be built cycle by cycle with `surv_from_tp(p)`, which
is 1 at time 0 and, at the end of cycle t, the product of `1 - p` over
the cycles 1 to t. `p`, the probability of leaving the curve in a cycle,
is evaluated as transitions are: in each cycle, with `cycle` the cycle
and `time` the years at its start. Built from a curve's own
probabilities, it is the curve:
`surv_from_tp(tp_weibull(time, cycle_length, shape, scale))` is
`surv_weibull(time, shape, scale)` at every cycle boundary, and with
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
the curve to the power of the hazard ratio. The rest of the formula is
evaluated at the cycle boundaries, so
`surv_from_tp(max(tp_weibull(time, cycle_length, shape, scale), p_gp))`
keeps the hazard at or above that of the general population (`p_gp`, a
cycle's probability of death, for example from a life table read with
`lookup()` and made a cycle's with
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
`surv_weibull(time, shape, scale) * surv_from_tp(p_gp)` adds it
(relative survival) and
`min(surv_weibull(time, shape, scale), surv_from_tp(p_gp))` caps the
curve at the population's survival;
[`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) in `p`
lets a treatment's effect wane. Only the curves of a partitioned
survival model can use `surv_from_tp()`, and a `p` below 0 or above 1
stops the run.

Values are evaluated per cycle, as in a Markov model. The model needs
exactly one dead state; values on entry are possible only for it (they
count the new deaths: the curves do not say who enters the other
states), and no formula can use `cycle_in_state` or `time_in_state`. The
curves at time 0 give the starting shares, so the `initial` column of
`states` is not used. A Markov model ignores `curves` and a partitioned
survival model ignores `transitions`, so a model keeps both when its
type changes.

With `type = "des"`, a patient-level simulation (a discrete event
simulation), each of `patients` simulated people goes through each
strategy, and PExEasy's simulation engine (adapted from WARDEN) runs the
model: see
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
for its settings. Time is in years. `items` are values each run, each
patient or each patient in each strategy has; `events` can happen to a
patient; `reactions` say when events happen and what changes when they
do; `outcomes` say which items are costs, utilities (QALYs per year) or
other values, counted over time or once at an event. Life years are the
time over which values count, up to the patient's last event (see
`accumulate` in
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)).
A formula of an item or a reaction can use parameters, calculations,
items defined before it (run items before patient items, those before
items of a patient in a strategy) and the built-in names `patients` (the
number of patients), `run` (the PSA sample, 1 otherwise), `patient` (1,
2, ...), `strategy` (its name, as text), and in reactions to events
`time` (years since the start) and `previous_time` (the time of the
patient's previous event). At the start, a formula can use the time of
an event that rows above it schedule for every strategy its row is for
(`Inf` when none of those rows applied). Besides the functions of other
formulas, simulation formulas can use text in quotes,
`if (...) a else b`, `&&`, `||`, `x[k]`, `x[[k]]`,
[`c()`](https://rdrr.io/r/base/c.html),
[`rep()`](https://rdrr.io/r/base/rep.html),
[`seq()`](https://rdrr.io/r/base/seq.html),
[`sum()`](https://rdrr.io/r/base/sum.html),
[`length()`](https://rdrr.io/r/base/length.html),
[`unlist()`](https://rdrr.io/r/base/unlist.html), random numbers such as
[`rexp()`](https://rdrr.io/r/stats/Exponential.html) and
[`runif()`](https://rdrr.io/r/stats/Uniform.html), quantile and
distribution functions such as
[`qexp()`](https://rdrr.io/r/stats/Exponential.html),
[`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) and, in
reactions to events, `get_event("name")` (the time an event is scheduled
for), `has_event("name")` and `next_event_time()` (the time of the
patient's next event; an error in the reaction to the last one, such as
death). A call of
[`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) is
checked before the run: its distribution, the coefficients the
distribution needs and uses, the arguments after `coef3`, which take
their full names (`beta_tx`, `seed`), and the numbers written in the
formula. `"poisgamma"` (and
[`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md))
draws the times of a patient's recurring events up to `obs_time`, 1
unless it is given, as a list, whose times
[`unlist()`](https://rdrr.io/r/base/unlist.html) reads
(`return_ind_rate` and `return_df`, which make it return more, are
refused): `unlist(draw_tte(1, "poisgamma", rate, obs_time = 100))`, as
does `[[1]]` for one draw;
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
warns of a draw without `obs_time`.
`qtimecov(luck, a, b, dist, dt, max_time, start_time)` gives the time to
an event whose distribution's parameters `a` and `b` are formulas in
which `at` is the time: the rate of `"exp"` (no `b`); the shape and rate
of `"gamma"`; the mean and standard deviation of the log of the time for
`"lnorm"`; the mean and standard deviation of `"norm"`; the shape and
scale of `"weibull"` and `"llogis"`; the shape and scale of
`"weibullPH"`, whose cumulative hazard is `b` times the time to the
power `a` (flexsurv's), so a hazard ratio multiplies `b`; the shape and
rate of `"gompertz"` (the help of
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) does not
list `"weibullPH"`, which it takes). Each value must be a finite number:
the means of `"lnorm"` and `"norm"` can be any finite number; the rates
of `"exp"` and `"gompertz"` and the scale of `"weibullPH"` can be 0 (no
hazard until the formula changes it); the others must be above 0, a
Gompertz shape too
([`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) gives
no time for a shape of 0 or below), and `luck` must be 0 or more and
below 1. They are checked before the run, or as it runs.
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)
evaluates `a` and `b` at `start_time` and every `dt` years after it and
keeps them until the next step, so its time is that of the curve whose
`a` and `b` change at the steps: exact where they change only there
(such as `dt = 1` from a `start_time` of whole years, for changes at
whole years) and closer with a smaller `dt` otherwise. `max_time` and
`start_time` are times of the simulation, like `time`: a time after
`max_time` comes back as `max_time`.
`adj_val(from, to, by, value, discount, vectorized)` gives the average
of the formula `value` of the time `at`, evaluated every `by` years from
`from` to `to` and weighted by the discounting at the rate `discount`,
such as the built-in `discount_effects` (or `discount_costs`): `from`
and `to` must each be one finite number (`next_event_time()` gives no
time at a patient's last event), `by` a number above 0 and `discount` a
rate of 0 or more and below 1, checked before the run, or as it runs;
with `vectorized = TRUE`, `value` is evaluated once for all the times,
which is faster, and must give one value for each time
([`ifelse()`](https://rdrr.io/r/base/ifelse.html) rather than `if`,
[`pmin()`](https://rdrr.io/r/base/Extremes.html) rather than
[`min()`](https://rdrr.io/r/base/Extremes.html)), without missing
values. `patient_value("name")` is the patient's value in
`patient_data`, [`paste0()`](https://rdrr.io/r/base/paste.html) joins
values as text (as in seeds made from the patient and the run) and `NA`
is a missing value, such as the time of an event that has not happened
yet; an outcome or a time of an event that is missing stops the
simulation. Calculations are evaluated once per run and cannot use the
built-in names. A simulation does not use states, transitions, curves,
state values or entry values, which a model keeps when its type changes.

In `transitions`, `curves`, `initial_shares`, `state_values`,
`entry_values`, `start_values` and `node_values`, a row with `strategy`
set to `NA` (or `""`) is copied to every strategy that does not have its
own row for the same item. The stored model always lists every strategy
explicitly.

In a decision tree, everyone in a strategy starts at the root and takes
one branch at each chance node (a node with branches), with the
probabilities of the strategy, until an end node (a node without
branches). The probability of reaching a node is the product of the
probabilities on its path, and the costs, QALYs and life years of a
strategy are the sums over the nodes of that probability times the
node's values, without discounting: a tree has no time. Its formulas use
parameters, calculations and tables, but not `cycle`, `time`,
`cycle_length`, `cycle_in_state` or `time_in_state`, and a tree does not
use the cycles, states, transitions, observed survival or calibration of
cohort models. In a tree, `probability` and `ly` cannot name cost
categories.

A model is a list of these tables and can be edited in R, for example
`m$parameters$value[1] <- 0.2` or `m$settings$n_cycles <- 40`. Every
function that takes a model reads it as `pex_model()` reads its
arguments: missing columns get their defaults, numbers given as text
become numbers, and a row added with a blank strategy is copied to the
strategies without their own row. Names that are not part of a model (a
misspelled element, setting or column, such as `m$settings$horizon` or a
column `SE`) are ignored with a warning, by `pex_model()` too.

Each table can also be a list of its columns, such as
`list(name = c("a", "b"), value = c(0.1, 0.2))`, read as the data frame
of the same columns. Each column holds one value per row, or one value
for all rows; an element `NULL` is no column, as in
[`data.frame()`](https://rdrr.io/r/base/data.frame.html), and two
columns of one name, in a list or a data frame, are refused.

A model's text is kept as UTF-8, so that files, links, reports and the
app's downloads keep its accents in any locale. Text that R marks as
Latin-1 is converted. Text of unknown encoding, such as text typed in a
script or read from a file whose encoding was not given, is read as
UTF-8 when it is valid UTF-8; otherwise in the session's encoding when
that is not UTF-8, as R reads it, or else as Windows-1252, the code page
of spreadsheets saved on Windows. Model files must be UTF-8.

## See also

[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md),
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md),
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
[`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md),
[`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)

## Examples

``` r
m <- pex_model(
  name = "Two-state example",
  settings = pex_settings(n_cycles = 10),
  states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                      dead = c(FALSE, TRUE)),
  strategies = c("Usual care", "New drug"),
  parameters = data.frame(name = c("p_death", "hr"), value = c(0.1, 0.7),
                          dist = c("beta", "lognormal"), se = c(0.01, 0.1)),
  transitions = data.frame(
    strategy = c(NA, "Usual care", "New drug", NA),
    from = c("Alive", "Alive", "Alive", "Dead"),
    to = c("Alive", "Dead", "Dead", "Dead"),
    expression = c("C", "p_death", "apply_hr(p_death, hr)", "1")),
  state_values = data.frame(
    strategy = c(NA, "Usual care", "New drug"),
    state = "Alive", value = c("utility", "cost", "cost"),
    expression = c("0.8", "1000", "3000"))
)
m
#> PExEasy Markov model: Two-state example 
#>   States:      Alive, Dead 
#>   Strategies:  Usual care, New drug 
#>   Parameters: 2 (2 with a PSA distribution), calculations: 0
#>   Cycles:     10 of 1 year (horizon 10 years)
#>   Discount:   costs 3.5%, effects 3.5% (start of cycle); correction: trapezoid

# A partitioned survival model with Weibull curves and monthly cycles
psm <- pex_model(
  type = "psm",
  settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120),
  states = data.frame(name = c("Progression-free", "Progressed", "Dead"),
                      dead = c(FALSE, FALSE, TRUE)),
  strategies = c("Usual care", "New drug"),
  parameters = data.frame(name = "hr", value = 0.7),
  curves = data.frame(
    strategy = c("Usual care", "New drug", NA),
    state = c("Progression-free", "Progression-free", "Progressed"),
    expression = c("surv_weibull(time, 1.3, 1.5)",
                   "surv_weibull(time, 1.3, 1.5)^hr",
                   "surv_weibull(time, 1.1, 4)")),
  state_values = data.frame(state = c("Progression-free", "Progressed"),
                            value = "utility", expression = c("0.8", "0.6"))
)
pex_run(psm)$summary
#>     strategy cost     qaly       ly cost_undisc qaly_undisc ly_undisc
#> 1 Usual care    0 2.253987 3.311248           0    2.467589  3.650833
#> 2   New drug    0 2.334243 3.311248           0    2.555007  3.650833

# A patient-level simulation: each patient's time to death is drawn from
# an exponential distribution, whose rate the new drug lowers
des <- pex_model(
  type = "des",
  settings = pex_settings(patients = 500),
  strategies = c("Usual care", "New drug"),
  parameters = data.frame(name = c("rate", "hr"), value = c(0.1, 0.7)),
  items = data.frame(name = c("u", "c"),
                     expression = c("0.8", "if (strategy == \"New drug\") 3000 else 1000")),
  events = c("start", "death"),
  reactions = data.frame(
    event = c("", "", "death"), action = c("schedule", "schedule", "end"),
    target = c("start", "death", ""),
    expression = c("0", "rexp(1, if (strategy == \"New drug\") rate * hr else rate)", "")),
  outcomes = data.frame(variable = c("u", "c"), kind = c("qaly", "cost"))
)
summary(pex_run(des))
#> Results (discounted)
#>  Strategy   Cost   QALYs Life years
#>  Usual care 7,165  5.732 7.165     
#>  New drug   27,751 7.400 9.250     
#> 
#> Compared with Usual care (threshold GBP 20,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB   Quadrant                   
#>  New drug 20,586    1.668      12,339 12,782 more costly, more effective
#> 
#> Monte Carlo standard errors of the means (the simulated patients are a sample)
#>  Strategy   Cost  QALYs  Inc. cost Inc. QALYs
#>  Usual care 251.0 0.2008 -         -         
#>  New drug   896.2 0.2390 646.3     0.0419    
#> 
#> Full incremental analysis
#>  Strategy   Status    Compared with ICER  
#>  Usual care reference -             -     
#>  New drug   frontier  Usual care    12,339
#> 
#> New drug compared with Usual care: costs GBP 20,586 more and gives 1.668 more
#> QALYs: an ICER of GBP 12,339 per QALY gained. At GBP 20,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 12,782).
#> Efficiency frontier: Usual care -> New drug.

# A decision tree: everyone starts at Start and is cured or not
tree <- pex_model(
  type = "decision_tree",
  strategies = c("Usual care", "New drug"),
  parameters = data.frame(name = c("p_usual", "p_new"),
                          value = c(0.6, 0.75)),
  nodes = data.frame(name = c("Start", "Cured", "Not cured"),
                     parent = c("", "Start", "Start")),
  node_values = data.frame(
    strategy = c("Usual care", "New drug", NA, "Usual care", "New drug",
                 NA, NA, NA),
    node = c("Cured", "Cured", "Not cured", "Start", "Start", "Cured",
             "Not cured", "Start"),
    value = c("probability", "probability", "probability", "cost", "cost",
              "qaly", "qaly", "ly"),
    expression = c("p_usual", "p_new", "C", "100", "900", "0.9", "0.5", "1"))
)
summary(pex_run(tree))
#> Results
#>  Strategy   Cost QALYs Life years
#>  Usual care 100  0.740 1.000     
#>  New drug   900  0.800 1.000     
#> 
#> Compared with Usual care (threshold GBP 20,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB Quadrant                   
#>  New drug 800       0.060      13,333 400  more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy   Status    Compared with ICER  
#>  Usual care reference -             -     
#>  New drug   frontier  Usual care    13,333
#> 
#> New drug compared with Usual care: costs GBP 800 more and gives 0.060 more
#> QALYs: an ICER of GBP 13,333 per QALY gained. At GBP 20,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 400).
#> Efficiency frontier: Usual care -> New drug.
pex_run(tree)$paths
#>     strategy      node      path probability cost qaly ly
#> 1 Usual care     Cured     Cured        0.60  100  0.9  1
#> 2 Usual care Not cured Not cured        0.40  100  0.5  1
#> 3   New drug     Cured     Cured        0.75  900  0.9  1
#> 4   New drug Not cured Not cured        0.25  900  0.5  1
```
