# Define a survival distribution of your own

Defines a parametric survival distribution by its cumulative hazard, for
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
to fit by maximum likelihood beside the built-in distributions and
compare by AIC and BIC (item 210). The fitted curve is like any other:
its parameters, with their standard errors and correlations, go into a
model with
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
and its formulas are the cumulative hazard written out with the model's
time and the curve's parameters.

## Usage

``` r
pex_survival_distribution(
  name,
  cumhaz,
  start,
  positive = names(start),
  location = names(start)[1L],
  hazard = NULL,
  label = name
)
```

## Arguments

- name:

  A name for the distribution, its name in the results of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md):
  letters, digits and underscores, starting with a letter, and not the
  name of a distribution PExEasy has.

- cumhaz:

  The cumulative hazard H(t) as a formula of `t`, the time in the data's
  unit, and the parameters, such as `"(t / b)^a"`. It can use the
  functions of the model's formulas, such as
  [`exp()`](https://rdrr.io/r/base/Log.html),
  [`log()`](https://rdrr.io/r/base/Log.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html).

- start:

  The starting values of the parameters, named by them, such as
  `c(a = 1, b = 5)`.

- positive:

  The parameters that must be above 0, estimated on the log scale; all
  of them by default.

- location:

  The parameter that groups and covariates act on, on its log scale if
  it is positive; the first by default.

- hazard:

  Optionally the hazard h(t) as a formula of the same names; by default
  the derivative of `cumhaz`.

- label:

  A label for tables and plots; `name` by default.

## Value

A `pex_survival_distribution`, for the `custom` argument of
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

## Details

The hazard is the derivative of the cumulative hazard: R's
[`D()`](https://rdrr.io/r/stats/deriv.html) takes it where it can,
otherwise it is computed numerically, unless `hazard` gives it. The
cumulative hazard must be 0 at time 0 and rise with time, at least where
the data are.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
# A Weibull written out by hand, which fits as the built-in one does
own <- pex_survival_distribution("own_weibull", "(t / b)^a",
                                 start = c(a = 1, b = 5))
own
#> Survival distribution 'own_weibull'
#>   cumulative hazard H(t) = (t / b)^a
#>   hazard h(t) = (t/b)^(a - 1) * (a * (1/b))
#>   parameters: a (above 0) starting at 1, b (above 0) starting at 5
#>   groups and covariates act on: a
# \donttest{
if (requireNamespace("flexsurv", quietly = TRUE)) {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                           distributions = "weibull", custom = own)
  summary(fits)[, c("distribution", "log_likelihood", "aic")]
}
#>   distribution log_likelihood      aic
#> 1  own_weibull      -873.2071 1750.414
#> 2      weibull      -873.2071 1750.414
# }
```
