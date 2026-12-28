# Add a fitted survival curve to a model

Adds the parameters and correlations of a curve from
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
or [`pex_km_tail()`](https://pexeasy.ipen.page/reference/pex_km_tail.md)
to a model, with the Kaplan-Meier tables of a curve from
[`pex_km_tail()`](https://pexeasy.ipen.page/reference/pex_km_tail.md). A
parameter or table that the model already has is replaced in its place,
so a refitted curve updates a model without changing its formulas, and
the model's correlations between two of the curve's parameters are
replaced by the curve's. The formulas are not added: put
`x$formulas$survival` in the model's curves, or `x$formulas$probability`
in its transitions, where the model does not have them yet.

## Usage

``` r
pex_add_survival_fit(model, x)
```

## Arguments

- model:

  A `pex_model`.

- x:

  A curve from
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  or
  [`pex_km_tail()`](https://pexeasy.ipen.page/reference/pex_km_tail.md).

## Value

The model with the curve's parameters, correlations and tables.

## See also

[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md),
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
m <- pex_example("cancer_psm")
m$curves
#>        strategy            state
#> 1 Standard care Progression-free
#> 2 Standard care       Progressed
#> 3      New drug Progression-free
#> 4      New drug       Progressed
#>                                        expression
#> 1        surv_weibull(time, pfs_shape, pfs_scale)
#> 2          surv_weibull(time, os_shape, os_scale)
#> 3 surv_weibull(time, pfs_shape, pfs_scale)^hr_pfs
#> 4    surv_weibull(time, os_shape, os_scale)^hr_os
# Times to progression or death of 300 people with standard care, simulated
# here, followed for up to 3 years
set.seed(1)
t <- rweibull(300, shape = 1.3, scale = 1.2)
trial <- data.frame(years = pmin(t, 3), event = t <= 3)
fit <- flexsurv::flexsurvreg(survival::Surv(years, event) ~ 1, data = trial,
                             dist = "weibull")
# The curve's parameters are pfs_shape and pfs_scale, so they replace the
# model's and the formulas stay as they are
x <- pex_survival_fit(fit, "pfs")
m <- pex_add_survival_fit(m, x)
m$parameters[1:2, c("name", "value", "dist", "se")]
#>        name    value      dist         se
#> 1 pfs_shape 1.475642 lognormal 0.04680061
#> 2 pfs_scale 1.197969 lognormal 0.04121508
m$correlations
#>   parameter_1 parameter_2 correlation   kind
#> 1    os_shape    os_scale  -0.3000000 normal
#> 2   pfs_shape   pfs_scale   0.2890682 normal
pex_run(m)$summary
#>        strategy     cost     qaly       ly cost_undisc qaly_undisc ly_undisc
#> 1 Standard care 41485.95 1.478743 2.304592    45075.37    1.577705  2.474474
#> 2      New drug 55719.61 1.890885 2.901173    61536.01    2.053664  3.176934
```
