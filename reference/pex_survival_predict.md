# Survival predicted from a fitted curve, with intervals

Survival, hazard or cumulative hazard of each covariate profile of a
fitted curve at chosen times, with confidence intervals.

## Usage

``` r
pex_survival_predict(
  fit,
  times = NULL,
  type = c("survival", "hazard", "cumhaz", "hazard_ratio", "difference", "ratio", "rmst",
    "rmst_difference", "quantile"),
  level = 0.95,
  n_sim = 1000L,
  seed = 12345L,
  distribution = NULL,
  reference = 1L,
  probs = 0.5,
  max_time = 100
)
```

## Arguments

- fit:

  A `pex_survival_fit` from
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
  or the result of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  of which the curve with the lowest AIC is used unless `distribution`
  names another.

- times:

  Times at which to predict, in the time of the curve's formulas: years
  since the start, or since entering the state for a curve with the
  clock `"state"`.

- type:

  `"survival"`, `"hazard"` (per year), `"cumhaz"` (the cumulative
  hazard), `"hazard_ratio"` (against `reference`; times above 0),
  `"difference"` or `"ratio"` of survival against `reference`, `"rmst"`
  (the restricted mean survival in years to each time),
  `"rmst_difference"` against `reference`, or `"quantile"` (the time in
  years by which a share `probs` have had the event; `times` not used).

- level:

  Level of the intervals.

- n_sim:

  Number of draws of the parameters for the intervals, up to 100,000; 0
  gives the estimates alone.

- seed:

  Random seed of the draws.

- distribution:

  For the result of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  the name of the curve, such as `"weibull"`.

- reference:

  For the hazard ratio and the contrasts, the profile to compare with:
  its row among the curve's formulas (by default the first, such as the
  first group) or its group.

- probs:

  For `type = "quantile"`, the shares of people who have had the event
  by the quantile, between 0 and 1.

- max_time:

  For `type = "quantile"`, the longest time searched, in years.

## Value

A data frame of class `pex_survival_predict`, with the columns of the
profile (such as the group), `time`, `estimate`, `lower` and `upper`
(`NA` without draws; `probability` in place of `time` for quantiles),
and attributes `type`, `level`, `n_sim` and `curve` (the curve's name
and distribution).
[`pex_plot_survival_predict()`](https://pexeasy.ipen.page/reference/pex_plot_survival_predict.md)
draws it.

## Details

The profiles are those of the fit's formulas: each group of
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
at the covariates' values `at`, each row of the `newdata` of
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
or a standardised curve. For other values of the covariates, fit again
with them in `at` or `newdata`. The estimate evaluates the curve's
formula at the fitted parameters; the interval gives the quantiles of
the formula over `n_sim` draws of the parameters, drawn as the PSA draws
them (with the distributions and correlations of the fit). The
cumulative hazard is -log S(t), and the hazard its slope by central
differences (forward at time 0). The hazard ratio of each profile
against the `reference` profile divides their hazards draw by draw, so
its interval keeps the correlation of the two (item 119); with a group
effect on a proportional-hazards curve it is constant, and with an
accelerated failure time curve it changes over time. The contrasts
`"difference"` and `"ratio"` compare each profile's survival with the
reference's draw by draw in the same way, as do `"rmst_difference"` with
the restricted means; for a standardised curve they are the contrasts of
marginal survival (item 170). `"rmst"` is the restricted mean survival
up to each time, the area under the curve, and `"quantile"` the time by
which a share `probs` of the people have had the event, such as the
median for 0.5, searched up to `max_time` and missing when the curve
does not fall that far (as with a cure curve whose cure fraction is
above 1 - p); both suit a curve from parameters alone, such as a cure
curve of
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
with `n_sim = 0` (item 163).

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)

## Examples

``` r
set.seed(1)
d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
                died = rbinom(120, 1, 0.8),
                arm = rep(c("Standard", "New"), each = 60))
fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
                         distributions = c("weibull", "lognormal"))
p <- pex_survival_predict(fits, times = c(1, 2, 5), n_sim = 500)
p
#> Survival of the Weibull curve 'os', with 95% intervals from 500 draws of its parameters
#>       arm time estimate  lower  upper
#>       New    1   0.9048 0.8542 0.9439
#>       New    2   0.7937 0.7172 0.8597
#>       New    5   0.4973 0.3878 0.5942
#>  Standard    1   0.8281 0.7681 0.8874
#>  Standard    2   0.6469 0.5642 0.7402
#>  Standard    5   0.2680 0.1796 0.3741
pex_plot_survival_predict(pex_survival_predict(fits, seq(0, 10, 0.25),
                                               n_sim = 500))
```
