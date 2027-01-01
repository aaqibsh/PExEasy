# Settings for a PExEasy model

Collects the general settings of a model built with
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).
Cohort models (Markov and partitioned survival) use the cycles, the
within-cycle correction and the timing of discounting; patient-level
simulations use the number of patients, the seed and how values
accumulate. Both use the discount rates, the threshold, the currency and
the comparator.

## Usage

``` r
pex_settings(
  cycle_length = 1,
  n_cycles = 20L,
  discount_costs = 0.035,
  discount_effects = 0.035,
  discount_timing = c("start", "end", "middle"),
  discount_steps = c("cycle", "year"),
  discount_after = NA,
  discount_costs_after = NA,
  discount_effects_after = NA,
  cycle_after = NA,
  cycle_length_after = NA,
  correction = c("trapezoid", "start", "end", "simpson", "exact"),
  transitions = c("probabilities", "rates"),
  wtp = 20000,
  currency = "GBP",
  comparator = NA,
  cycle_unit = c("years", "months", "weeks", "days"),
  patients = 1000L,
  simulation_seed = 1L,
  accumulate = c("forward", "backward"),
  patient_rows = c("in_order", "with_replacement", "without_replacement"),
  patient_weight = NA,
  constrained = FALSE,
  event_streams = FALSE,
  state_item = NA,
  group_item = NA,
  arrival = NA,
  mortality_table = NA,
  start_age = NA,
  utility_norms = NA,
  population_shares = NA,
  perspective = c("payer", "societal"),
  warmup = 0,
  psa_copula = c("gaussian", "t"),
  psa_copula_df = 4,
  psa_rng = "Mersenne-Twister",
  time_unit = c("years", "months", "weeks", "days"),
  start_date = NA
)
```

## Arguments

- cycle_length:

  Cycle length in years (e.g. `1/12` for monthly cycles).

- n_cycles:

  Number of cycles (time horizon = `n_cycles * cycle_length` years).

- discount_costs, discount_effects:

  Annual discount rates for costs and for effects (QALYs and life
  years), e.g. `0.035` for 3.5%. In a Markov or partitioned survival
  model, a parameter of the same name holds the rate (item 109): its
  value is this rate, and its DSA range and distribution vary the rate
  in the one-way analyses and the PSA; a scenario that changes the
  parameter changes the rate.

- discount_timing:

  When each cycle is discounted: `"start"` uses \\(1 + r)^{-(t - 1) h}\\
  (the first cycle is undiscounted), `"end"` uses \\(1 + r)^{-t h}\\ and
  `"middle"` uses \\(1 + r)^{-(t - 1/2) h}\\, for cycle \\t\\ of length
  \\h\\ years.

- discount_steps:

  `"cycle"` discounts each cycle at its own time; `"year"`, for cycles
  shorter than a year, discounts every cycle that starts in a year as
  that year's start, middle or end (by `discount_timing`): with
  `"start"`, all the cycles of the first year are undiscounted. Cycles
  of a year or longer are discounted as with `"cycle"`.

