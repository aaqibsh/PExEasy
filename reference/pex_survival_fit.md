# Survival curves from fitted models

Turns a parametric survival curve fitted with flexsurv into PExEasy
inputs: a parameter for each estimate, with the standard errors and
correlations of the fit, and the formulas of the curve for each
covariate pattern, such as each treatment arm. Each curve has a survival
formula, for the curves of a partitioned survival model, and a formula
of the probability of the event in each cycle, for the transitions of a
Markov model.
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds the parameters to a model.

## Usage

``` r
pex_survival_fit(
  fit,
  name,
  unit = "years",
  clock = "time",
  newdata = NULL,
  standardize = NULL
)
```

## Arguments

- fit:

  A model fitted with flexsurv's `flexsurvreg()`, with distribution
  `"exp"`, `"weibull"`, `"weibullPH"`, `"gompertz"`, `"llogis"`,
  `"lnorm"`, `"gamma"` or `"gengamma"`, with `flexsurvspline()`
  (Royston-Parmar splines of log time, on the hazard, odds or normal
  scale), or a mixture or non-mixture cure model fitted with
  flexsurvcure's `flexsurvcure()`, with one of those distributions and
  the link `"logistic"`, `"loglog"`, `"probit"` or `"identity"`.

- name:

  Prefix of the parameter names, such as `"os"`: the parameters are then
  `os_shape`, `os_scale` and so on, and a covariate's coefficient is
  `os_groupPoor` (`os_shape_groupPoor` on an ancillary parameter).

- unit:

  Unit of time of the fit: `"years"`, `"months"`, `"weeks"` or `"days"`.
  The formulas convert the model's years to it.

- clock:

  The curve's clock: `"time"`, the time since the start of the model, or
  `"time_in_state"`, the time since entering the current state, for the
  transitions out of a state of a Markov model (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).

- newdata:

  A data frame with one row per curve and a column for each covariate of
  the fit, such as one row per treatment arm. Without it, a fit without
  covariates gives one curve, and a fit whose covariates are all factors
  (or text) of the data gives one curve per combination of their levels;
  other fits need it. Other columns, such as the strategy each curve is
  for, are kept in `formulas`. A covariate or a column cannot be named
  `survival`, `probability` or `cure_fraction`, the columns of
  `formulas` that hold formulas, nor, in a cure model, `estimate`,
  `lower` or `upper`, the columns of the element `cure_fraction`.

- standardize:

  A data frame of people, with a column for each covariate of the fit,
  such as the trial's patients: each curve is then the mean of their
  curves (a standardized or marginal curve, as flexsurv's `standsurv()`
  gives), for a varied population rather than one set of covariate
  values. Each row of `newdata` sets the covariates it names for
  everyone, such as the treatment arm, who keep their other covariates;
  without `newdata`, the one curve is that of the people as they are.
  The formulas add up one curve for each different combination of
  covariates, weighted by its number of people, and a formula holds at
  most 5000 characters: round or group continuous covariates, such as
  age in bands of 10 years. The probability of a cycle is 1 - S(t + h) /
  S(t) of the mean curve, and a cure model's cure fraction is the
  people's mean, without an interval.

## Value

A `pex_survival_fit` object, a list with

- `parameters` and `correlations`: rows in the format of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md);

- `formulas`: a data frame with one row per curve, with the columns of
  `newdata` (or the levels of the covariates), `survival` (a `surv_*()`
  formula), `probability` (a `tp_*()` formula) and, for a cure model,
  `cure_fraction`;

- `curve`: the `name`, `distribution`, `label`, `unit` and `clock`; for
  a cure model also `cure` (`"mixture"` or `"non_mixture"`) and `link`;
  for a spline, `knots`, its knots on log time; `relative = TRUE` for a
  fit with background hazards; and, for standardized curves,
  `standardized`, the number of people;

