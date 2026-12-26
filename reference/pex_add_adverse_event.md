# Add a ready-made piece to a model

Common pieces of Markov and partitioned survival models, added with
their parameters and formulas in one step.

## Usage

``` r
pex_add_adverse_event(
  model,
  event,
  probability,
  cost = 0,
  utility_drop = 0,
  weeks = 0
)

pex_add_waning(
  model,
  hr,
  start,
  years,
  type = c("linear", "exponential", "instant"),
  use = TRUE
)

pex_add_background_mortality(
  model,
  country,
  start_age,
  sex = c("both", "male", "female"),
  male_share = 0.5,
  name = "life_table"
)
```

## Arguments

- model:

  A `pex_model` of type `"markov"` or `"psm"`.

- event:

  The adverse event's name, such as `"nausea"`; its letters and digits
  make the parameters' names.

- probability:

  The share of patients who have the event: one number for every
  strategy, or one per strategy, named by strategy.

- cost:

  The cost of one event.

- utility_drop:

  The drop in utility while it lasts.

- weeks:

  How many weeks it lasts.

- hr:

  The name of the parameter or calculation that holds the hazard ratio.

- start:

  The years after the start at which the effect begins to wane.

- years:

  The years over which it wanes to none (not used by `"instant"`).

- type:

  How it wanes: `"linear"`, `"exponential"` or `"instant"`.

- use:

  Whether `<hr>_waned` takes the ratio's place in the formulas.

- country, sex, male_share:

  As in
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md).

- start_age:

  The patients' age at the start.

- name:

  The life table's name in the model.

## Value

The model with the piece added.

## Details

- `pex_add_adverse_event()`: an adverse event that some of each
  strategy's patients have at the start, with its cost and the quality
  of life it takes for some weeks. It adds the parameters
  `p_<event>_<strategy>` (the share of each strategy's patients who have
  it), `c_<event>` (the cost of one), `drop_<event>` (the drop in
  utility) and `weeks_<event>`, and values counted once at the start
  (`start_values`, undiscounted) in the states where patients start: the
  cost in the cost category `adverse_events`, and the QALYs lost, drop x
  weeks for each patient who has it (`weeks_<event>` has the unit weeks,
  which formulas read in years). A second event adds its terms to the
  same values.

- `pex_add_waning()`: a hazard ratio whose effect wanes. It adds the
  parameters `<hr>_wane_start` and `<hr>_wane_years` and the calculation
  `<hr>_waned`,
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) of
  the ratio at the years since the start: the ratio until `start` years,
  1 from `start + years`. With `use = TRUE`, in a Markov model,
  `<hr>_waned` takes the ratio's place in every formula that uses it. A
  partitioned survival model's curve takes a ratio that changes over
  time only cycle by cycle, with `surv_from_tp()` (see
  [pex_survival](https://pexeasy.ipen.page/reference/pex_survival.md)),
  so there `use` must be `FALSE`.

- `pex_add_background_mortality()`: a country's life table, added by
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
  as the least risk of death at each age (settings `mortality_table` and
  `start_age`).

The parameters added are fixed: give them distributions for the PSA. A
piece that would leave the model with errors it did not have is refused,
and the message names them.

## Examples

``` r
m <- pex_example("hiv")
shares <- c(Monotherapy = 0.05, Combination = 0.08)
m <- pex_add_adverse_event(m, "anaemia", shares, cost = 400,
                           utility_drop = 0.1, weeks = 4)
m <- pex_add_waning(m, "rr", start = 2, years = 3)
m <- pex_add_background_mortality(m, "GBR", start_age = 40)
pex_run(m)
#> PExEasy base case: HIV: combination versus monotherapy 
#> 
#>  Strategy    Cost   QALYs Life years
#>  Monotherapy 44,683 7.991 7.991     
#>  Combination 50,634 8.937 8.937     
#> 
#> 3 warning(s); see $checks.
#> 
#> Use summary() for incremental results.
```
