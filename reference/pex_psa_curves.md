# Survival curves and state shares with their PSA interval

The share of each strategy's cohort in each health state, and alive, at
each cycle boundary, at the base values and over the samples of a PSA of
a Markov or partitioned survival model (item 118): the mean and an
interval of the samples beside the base case. In a partitioned survival
model the share alive is overall survival and the first state's share
is, as a rule, progression-free survival. `pex_plot_psa_curves()` draws
them.

## Usage

``` r
pex_psa_curves(psa, level = 0.95, chunk = 250L)

pex_plot_psa_curves(curves, which = NULL)
```

## Arguments

- psa:

  A PSA of a Markov or partitioned survival model from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- level:

  The level of the intervals.

- chunk:

  The number of samples run together, to keep memory small.

- curves:

  The result of `pex_psa_curves()`.

- which:

  The curves to draw, a panel each: states, or `"Alive"`; by default the
  first state and the share alive.

## Value

A data frame with `strategy`, `curve` (a state, or `"Alive"`), `cycle`
(0 at the start), `time` (years), `base`, `mean`, `lower` and `upper`,
and the attributes `level` and `n_sim`.

## See also

[`pex_formula_over_time()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
for any formula with its PSA interval.

## Examples

``` r
psa <- pex_run_psa(pex_example("cancer_psm"), n_sim = 100)
curves <- pex_psa_curves(psa)
head(curves)
#>        strategy            curve cycle       time      base      mean     lower
#> 1 Standard care Progression-free     0 0.00000000 1.0000000 1.0000000 1.0000000
#> 2 Standard care Progression-free     1 0.08333333 0.9610345 0.9611075 0.9401094
#> 3 Standard care Progression-free     2 0.16666667 0.9098004 0.9107790 0.8787996
#> 4 Standard care Progression-free     3 0.25000000 0.8547706 0.8567592 0.8172461
#> 5 Standard care Progression-free     4 0.33333333 0.7986506 0.8015831 0.7563272
#> 6 Standard care Progression-free     5 0.41666667 0.7429227 0.7466708 0.6996366
#>       upper
#> 1 1.0000000
#> 2 0.9750505
#> 3 0.9342624
#> 4 0.8862432
#> 5 0.8349343
#> 6 0.7831330
pex_plot_psa_curves(curves)
```