- `statistics`: the number of people `n`, the `events`, the
  `log_likelihood`, `aic`, `bic` (with the number of people, as
  flexsurv's [`BIC()`](https://rdrr.io/r/stats/AIC.html)) and
  `bic_events` (with the number of events, as some prefer), or `NULL` if
  the fit does not keep them;

- for a cure model, `cure_fraction`: a data frame with a row per curve,
  the columns of `newdata` (or the levels of the covariates), and the
  cure fraction's `estimate` with the `lower` and `upper` ends of its
  95% interval, from the normal distribution of the cure fraction on the
  scale of the link.

## Details

Each parameter is on the scale on which flexsurv estimated it. A
parameter estimated on the log scale, such as a Weibull shape or scale,
is lognormal, with its value (the median) at the exponential of the
estimate and its standard error on the log scale. Every other estimate,
such as a Gompertz shape, a spline coefficient or a covariate's
coefficient, is normal. Parameters fixed in the fit are fixed. With the
correlations of the fit's covariance matrix, the probabilistic analysis
draws the parameters from the multivariate normal distribution that
flexsurv's `normboot.flexsurvreg()` draws them from.

Covariates act as in flexsurv: a parameter estimated on the log scale is
multiplied by the exponential of each coefficient times the covariate's
value, and the others have the coefficient times the value added. The
formulas write this out, such as `rfs_scale * exp(rfs_groupPoor)`, so
that each one gives flexsurv's survival for its covariate values, at any
time. A curve for a group is the curve at the covariate values given,
not the average of the curves of the people in the group; with numeric
covariates such as age, the two differ (Latimer 2011).

A cure model fitted with flexsurvcure's `flexsurvcure()` has a cure
fraction theta, the share of people who never have the event, and a
curve S(t) for the others. The survival of a mixture model is theta +
(1 - theta) S(t), and that of a non-mixture model is theta^(1 - S(t)).
The cure fraction is a normal parameter on the scale of the fit's link,
such as `rfs_logit_theta` for the logistic link, and the formulas turn
it into a share with
[`plogis()`](https://rdrr.io/r/stats/Logistic.html), `exp(-exp())` or
[`pnorm()`](https://rdrr.io/r/stats/Normal.html). As in flexsurvcure,
the covariates of the fit's formula act on the cure fraction and those
of `anc` on the other parameters. The column `cure_fraction` of
`formulas` gives the cure fraction of each curve, and the element
`cure_fraction` its value with a 95% interval. A cure fraction is an
extrapolation: check that it is plausible (Rutherford et al. 2020). With
the logistic, log(-log) or probit link, a cure fraction below 0.0001
means that the fit has stopped on its way towards a cure fraction of 0,
where the likelihood keeps rising with no maximum and the estimate and
its standard error are not reliable; `pex_survival_fit()` then warns.

With the identity link, the cure fraction is normal on its own scale, so
the probabilistic analysis can draw it below 0 or above 1. A value above
1, or below 0 in a non-mixture model, gives a survival or a probability
that is not between 0 and 1, which stops the model; in a mixture model,
a value a little below 0 runs until the survival falls below 0, which
can be after the time horizon. `pex_survival_fit()` warns when a cure
fraction is below 0 or above 1, as a group's can be; when it is exactly
0 or 1 with a standard error, a bound where flexsurvcure's fit stops;
and when its distribution gives values outside 0 to 1 in more than 0.1%
of the samples. In a model,
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
warns when the cure fraction's distribution gives values below 0 in more
than 0.1% of the samples. The other links keep the cure fraction between
0 and 1.

A spline fit's formulas write its knots out, and its label gives their
number, such as "spline, hazard scale, 2 internal knots". Its curve
falls at each event, as the likelihood needs, but can rise between
events, so that its survival rises where the spline of log time falls;
such a curve is not a survival curve, and `pex_survival_fit()` warns of
the first covariate pattern where it does, with the knots around the
fall.

A fit with background hazards (flexsurv's `bhazard`), such as the
hazards of a life table, estimates the excess hazard alone: its curve is
a relative survival curve, to be combined with the population's survival
in the model. `pex_survival_fit()` then warns.

## References

Amdahl J. flexsurvcure: flexible parametric cure models. R package
version 1.3.3; 2025.

Jackson C. flexsurv: a platform for parametric survival modeling in R.
*Journal of Statistical Software*. 2016;70(8):1-33.

Latimer N. *NICE DSU Technical Support Document 14: survival analysis
for economic evaluations alongside clinical trials - extrapolation with
patient-level data*. 2011 (updated 2013).

Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical
Support Document 21: flexible methods for survival analysis*. 2020.

## See also

[pex_survival](https://pexeasy.ipen.page/reference/pex_survival.md) for
the formulas,
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
and
[`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
to compare a model's survival with the data.

## Examples

``` r
fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group,
                             data = flexsurv::bc, dist = "weibull")
pex_survival_fit(fit, "rfs")
#> Survival curve 'rfs': Weibull, fitted in years; formulas on the clock 'time'
#> 686 people, 299 events; log-likelihood -811.94, AIC 1631.88, BIC 1650.01 counting people, 1646.69 counting events
#> 
#>             name      dist     value       se
#>        rfs_shape lognormal  1.379650 0.048409
#>        rfs_scale lognormal 11.422900 0.111429
#>  rfs_groupMedium    normal -0.613589 0.126901
#>    rfs_groupPoor    normal -1.212210 0.125572
#> 
#> 6 correlations between the parameters
#> 
#> group = Good
#>   survival:    surv_weibull(time, rfs_shape, rfs_scale)
#>   probability: tp_weibull(time, cycle_length, rfs_shape, rfs_scale)
#> 
#> group = Medium
#>   survival:    surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupMedium))
#>   probability: tp_weibull(time, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupMedium))
#> 
#> group = Poor
#>   survival:    surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor))
#>   probability: tp_weibull(time, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupPoor))

# Curves for two strategies, with monthly probabilities from the time in
# the current state
x <- pex_survival_fit(fit, "rfs", clock = "time_in_state",
                      newdata = data.frame(strategy = c("Standard", "New"),
                                           group = c("Poor", "Medium")))
x$formulas
#>   strategy  group
#> 1 Standard   Poor
#> 2      New Medium
#>                                                                   survival
#> 1   surv_weibull(time_in_state, rfs_shape, rfs_scale * exp(rfs_groupPoor))
#> 2 surv_weibull(time_in_state, rfs_shape, rfs_scale * exp(rfs_groupMedium))
#>                                                                            probability
#> 1   tp_weibull(time_in_state, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupPoor))
#> 2 tp_weibull(time_in_state, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupMedium))
x$parameters[, c("name", "value", "dist", "se")]
#>              name      value      dist         se
#> 1       rfs_shape  1.3796518 lognormal 0.04840902
#> 2       rfs_scale 11.4228619 lognormal 0.11142916
#> 3 rfs_groupMedium -0.6135892    normal 0.12690138
#> 4   rfs_groupPoor -1.2122137    normal 0.12557210

# The curve of all 686 women: the mean of their curves, each with her
# prognostic group
pex_survival_fit(fit, "rfs", standardize = flexsurv::bc)$formulas
#>                                                                                                                                                                                               survival
#> 1 (229 * surv_weibull(time, rfs_shape, rfs_scale) + 229 * surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupMedium)) + 228 * surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor))) / 686
#>                                                                                                                                                                                                                                                                                                                                                                                                                                                          probability
#> 1 1 - (229 * surv_weibull((time + cycle_length), rfs_shape, rfs_scale) + 229 * surv_weibull((time + cycle_length), rfs_shape, rfs_scale * exp(rfs_groupMedium)) + 228 * surv_weibull((time + cycle_length), rfs_shape, rfs_scale * exp(rfs_groupPoor))) / pmax(229 * surv_weibull(time, rfs_shape, rfs_scale) + 229 * surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupMedium)) + 228 * surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor)), 1e-300)
```
