# A formula's value over time

Computes a formula of a Markov or partitioned survival model in each
cycle, with every parameter at its base value, to see how a transition
probability, a cost, a utility, a calculation or any other formula
changes with time. `cycle_in_state` and `time_in_state` are taken as
`cycle` and `time`, as for someone in the state from the start.
`pex_plot_formula()` draws it. With `psa`, the formula is also computed
with each sample's values of the parameters the model shares with the
PSA, and its mean and interval over the samples are added (item 118).

## Usage

``` r
pex_formula_over_time(model, formula, cycles = NULL, psa = NULL, level = 0.95)

pex_plot_formula(model, formula, cycles = NULL, psa = NULL, level = 0.95)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), a
  Markov or partitioned survival model.

- formula:

  The formula, as text, such as `"p_death * hr"`, or the name of a
  calculation.

- cycles:

  The cycles, counted from 1; by default every cycle of the time
  horizon.

- psa:

  A PSA of the model from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  for the formula's interval over its samples; `NULL` for the base
  values alone.

- level:

  The level of the interval.

## Value

A data frame with `cycle`, `time` (years from the start to the start of
the cycle) and `value`; with `psa`, also `mean`, `lower` and `upper`
over the samples, and the attributes `level` and `n_sim`.

## Examples

``` r
m <- pex_example("sick_sicker_time")
head(pex_formula_over_time(m, "r_S1S2_cycle"))
#>   cycle time      value
#> 1     1    0 0.06214397
#> 2     2    1 0.07106454
#> 3     3    2 0.07487246
#> 4     4    3 0.07745773
#> 5     5    4 0.07943872
#> 6     6    5 0.08105391
pex_plot_formula(m, "rate_to_prob(r_S1S2_cycle)")
```
