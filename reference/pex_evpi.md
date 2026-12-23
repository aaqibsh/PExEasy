# Expected value of perfect information

EVPI from a PSA: the expected net monetary benefit with perfect
information (the mean over samples of the best strategy's NMB) minus the
expected NMB of the strategy that is best on average, per person or,
with `population`, for everyone the decision affects.

## Usage

``` r
pex_evpi(psa, wtp, population = 1)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- wtp:

  Numeric vector of thresholds.

- population:

  Number of people the decision affects, usually from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md);
  the default 1 gives values per person.

## Value

A data frame with `wtp` and `evpi` (per person times `population`), with
the attribute `population`.

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_plot_evpi()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
pex_evpi(psa, wtp = c(0, 5000, 10000))
#>     wtp      evpi
#> 1     0  17.83826
#> 2  5000 431.39441
#> 3 10000 125.82767
pex_evpi(psa, wtp = c(0, 5000, 10000), population = pex_population(1000, 10))
#>     wtp      evpi
#> 1     0  153546.2
#> 2  5000 3713307.8
#> 3 10000 1083085.1
```
