# Settings for a PEx Easy model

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
  discount_timing = c("start", "end"),
  correction = c("trapezoid", "start", "end"),
  wtp = 20000,
  currency = "GBP",
  comparator = NA,
  cycle_unit = c("years", "months", "weeks", "days"),
  patients = 1000L,
  simulation_seed = 1L,
  accumulate = c("forward", "backward"),
  patient_rows = c("in_order", "with_replacement", "without_replacement"),
  patient_weight = NA,
  constrained = FALSE
)
```

## Arguments

- cycle_length:

  Cycle length in years (e.g. `1/12` for monthly cycles).

- n_cycles:

  Number of cycles (time horizon = `n_cycles * cycle_length` years).

- discount_costs, discount_effects:

  Annual discount rates for costs and for effects (QALYs and life
  years), e.g. `0.035` for 3.5%.

- discount_timing:

  When each cycle is discounted: `"start"` uses \\(1 + r)^{-(t - 1) h}\\
  (the first cycle is undiscounted), `"end"` uses \\(1 + r)^{-t h}\\,
  for cycle \\t\\ of length \\h\\ years.

- correction:

  Within-cycle correction: `"trapezoid"` (life-table method, the average
  of the cohort at the start and end of each cycle), `"start"` (cohort
  at the start of each cycle) or `"end"` (cohort at the end).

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
  WARDEN's `seed`): the same seed gives the same patients.

- accumulate:

  How a simulation counts values that accrue over time, such as a cost
  per year: `"forward"` (WARDEN's default) counts the value an item has
  after the reactions to an event until the patient's next event, and
  nothing before the first event; `"backward"` (WARDEN's
  `accum_backwards = TRUE`) counts the value an item has at an event
  where a reaction sets it, and at the patient's last event, back to the
  previous such event or to time 0.

- patient_rows:

  How a simulation's patients take the values of the patient data (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)):
  `"in_order"` (simulated patient i has the values of patient i),
  `"with_replacement"` or `"without_replacement"` (the patients are
  drawn from those of the patient data with WARDEN's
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

  `TRUE` runs a simulation with WARDEN's constrained engine, in which
  the patients of a strategy share the model's `resources` (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)):
  the events of all of them are processed in time order, so a patient
  can wait for a unit another patient holds. `FALSE` (WARDEN's default)
  simulates the patients one after another: the units of a resource
  carry over from patient to patient, and a shared value keeps its
  starting value.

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
#> $correction
#> [1] "trapezoid"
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
```
