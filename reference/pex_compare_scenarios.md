# Compare strategies in every scenario

Compares strategies with a comparator in the base case and in every
scenario of a
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
result, as
[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
does.

## Usage

``` r
pex_compare_scenarios(
  x,
  intervention = NULL,
  comparator = NULL,
  wtp = NULL,
  natural = NULL
)
```

## Arguments

- x:

  A `pex_scenarios` object from
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md).

- intervention:

  Strategies to compare with the comparator; by default all the others.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- natural:

  Optional name of an outcome counted in its own units, whose difference
  and cost per outcome avoided (or gained, when more are better) are
  added (L34).

## Value

A data frame with one row per strategy and scenario, the base case
first: `scenario`, `strategy`, `comparator`, `inc_cost`, `inc_qaly`,
`icer`, `inmb`, `inmb_change` (the INMB minus that of the base case),
`quadrant` and `cost_effective`; with `natural`, also `inc_outcome` (the
difference in the outcome) and `cost_per_outcome`.

## See also

[`pex_plot_scenarios()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
sc <- pex_run_scenarios(pex_example("hiv"))
pex_compare_scenarios(sc, wtp = 10000)
#>                 scenario    strategy  comparator inc_cost  inc_qaly     icer
#> 1              Base case Combination Monotherapy 5938.198 0.9461822 6275.956
#> 2  Time horizon 10 years Combination Monotherapy 4679.482 0.6478003 7223.649
#> 3 Lamivudine for 3 years Combination Monotherapy 8822.425 1.4099640 6257.199
#> 4    Discount rates 3.5% Combination Monotherapy 6905.715 0.7053097 9791.039
#>        inmb inmb_change                    quadrant cost_effective
#> 1 3523.6247       0.000 more costly, more effective           TRUE
#> 2 1798.5210   -1725.104 more costly, more effective           TRUE
#> 3 5277.2152    1753.591 more costly, more effective           TRUE
#> 4  147.3824   -3376.242 more costly, more effective           TRUE
```
