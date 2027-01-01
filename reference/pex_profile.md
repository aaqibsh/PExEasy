# Where a model spends its run time

Times a model's base case, and optionally a probabilistic analysis, for
slow models (item 242): each formula's evaluations (calculations,
transitions, values, curves and a tree's probabilities and values, as
the model's checks name them), their number and share of the run's time,
and the rest (checks, matrices and summaries). The formulas of a
simulation's events run inside the simulation engine and are counted
together as the engine's time; its parameters and calculations are timed
as in a cohort model. Times vary from run to run by a few per cent.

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
`other` (the run's seconds, and those outside the formulas); with a PSA,
`psa_seconds` and `per_1000` (its seconds and their projection to 1,000
samples); and `memory` (survey L52), a row for the base case and one for
the PSA: `peak_mb`, the most of R's memory the run used above what was
in use before it, and `result_mb`, the size of its results. The first
run in an R session also counts R's loading and compiling of PExEasy's
own code: profile twice to see the model's own memory.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)

## Examples

``` r
p <- pex_profile(pex_example("hiv"))
p
#> The base case ran in 0.024 seconds: 0.001 in formulas and 0.023 in checks, matrices and summaries.
#> 
#> Slowest formulas:
#>                                                                 where calls
#>                                                Calculation 'c_lami_t'     1
#>                                                   Calculation 'tot_A'     2
#>                                                   Calculation 'tot_B'     2
#>                                                    Calculation 'p_CD'     2
#>                                                    Calculation 'p_AB'     2
#>                                                    Calculation 'p_AC'     2
#>                                                    Calculation 'p_AD'     2
#>                                                    Calculation 'p_BC'     2
#>                                                    Calculation 'p_BD'     2
#>  Transition 'CD4 200-500' -> 'CD4 below 200' (strategy 'Monotherapy')     1
#>  seconds share
#>    0.001  4.2%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#>    0.000    0%
#> 
#> Memory (R's, in MB): the most used above what was in use before, and the size of the results.
#>        Run Peak Results
#>  Base case 28.4     0.1
```
