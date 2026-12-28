# Where a model spends its run time

Times a model's base case, and optionally a probabilistic analysis, for
slow models (item 242): each formula's evaluations (calculations,
transitions, values, curves and a tree's probabilities and values, as
the model's checks name them), their number and share of the run's time,
and the rest (checks, matrices and summaries). The formulas of a
simulation's events run inside the simulation engine and are counted
together as the engine's time; its parameters and calculations are timed
as in a cohort model. Times vary from run to run by a few percent.

## Usage

``` r
pex_profile(model, psa = 0)
```

## Arguments

- model:

  A PExEasy model.

- psa:

  The number of samples of a probabilistic analysis to time as well,
  with its time projected to 1,000 samples; 0 for none.

## Value

A `pex_profile`: `formulas`, a data frame of each formula's `where`,
`calls`, `seconds` and `share` of the run, slowest first; `total` and
`other` (the run's seconds, and those outside the formulas); and with a
PSA, `psa_seconds` and `per_1000` (its seconds and their projection to
1,000 samples).

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)

## Examples

``` r
p <- pex_profile(pex_example("hiv"))
p
#> The base case ran in 0.04 seconds: 0 in formulas and 0.04 in checks, matrices and summaries.
#> 
#> Slowest formulas:
#>                                                                 where calls
#>                                                   Calculation 'tot_A'     2
#>                                                   Calculation 'tot_B'     2
#>                                                    Calculation 'p_CD'     2
#>                                                    Calculation 'p_AB'     2
#>                                                    Calculation 'p_AC'     2
#>                                                    Calculation 'p_AD'     2
#>                                                    Calculation 'p_BC'     2
#>                                                    Calculation 'p_BD'     2
#>  Transition 'CD4 200-500' -> 'CD4 below 200' (strategy 'Monotherapy')     1
#>           Transition 'CD4 200-500' -> 'AIDS' (strategy 'Monotherapy')     1
#>  seconds share
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
#>        0    0%
```
