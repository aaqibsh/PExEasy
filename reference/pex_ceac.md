# Cost-effectiveness acceptability curve

For each willingness-to-pay threshold, the probability that each
strategy has the highest net monetary benefit across PSA samples, and
whether it is the strategy with the highest *expected* net monetary
benefit (the cost-effectiveness acceptability frontier). Ties go to the
first strategy.

## Usage

``` r
pex_ceac(psa, wtp)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- wtp:

  Numeric vector of thresholds.

## Value

A data frame with `wtp`, `strategy`, `prob` and `optimal`; for the PSAs
of every scenario
([`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)),
first a column `scenario`, and for those of every subgroup
([`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)),
a column `subgroup`.

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
pex_ceac(psa, wtp = c(0, 5000, 10000))
#>     wtp    strategy  prob optimal
#> 1     0 Monotherapy 0.985    TRUE
#> 2     0 Combination 0.015   FALSE
#> 3  5000 Monotherapy 0.710    TRUE
#> 4  5000 Combination 0.290   FALSE
#> 5 10000 Monotherapy 0.080   FALSE
#> 6 10000 Combination 0.920    TRUE
```
