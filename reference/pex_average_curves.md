# Average fitted survival curves

Combines curves of
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
into one curve whose survival at each time is their weighted mean
(D253), \$\$\bar S(t) = \sum_k w_k S_k(t),\$\$ a way to carry the
uncertainty about which distribution extrapolates best into the model
(Jackson, Sharples and Thompson 2010; NICE DSU TSD 21). By default the
weights are Akaike weights, \\w_k \propto \exp(-\Delta_k / 2)\\ with
\\\Delta_k\\ a curve's AIC less the lowest; `"bic"` uses the BIC
counting people, `"best"` gives the curve with the lowest AIC all the
weight, and numbers give the weights themselves. With
[`pex_add_curve_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_curve_scenarios.md),
a scenario for each curve alone then shows how the results depend on the
extrapolation, as HTA bodies ask (D254).

## Usage

``` r
pex_average_curves(fits, distributions = NULL, weights = "aic")
```

## Arguments

- fits:

  A `pex_survival_fits` object from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- distributions:

  The distributions to average, two or more of `names(fits)`; by default
  all.

- weights:

  `"aic"` (the default), `"bic"`, `"best"`, or the weights, numbers of
  at least 0 in the order of `distributions` (they are made to add up to
  1).

## Value

A `pex_survival_fit` whose `formulas` give the averaged survival and
probability of each group and whose `weights` is a data frame of the
distributions, their AIC and BIC and their weights.

## Details

The curve keeps the parameters of every curve it averages, renamed with
the distribution after the curve's name (`rfs_shape` of the Weibull
curve becomes `rfs_weibull_shape`) so that they do not clash, with their
distributions and correlations, so the PSA varies each curve as its fit
does; the weights are fixed parameters (`rfs_w_weibull`), which a
scenario can change. Its per-cycle probability is \\1 - \bar S(t + h) /
\bar S(t)\\, and 1 where \\\bar S(t)\\ is 0. Add it to a model with
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md).

## References

Jackson CH, Sharples LD, Thompson SG. Structural and parameter
uncertainty in Bayesian cost-effectiveness models. *Journal of the Royal
Statistical Society: Series C*. 2010;59(2):233-253.

Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical
Support Document 21: flexible methods for survival analysis*. 2020.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
[`pex_add_curve_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_curve_scenarios.md)

## Examples

``` r
fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                         group = "group",
                         distributions = c("weibull", "lognormal", "loglogistic"))
avg <- pex_average_curves(fits)
avg$weights
#>   distribution        label      aic      bic       weight
#> 1      weibull      Weibull 1631.884 1650.007 6.351927e-10
#> 2  loglogistic log-logistic 1606.105 1624.228 2.516499e-04
#> 3    lognormal    lognormal 1589.530 1607.654 9.997483e-01
avg$formulas$survival[1]
#> [1] "rfs_w_weibull * (surv_weibull(time, rfs_weibull_shape, rfs_weibull_scale)) + rfs_w_loglogistic * (surv_loglogistic(time, rfs_loglogistic_shape, rfs_loglogistic_scale)) + rfs_w_lognormal * (surv_lognormal(time, rfs_lognormal_meanlog, rfs_lognormal_sdlog))"
```
