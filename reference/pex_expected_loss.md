# Expected loss curves

For each willingness-to-pay threshold, the expected loss of each
strategy: the net monetary benefit given up on average, over the PSA
samples, by choosing it rather than the strategy that is best in each
sample (Alarid-Escudero et al. 2019). The strategy with the lowest
expected loss has the highest expected net monetary benefit, and its
expected loss is the EVPI. Unlike the acceptability curves, which say
how often a strategy is best, the expected loss also counts how much is
lost when it is not.

## Usage

``` r
pex_expected_loss(psa, wtp, population = 1)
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

A data frame with `wtp`, `strategy`, `loss` (per person times
`population`) and `optimal` (the strategy with the highest expected net
monetary benefit, as in
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md); ties go
to the first strategy), with the attribute `population`.

## References

Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H. "Time
traveling is just too dangerous" but some methods are worth revisiting:
the advantages of expected loss curves over cost-effectiveness
acceptability curves and frontier. Value Health. 2019;22(5):611-618.
[doi:10.1016/j.jval.2019.02.008](https://doi.org/10.1016/j.jval.2019.02.008)

## See also

[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
pex_expected_loss(psa, wtp = c(0, 5000, 10000))
#>     wtp    strategy       loss optimal
#> 1     0 Monotherapy   17.83826    TRUE
#> 2     0 Combination 5702.31581   FALSE
#> 3  5000 Monotherapy  431.39441    TRUE
#> 4  5000 Combination 1457.42863   FALSE
#> 5 10000 Monotherapy 3758.23678   FALSE
#> 6 10000 Combination  125.82767    TRUE
```
