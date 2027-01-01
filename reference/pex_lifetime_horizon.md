# A lifetime horizon from the cohort

Finds the time horizon at which nearly everyone has died (item 187): the
model runs over `max_years` and the horizon is the first cycle at which
the share of the cohort alive is below `threshold` in every strategy, a
stopping rule that turns "lifetime" into a number to report. With
`set = TRUE` the model is returned with that horizon.

## Usage

``` r
pex_lifetime_horizon(
  model,
  threshold = 0.01,
  max_years = 100,
  set = FALSE,
  condition = NULL
)
```

## Arguments

- model:

  A Markov or partitioned survival model.

- threshold:

  The share alive below which the cohort counts as gone: 0.01 (1 per
  cent) by default.

- max_years:

  The longest horizon tried, in years.

- set:

  `TRUE` returns the model with the horizon in its settings
  (`n_cycles`).

- condition:

  A stopping rule of your own (item 220), in place of the share alive: a
  formula of the shares in the states (by their names, as valid names
  such as `Sick` or `` `Post MI` `` written plainly), `alive` (the share
  alive), `time` and `cycle`, such as `"Dead > 0.99"` or
  `"Sick + Sicker < 0.001"`; the horizon ends at the first cycle where
  it holds in every strategy.

## Value

With `set = FALSE`, a list with `years` and `cycles` (both `NA` when the
share alive is still above `threshold` at `max_years`), `threshold`, and
`alive`, a data frame of the time of each cycle and each strategy's
share alive then; with `set = TRUE`, the model, unchanged with a warning
when no horizon up to `max_years` is long enough.

## See also

[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)

## Examples

``` r
h <- pex_lifetime_horizon(pex_example("hiv"))
h$years
#> [1] 26
```