- discount_after:

  `NA` (one rate for the whole time horizon), or the years after which
  the discount rates change to `discount_costs_after` and
  `discount_effects_after` (D249): one number, as France's 2.5% falls to
  1.5% after 30 years, or several in increasing order (D261), as the UK
  Green Book's 3% falls to 2.5% after 30 years and to 2.25% after 75.
  Each rate holds for the years of its period (forward rates): a cycle
  discounted at time \\\tau\\ years has the factor \\\prod_k (1 +
  r_k)^{-y_k}\\, where \\y_k\\ is the part of the first \\\tau\\ years
  in period \\k\\; with one change after \\a\\ years, \\(1 + r)^{-a}
  (1 + r')^{-(\tau - a)}\\ for \\\tau \> a\\. A simulation (D413)
  discounts each value at its time by the same factors: those counted
  over time by their integral, those counted per cycle cycle by cycle.

- discount_costs_after, discount_effects_after:

  The annual discount rates after the changes of `discount_after`: one
  rate after every change, or one rate for each change; `NA` keeps the
  rate of the period before.

- cycle_after, cycle_length_after:

  `NA` (cycles of one length), or the years at which the cycles change
  length and their lengths from then on (item 137), as monthly cycles in
  the first year and yearly cycles after:
  `cycle_length = 1/12, cycle_after = 1, cycle_length_after = 1`.
  Several changes go in increasing order, with a length for each. Each
  change falls on a cycle boundary: it is a whole number of cycles of
  the length before it after the change before. `n_cycles` counts all
  the cycles, so 12 monthly and 20 yearly cycles are `n_cycles = 32` (21
  years). Formulas see each cycle's own `cycle_length`; a transition
  probability or a cost per cycle that does not use it is the same in a
  cycle of any length, which the checks point out. For Markov and
  partitioned survival models without a limit on the time in a state
  (tunnels), with the trapezoid, start or end correction.

- correction:

  Within-cycle correction: `"trapezoid"` (life-table method, the average
  of the cohort at the start and end of each cycle), `"start"` (cohort
  at the start of each cycle), `"end"` (cohort at the end) or
  `"simpson"` (Simpson's 1/3 rule: the cohort at the start and end of a
  cycle weighted 1/3 and 2/3 in odd cycles and 2/3 and 1/3 in even ones,
  so that two cycles weight their three boundaries 1, 4 and 1 times 1/3;
  with an odd number of cycles, the last three follow Simpson's 3/8
  rule, and a single cycle the trapezoid), or `"exact"` for a Markov
  model whose transitions are yearly rates (item 207): each person's
  time in each state during the cycle integrated exactly from the rates,
  the integral of the matrix exponential, so that the results are those
  of continuous time at any cycle length.

- transitions:

  What the transition formulas of a Markov model give: `"probabilities"`
  (the default), the probabilities of moving in a cycle; or `"rates"`,
  the yearly rates of moving to each other state, from which each
  cycle's probabilities are the matrix exponential \\\exp(Q h)\\ of the
  rates \\Q\\ times the cycle length \\h\\ (years): a person can then
  move more than once in a cycle, such as from healthy to sick to dead.
  With rates, the move from a state to itself is `C` or absent, and no
  formula can use the time in a state. Other model types ignore it.

- wtp:

  Willingness-to-pay threshold per QALY, used for net monetary benefit
  and in the app.

- currency:

  Currency label used when displaying results.

- comparator:

  Name of the reference strategy for pairwise comparisons. `NA` uses the
  first strategy.

- cycle_unit:

  Unit used to display the cycle length in the app: `"years"`,
  `"months"`, `"weeks"` or `"days"`. It does not change any calculation.

- patients:

  Number of patients a simulation follows in each strategy (1 to
  1,000,000). The same patients go through every strategy.

- simulation_seed:

  Random seed of a simulation (a whole number from 1 to 2,147,483,647,
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)'s
  `seed`): the same seed gives the same patients.

- accumulate:

  How a simulation counts values that accrue over time, such as a cost
  per year: `"forward"` (the default) counts the value an item has after
  the reactions to an event until the patient's next event, and nothing
  before the first event; `"backward"`
  ([`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)'s
  `accum_backwards = TRUE`) counts the value an item has at an event
  where a reaction sets it, and at the patient's last event, back to the
  previous such event or to time 0.

- patient_rows:

  How a simulation's patients take the values of the patient data (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)):
  `"in_order"` (simulated patient i has the values of patient i),
  `"with_replacement"` or `"without_replacement"` (the patients are
  drawn from those of the patient data with
  [`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md),
  at the start of each run: one-way analyses and scenarios draw the base
  case's patients, and each PSA sample and repeated run draws its own).
  With replacement, a simulation can have more patients than the patient
  data.

- patient_weight:

  `NA` (equal weights) or the name of a variable of the patient data
  holding each patient's weight in the draw (at least 0; the weights
  need not add up to 1). Used only when patients are drawn.

- constrained:

  `TRUE` runs a simulation with the constrained simulation engine, in
  which the patients of a strategy share the model's `resources` (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)):
  the events of all of them are processed in time order, so a patient
  can wait for a unit another patient holds. `FALSE` (the default)
  simulates the patients one after another, so a model with resources is
  refused: each patient would find free every unit the patients before
  gave back, and a shared value would keep its starting value (D392).

- event_streams:

  `TRUE` gives each event of a simulation random numbers of its own for
  each patient, the same in every strategy (D397): a patient's reactions
  to an event draw from that event's stream, so that a wait for a
  resource, or a strategy that changes the order of a patient's events,
  changes no other event's numbers, and the strategies keep common
  random numbers. The first events' draws, and the patients' and
  strategies' items, are drawn as without it. `FALSE` (the default)
  draws a patient's reactions from one stream, in the order they happen.
  A constrained model that draws in its reactions needs it (or the draws
  in patient items, or seeded), and warns without it.

