# Add disability-adjusted life years to a model

Adds DALYs as an outcome counted in its own units (D279): each year in a
state counts its disability weight, and each year after death counts 1,
to the end of the time horizon (the years of life lost).
[`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
then gives each strategy's DALYs and the cost of each DALY averted. Set
the time horizon to the reference life expectancy of the cohort, as the
years lost count only up to it.

## Usage

``` r
pex_add_dalys(model, weights, name = "dalys", discount = TRUE)
```

## Arguments

- model:

  A Markov or partitioned survival model.

- weights:

  Named numbers from 0 to 1: each living state's disability weight. A
  living state not named has 0.

- name:

  The outcome's name.

- discount:

  Whether DALYs are discounted at the effects' rate.

## Value

The model with the outcome and its values in every strategy.

## Details

The disability weights of the Global Burden of Disease studies are
published by IHME (ghdx.healthdata.org) under a non-commercial user
agreement, so they are not included: give the weights that you may use.

## See also

[`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)

## Examples

``` r
m <- pex_add_dalys(pex_example("hiv"), c("CD4 200-500" = 0.05,
                   "CD4 below 200" = 0.2, AIDS = 0.55))
pex_outcomes(pex_run(m))[, c("strategy", "value", "icer")]
#>      strategy    value     icer
#> 1 Monotherapy 14.50728       NA
#> 2 Combination 13.60921 6612.193
```
