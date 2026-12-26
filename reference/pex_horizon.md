# Results by time horizon

Gives the discounted costs, QALYs and life years of every strategy for
every time horizon from one cycle (one year in a patient-level
simulation) to the model's, with the incremental results against a
comparator and the strategy with the highest net monetary benefit at
each horizon.

## Usage

``` r
pex_horizon(results, wtp = NULL, comparator = NULL)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- wtp:

  Willingness-to-pay threshold per QALY; defaults to the model setting.

- comparator:

  Comparator strategy; defaults to the model setting (or the first
  strategy).

## Value

A data frame with one row per strategy and cycle, ordered by strategy
and then cycle: `cycle` (the horizon in cycles), `years` (the horizon in
years), `strategy`, the discounted `cost`, `qaly` and `ly` of a model
with that horizon, the net monetary benefit `nmb`, `inc_cost`,
`inc_qaly` and `inmb` against the comparator (0 for the comparator),
`icer` (only when costs and QALYs move in the same direction, as in
[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md))
and `optimal` (`TRUE` for the strategy with the highest net monetary
benefit at that horizon, the first one on ties), with attributes `wtp`,
`comparator` and `strategies`.

## Details

Nothing that happens in a cycle of a Markov cohort model depends on the
cycles after it, so the results with a horizon of k cycles are the
totals of the first k cycles of the full run, with the same half-cycle
correction and discounting. One run therefore gives the results of every
horizon, exactly as
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) would with
that number of cycles. The values counted at the start (see
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) are
in the first cycle, so every horizon includes them.

A patient-level simulation has no cycles: its horizons are whole years
(`cycle` and `years` are both the horizon in years), and its results
with a horizon of k years are the discounted totals of its first k
years, the yearly results of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

## See also

[`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
h <- pex_horizon(pex_run(pex_example("hiv")))
h[h$optimal & h$cycle %in% c(1, 5, 10, 20), c("years", "strategy", "nmb")]
#>    years    strategy       nmb
#> 1      1 Monotherapy  14650.55
#> 25     5 Combination  65013.94
#> 30    10 Combination 105526.93
#> 40    20 Combination 128146.13
pex_plot_horizon(h, currency = "GBP")
```