- state_item:

  `NA` (none) or the name of an item of a simulation, of the level
  `"patient"` or `"patient_strategy"`, that holds each patient's health
  state: one number, one text or `TRUE`/`FALSE` after each event, at
  most 50 different values. The base case then gives the life years,
  QALYs and costs of each health state
  ([`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)):
  a time between two events counts for the state the patient is in
  during it, and a value counted at an event for the state after the
  event.

- group_item:

  `NA` (none) or the name of an item of a simulation, of the level
  `"patient"`, that holds each patient's group, such as a household or a
  patient and their carer (item 252). In reactions to events,
  `group_count()` gives the number of the other patients of the group
  still in the simulation (and arrived, where patients arrive over
  time), and `group_sum(x)`, `group_mean(x)`, `group_min(x)` and
  `group_max(x)` those of their item `x` (one number each; a sum of none
  is 0, the others `NA`), and a reaction of the action `"signal"` gives
  them an event. The groups need `constrained = TRUE`, so that the
  patients of a strategy share one clock. Draws in reactions are best
  made from patient items (such as `runif(1)` at the patient level read
  with [`qexp()`](https://rdrr.io/r/stats/Exponential.html)), as an
  event signalled by another patient changes the order of a patient's
  own draws.

- arrival:

  `NA` (every patient starts at time 0) or, in a simulation, a formula
  of each patient's arrival time in years, such as
  `"5 * (patient - 1) / patients"` (arrivals spread evenly over 5 years)
  or `"runif(1, 0, 5)"`, for an open population (D330). It is worked out
  once for each patient, before the items of the level `"patient"`
  (which, like formulas, can read it as `arrival`), and is the same in
  every strategy. Formulas keep each patient's own clock: `time`,
  `previous_time`,
  [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md),
  `next_event_time()` and the times that formulas schedule or set as the
  start of an outcome's cycles are times since the patient arrived. On
  the analysis's clock the patient's events happen that much later:
  results are discounted from the start of the analysis and given by its
  years, and patients who share resources meet on it. Survival and the
  share of patients in each state are given by the time since arrival.
  Values must accumulate forward from each event (`accumulate`).

- mortality_table:

  `NA` (none) or, in a Markov or partitioned survival model, the name of
  a lookup table of the yearly probability of death by age, such as a
  country's life table from
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md):
  the risk of death is then never below the general population's. In
  each cycle, the probability of moving from each alive state to the
  dead state is raised to at least the table's at the cohort's age, the
  other moves keeping their proportions; with transitions as yearly
  rates, the rate of death is raised to at least the table's and the
  other rates are kept. Each curve of a partitioned survival model falls
  in each cycle by at least the table's risk of death. The table's
  yearly probabilities are constant hazards within their ages.

- start_age:

  The cohort's age at the start for `mortality_table` and
  `utility_norms`: a number or a formula of the parameters, such as
  `"age_start"`, so that the analyses can vary it. `NA` without either.

- utility_norms:

  `NA` (none) or, in a Markov or partitioned survival model, the name of
  a lookup table of the general population's utility by age, such as
  [`pex_add_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)'s:
  utilities then fall with age as the general population's. Each cycle's
  utilities of the health states are multiplied by the table's mean over
  the cohort's ages in the cycle, divided by its value at the age at the
  start (`start_age`); the table's values hold from their ages to the
  next. Values counted on entering a state or at the start are not
  changed.

- population_shares:

  `NA` (none) or, where `mortality_table` (and `utility_norms`) have a
  second key, such as sex, the cohort's share in each value of the key
  at the start, as `"key: share"` pairs separated by `;`, each share a
  number or a formula of the parameters, such as
  `"1: share_men; 2: 1 - share_men"`, adding up to 1 (D393). The shares
  follow those still alive: each group dies by its own table, so the
  cohort's risk of death in a cycle is that of the mix of the groups'
  survivors, and its utility norm the groups' norms weighted by their
  shares of the general population's time alive in the cycle. Utility
  norms with a second key need the risk of death by the same key.

- perspective:

  `"payer"` (the default) or `"societal"` (D278): the costs counted in
  the results and analyses. The payer's perspective leaves out the cost
  categories, or a simulation's cost outcomes, whose `perspective` is
  `"societal"`, such as lost productivity and informal care;
  [`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md)
  shows both.

- warmup:

  For a simulation with resources of units, the years before the
  statistics of the resources start (item 136): their use, queues, waits
  and costs count from then; 0 counts from the start. The patients'
  costs and QALYs are not changed.

- psa_copula:

  The copula of the PSA's correlations of kind `"normal"` and `"rank"`:
  `"gaussian"` (the default) or `"t"`, Student's t with `psa_copula_df`
  degrees of freedom, whose correlated parameters take extreme values
  together more often (tail dependence; item 227). Pairs of the
  Archimedean kinds (`"clayton"`, `"gumbel"`, `"frank"`) have their own
  copulas whatever this setting.

- psa_copula_df:

  The degrees of freedom of the t copula, above 0 (4 by default); the
  larger, the nearer the Gaussian.

- psa_rng:

  R's random number generator for the cohort PSA's draws (item 232):
  `"Mersenne-Twister"` (R's default), `"L'Ecuyer-CMRG"`,
  `"Wichmann-Hill"`, `"Marsaglia-Multicarry"`, `"Super-Duper"`,
  `"Knuth-TAOCP-2002"` or `"Knuth-TAOCP"`. The session's generator is
  put back afterwards. Simulations keep theirs, which their patients'
  streams need.

- time_unit:

  For a simulation, the unit of its clock (item 221): `"years"` (the
  default), `"months"`, `"weeks"` or `"days"`. Event times, `time` and
  rates in formulas are in that unit; parameters with a unit (column
  `unit`) are converted to it, and those without one are read in it. The
  discount rates stay yearly and are converted to the clock, and the
  results (life years, QALYs accrued over time, results by year,
  survival and the trace of the health states) are given in years. QALYs
  counted at events and every cost stay as computed. Not for models with
  resources of units, whose statistics are kept in years.

- start_date:

  The date of time 0, as year-month-day, such as `"2027-01-01"`, or
  `NA`: results by year then also give the date each year starts (item
  221).

## Value

A list of settings.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
pex_settings(cycle_length = 1 / 12, n_cycles = 120, cycle_unit = "months")
#> $cycle_length
#> [1] 0.08333333
#> 
#> $cycle_unit
#> [1] "months"
#> 
#> $n_cycles
#> [1] 120
#> 
#> $discount_costs
#> [1] 0.035
#> 
#> $discount_effects
#> [1] 0.035
#> 
#> $discount_timing
#> [1] "start"
#> 
#> $discount_steps
#> [1] "cycle"
#> 
#> $discount_after
#> [1] NA
#> 
#> $discount_costs_after
#> [1] NA
#> 
#> $discount_effects_after
#> [1] NA
#> 
#> $cycle_after
#> [1] NA
#> 
#> $cycle_length_after
#> [1] NA
#> 
#> $correction
#> [1] "trapezoid"
#> 
#> $transitions
#> [1] "probabilities"
#> 
#> $wtp
#> [1] 20000
#> 
#> $currency
#> [1] "GBP"
#> 
#> $comparator
#> [1] NA
#> 
#> $patients
#> [1] 1000
#> 
#> $simulation_seed
#> [1] 1
#> 
#> $accumulate
#> [1] "forward"
#> 
#> $patient_rows
#> [1] "in_order"
#> 
#> $patient_weight
#> [1] NA
#> 
#> $constrained
#> [1] FALSE
#> 
#> $event_streams
#> [1] FALSE
#> 
#> $state_item
#> [1] NA
#> 
#> $group_item
#> [1] NA
#> 
#> $arrival
#> [1] NA
#> 
#> $mortality_table
#> [1] NA
#> 
#> $start_age
#> [1] NA
#> 
#> $utility_norms
#> [1] NA
#> 
#> $population_shares
#> [1] NA
#> 
#> $perspective
#> [1] "payer"
#> 
#> $warmup
#> [1] 0
#> 
#> $psa_copula
#> [1] "gaussian"
#> 
#> $psa_copula_df
#> [1] 4
#> 
#> $psa_rng
#> [1] "Mersenne-Twister"
#> 
#> $time_unit
#> [1] "years"
#> 
#> $start_date
#> [1] NA
#> 
```
