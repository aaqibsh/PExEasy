# Scenarios of each curve of an average

Adds to a model a scenario for each curve of an average of fitted curves
(D254): the scenario gives that curve all the weight and the others
none, so that the model uses it alone, as the scenario analyses of the
extrapolation that HTA bodies ask for. A curve that the base case
already uses alone has none. A scenario of the same name is replaced.
With several averages, such as of progression-free and overall survival,
it adds a scenario for every combination of their curves (item 167), so
that a partitioned survival model runs with each pair;
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
then gives the results of all of them.

## Usage

``` r
pex_add_curve_scenarios(model, curve, ...)
```

## Arguments

- model:

  A `pex_model` to which the curve was added with
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md).

- curve:

  A curve from
  [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md).

- ...:

  More curves from
  [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md),
  added to the model, for the scenarios of every combination.

## Value

The model with the scenarios, named after the curve and the
distribution, such as "rfs: Weibull", or after each curve's for a
combination, such as "pfs: Weibull; os: Lognormal".

## See also

[`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md),
[`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md)

## Examples

``` r
fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "pfs",
                         distributions = c("weibull", "lognormal",
                                           "gompertz"))
best <- pex_average_curves(fits, weights = "best")
m <- pex_add_survival_fit(pex_example("cancer_psm"), best)
m <- pex_add_curve_scenarios(m, best)
m$scenarios
#>                         scenario            input value
#> 1  No effect on overall survival            hr_os     1
#> 2            Discounting at 1.5%   discount_costs 0.015
#> 3            Discounting at 1.5% discount_effects 0.015
#> 4          Time horizon 10 years     time_horizon    10
#> 5                   pfs: Weibull    pfs_w_weibull     1
#> 6                   pfs: Weibull   pfs_w_gompertz     0
#> 7                   pfs: Weibull  pfs_w_lognormal     0
#> 8                  pfs: Gompertz    pfs_w_weibull     0
#> 9                  pfs: Gompertz   pfs_w_gompertz     1
#> 10                 pfs: Gompertz  pfs_w_lognormal     0
```
