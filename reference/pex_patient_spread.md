# The spread of outcomes between patients

Percentiles of each patient's costs, QALYs and life years in a
simulation or a microsimulation (D305), not only their means: how much
one patient's outcomes vary around the average, which the mean and its
Monte Carlo error do not show.

## Usage

``` r
pex_patient_spread(
  x,
  probs = c(0.025, 0.25, 0.5, 0.75, 0.975),
  discounted = TRUE
)
```

## Arguments

- x:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  simulation (`type = "des"`), or of
  [`pex_microsim()`](https://pexeasy.ipen.page/reference/pex_microsim.md).

- probs:

  The percentiles, as probabilities.

- discounted:

  Whether the outcomes are discounted.

## Value

A data frame with a row per strategy and outcome (`cost`, `qaly`, `ly`):
its `mean`, `sd` and a column per percentile.

## See also

[`pex_plot_histories()`](https://pexeasy.ipen.page/reference/pex_plot_histories.md),
[`pex_microsim()`](https://pexeasy.ipen.page/reference/pex_microsim.md)
