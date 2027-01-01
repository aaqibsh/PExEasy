# A Kaplan-Meier curve with a parametric tail

Joins the Kaplan-Meier curve of the data a curve was fitted to with the
fitted curve at a chosen time: the observed curve during follow-up and
the fitted curve after it, as many submissions to NICE do (NICE DSU TSD
14). The Kaplan-Meier curve becomes a lookup table of the model, and the
formulas follow it before `at` and the fitted curve, scaled to meet it,
from `at` on: S(t) = KM(t) for t \< `at`, and KM(`at`) S_fit(t) /
S_fit(`at`) after. With `fit = "after"`, the tail is instead fitted
again to the data after `at` only, as many appraisals do: to the people
still at risk at `at`, in the time since `at`, so that S(t) = KM(`at`)
S_after(t - `at`) after `at`.

## Usage

``` r
pex_km_tail(
  x,
  at,
  distribution = NULL,
  data = NULL,
  fit = "all",
  weights = "aic"
)
```

## Arguments

- x:

  The curve to follow from `at` on: curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  which keep their data, with `distribution` naming one of them, or one
  curve from
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  or
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  with its patient data in `data`.

- at:

  The time, in the curve's unit, at which the fitted curve takes over:
  within the follow-up of each group, before its Kaplan-Meier curve
  reaches 0.

- distribution:

  For curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  the curve to follow, such as `"weibull"`, or `"average"` for the
  average of all the fitted curves
  ([`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md),
  D415), weighted by `weights`; it can be left out when there is only
  one.

- data:

  For one curve, the patient data: a data frame with the times, in the
  curve's unit, in the column `time`, the events (1 or `TRUE` for an
  event, 0 or `FALSE` for censoring) in the column `event` and, for a
  curve with a formula per group, the groups in the column of the
  curve's formulas that names them.

- fit:

  `"all"` (the default) for the curve as fitted to all the data, scaled
  to meet the Kaplan-Meier curve at `at`, or `"after"` for the same
  distribution fitted again, by
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  with the same groups, unit, clock and cure model, to the times after
  `at` of the people still at risk at `at`, measured from `at`. Its
  parameters are named `<name>_tail_...`, so that they differ from those
  of the curve fitted to all the data; each group needs an event after
  `at`. Only for curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  which keep their data. With `distribution = "average"`, each
  distribution is fitted again and the refitted curves averaged.

- weights:

  With `distribution = "average"`, the weights of the curves in the
  average, as
  [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md)
  takes them: `"aic"` (the default), `"bic"`, `"best"` or numbers.

## Value

A `pex_survival_fit` object, as
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
returns, with the fitted curve's parameters and correlations, its
`formulas` joined to the Kaplan-Meier tables, `tables` (rows of a
model's `tables`: `name`, `x`, `y`, a table per group named `<name>_km`
or `<name>_km_<group>`, from 0 to the last event time at or before
`at`), and `km_at` and `km_fit` (`fit`) in `curve`; with
`fit = "after"`, the parameters, correlations and `statistics` are those
of the curve fitted to the later data.
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds the parameters, correlations and tables to a model.

## Details

A Markov model's probability of the transition in the cycle from t to
t + h is 1 - S(t + h) / S(t) of the joined curve: from the Kaplan-Meier
curve while t + h is at most `at`, the fitted curve's own formula once t
is at least `at`, and both in the cycle that crosses `at`. The
Kaplan-Meier tables are fixed in the probabilistic analysis, where the
fitted curve's parameters vary as they do without them, and the curve
meets the table at `at` in every sample. With `fit = "after"`, the
tail's formulas take the time since `at`, `pmax(t - at, 0)`, so that the
tail starts at 1 and needs no scaling.

## References

Latimer N. *NICE DSU Technical Support Document 14: survival analysis
for economic evaluations alongside clinical trials - extrapolation with
patient-level data*. 2011 (updated 2013).

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)

## Examples

``` r
# Times to death of 200 people followed for up to 4 years, simulated here
set.seed(1)
t <- rweibull(200, shape = 1.2, scale = 5)
trial <- data.frame(years = pmin(t, 4), died = t <= 4)
fits <- pex_fit_survival(trial, "years", "died", "os",
                         distributions = c("weibull", "lognormal"))
# The Kaplan-Meier curve for 3 years, then the Weibull curve
x <- pex_km_tail(fits, at = 3, distribution = "weibull")
x$formulas$survival
#> [1] "ifelse(time < 3, lookup(os_km, time), lookup(os_km, 3) * surv_weibull(time, os_shape, os_scale) / surv_weibull(3, os_shape, os_scale))"
head(x$tables)
#>    name          x     y by
#> 1 os_km 0.00000000 1.000 NA
#> 2 os_km 0.08327660 0.995 NA
#> 3 os_km 0.09062292 0.990 NA
#> 4 os_km 0.09125463 0.985 NA
#> 5 os_km 0.15116639 0.980 NA
#> 6 os_km 0.22434599 0.975 NA
# The Kaplan-Meier curve for 2 years, then a Weibull curve fitted to the
# people still alive at 2 years, in the time since then
later <- pex_km_tail(fits, at = 2, distribution = "weibull", fit = "after")
later$parameters[, c("name", "value", "se")]
#>            name    value        se
#> 1 os_tail_shape 1.038229 0.1292864
#> 2 os_tail_scale 4.108159 0.1695501
```
