# Fit survival curves to data

Fits the standard parametric survival curves to right-censored times by
maximum likelihood: the exponential, Weibull, Gompertz, log-logistic,
lognormal, gamma and generalised gamma (NICE DSU TSD 14), mixture or
non-mixture cure models built on them, or Royston-Parmar spline curves.
Each fit is a curve as from
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md),
with flexsurv's parameters, the standard errors and correlations of the
estimates, and the formulas of the curve for each group, so
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds it to a model. The log-likelihood, AIC and BIC of each fit, and the
plots of the fitted curves and their hazards over the data's, help
choose among them.

## Usage

``` r
pex_fit_survival(
  data,
  time,
  event,
  name,
  group = NULL,
  distributions = .pex_mle_default,
  unit = "years",
  clock = "time",
  cure = "none",
  covariates = NULL,
  at = NULL,
  external = NULL,
  background = NULL,
  standardize = FALSE,
  knots = NULL,
  weights = NULL,
  entry = NULL,
  robust = NULL,
  link = "logistic",
  cure_covariates = NULL,
  on_shape = NULL,
  time_upper = NULL,
  fixed = NULL,
  start = NULL,
  truncation = NULL,
  custom = NULL,
  bayes = NULL
)

# S3 method for class 'pex_survival_fits'
summary(object, ...)

# S3 method for class 'pex_survival_fits'
plot(
  x,
  distributions = names(x),
  max_time = NULL,
  type = "survival",
  at_risk = TRUE,
  smooth = FALSE,
  bandwidth = NULL,
  fitted = FALSE,
  average = NULL,
  general = NULL,
  ...
)
```

## Arguments

- data:

  A data frame with one row per person.

- time, event:

  Names of the columns of `data` with each person's time (above 0) and
  whether it ended with the event (1 or `TRUE`) or was censored (0 or
  `FALSE`).

- name:

  Prefix of the parameter names, as in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).

- group:

  Name of a column of `data` whose values are groups, such as treatment
  arms, or `NULL` for one curve. The first group (the first level of a
  factor, otherwise the first value in sorted order) is the reference.
  Each group needs at least one event. The column cannot be named
  `survival`, `probability` or `cure_fraction`, nor, in a cure model,
  `estimate`, `lower` or `upper`: the curves' tables have columns of
  those names beside it.

- distributions:

  Distributions to fit: any of `"exponential"`, `"weibull"`,
  `"gompertz"`, `"loglogistic"`, `"lognormal"`, `"gamma"` and
  `"gengamma"` (all of them by default), the generalised F `"genf"`,
  with four parameters (only when named), the poly-Weibull
  `"polyweibull"`, two Weibull hazards added (only when named, without
  groups, covariates or cure; item 209), and spline curves on the
  hazard, odds or normal scale with 1 to 5 internal knots, such as
  `"spline_2"`, `"spline_odds_2"` or `"spline_normal_2"` (2 internal
  knots). In [`plot()`](https://rdrr.io/r/graphics/plot.default.html),
  the fitted curves to draw (all of them by default).

- unit:

  Unit of the times in `data`: `"years"`, `"months"`, `"weeks"` or
  `"days"`. The formulas convert the model's years to it.

- clock:

  The curves' clock, as in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).

- cure:

  `"none"` (the default) for the standard curves, or `"mixture"` or
  `"non_mixture"` for a cure model of each distribution.

- covariates:

  Names of columns of patient characteristics, such as age or sex,
  adjusted for as covariates on the location parameter, as flexsurv's
  are by default (D300): numbers as they are, other columns as a
  coefficient for each value but the first. Their coefficients become
  parameters `<name>_<covariate>` (`<name>_<location>(<covariate>)` in a
  cure model), which a simulation's formulas can use with each patient's
  values.

- at:

  The covariates' values of the curves' formulas: a list or a data frame
  of one row, named by the covariates (also those in `cure_covariates`
  and `on_shape`; a number, or a value of a column of values); by
  default the data's means, and for a column of values the share of each
  value, so that each group's curve is that of its average covariates.

- external:

  Survival known from outside the trial, kept near by the fits (D301): a
  data frame with a row per time, `time` (in the data's unit),
  `survival` and its standard error `se`, and, with groups, `group` (the
  group it holds for; blank or left out for every group). A registry's
  survival at 10 years, or an expert's range (an interval from `lower`
  to `upper` at 95% is `survival = (lower + upper) / 2` and
  `se = (upper - lower) / 3.92`), enters each fit's likelihood as a
  normal term for the curve's survival at that time, at the covariates'
  values `at`. The fits' log-likelihoods and AIC are those of the data
  alone, at the estimates that also fit the external survival. Spline
  curves take no external survival.

- background:

  The name of a column holding each person's hazard of death in the
  general population at their time (per unit of the data's times), for
  relative survival (D302): the fits then estimate the excess hazard on
  top of it, with or without cure, as flexsurv's `bhazard` does (Lambert
  et al., 2007), and each curve is a relative survival curve, to be
  combined with the population's survival in the model (its print says
  so). Spline curves take no background hazards.

- standardize:

  `TRUE` for standardised (marginal) curves (L42): each group's curve is
  the mean of the curves of every person's covariates in `data`, as
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)'s
  `standardize` gives them (one curve per different combination of
  covariates, weighted by its number of people), rather than the curve
  at average covariates; refused with `at`, and when the people have too
  many different combinations to write as one formula (round or group a
  continuous covariate).

- knots:

  For spline curves, the times of their internal knots, in the unit of
  the data, increasing and between the first and the last event times
  (item 134); every spline curve asked for must have that many knots. By
  default the knots are flexsurvspline's, at quantiles of the log event
  times.

- weights:

  The name of a column of case weights, numbers of at least 0, such as
  weights from matching to another population (item 122): each person's
  contribution to the likelihood counts their weight times. The
  log-likelihood, AIC and BIC are then those of the weighted likelihood,
  for comparing curves fitted with the same weights, and the
  Kaplan-Meier curve and the data's hazard in the plots are weighted
  too.

- entry:

  The name of a column of entry times, for left-truncated (delayed
  entry) data, such as people who join a registry some time after
  diagnosis (item 122): each person is counted only from their entry
  time, which must be before their time, by dividing their contribution
  by their survival at entry; the Kaplan-Meier curve, the numbers at
  risk and the data's hazard count them from it too.

- robust:

  `TRUE` for robust (sandwich) standard errors and correlations of the
  parameters, from each person's score; by default `TRUE` with
  `weights`, as the weights are not counts of people, and `FALSE`
  otherwise.

- link:

  The link of a cure model's cure fraction: `"logistic"` (the default),
  `"probit"` or `"loglog"` (log(-log)), as flexsurvcure's.

- cure_covariates:

  Names of columns acting on a cure model's cure fraction, on the scale
  of its link, as the covariates of flexsurvcure's formula; numbers and
  other columns as for `covariates`.

- on_shape:

  Names of columns acting on each curve's shape as well: the group
  column, for a group effect that changes over time, or covariates. Not
  with spline curves.

- time_upper:

  The name of a column of the first time each event was seen, for events
  known only to have happened between two times (interval-censored),
  such as progression found at a visit: such a row has the event, its
  last time without it in `time` (0 or later) and a later time in
  `time_upper`. A missing upper time, or one equal to the time, is an
  exact time; censored rows ignore it. Not with spline curves or
  `background`.

- fixed:

  Values at which to hold estimates instead of fitting them, such as
  `list(shape = 1)`: a parameter (on its own scale), the cure fraction
  `theta` (between 0 and 1) or a coefficient as the curve's parameter
  names end, such as `groupB` (on the scale it acts on, such as a log
  scale). They apply to each curve asked for, so each must have them; a
  parameter that covariates act on cannot be held. A held estimate has
  no standard error and is not counted in the AIC. Not with spline
  curves.

- start:

  Starting values of estimates, as `fixed` names them, for a fit that
  does not converge from its own.

- truncation:

  The name of a column of right-truncation times, for data seen only
  because the event happened by then, such as cases found looking back
  from a date (item 211): each person's contribution is divided by the
  chance of the event by their truncation time, 1 - S(R). `Inf` in a row
  is no truncation. Not with spline curves.

- custom:

  A distribution of your own from
  [`pex_survival_distribution()`](https://pexeasy.ipen.page/reference/pex_survival_distribution.md),
  or a list of them, fitted beside `distributions` (item 210), which can
  be `NULL` to fit only these. They take groups and covariates, on their
  `location`, but no cure model, effects on the shape, background
  hazards or external survival.

- bayes:

  `NULL` (the default) for maximum likelihood, or `TRUE` or a list of
  settings for Bayesian fits (item 147): each curve asked for, but not
  the spline curves, is then also fitted by an adaptive random-walk
  Metropolis sampler started at its maximum likelihood fit, with normal
  priors on the estimates' scales (the log scale for positive
  parameters). The list can hold `draws` (kept per chain, 2000), `burn`
  (1000), `chains` (2), `seed` (1), `prior_sd` (10, the standard
  deviation of the priors centred at 0) and `prior`, a named list of
  priors `c(mean, sd)` for estimates named as in `fixed`, such as
  `list(shape = c(0, 0.5))`. The curve's values are then the posterior
  medians, its standard errors and correlations the posterior's, and its
  draws (`samples`) become a set of samples for the PSA when
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds it; [`summary()`](https://rdrr.io/r/base/summary.html) adds the
  DIC, the largest split R-hat and the smallest effective sample size,
  which
  [`pex_mcmc_diagnostics()`](https://pexeasy.ipen.page/reference/pex_mcmc_diagnostics.md)
  gives for each estimate. Not with `weights`.

- ...:

  Not used.

- x, object:

  Curves from `pex_fit_survival()`.

- max_time:

  Longest time of the plot, in the unit of the data; by default the
  longest time in the data.

- type:

  The plot: `"survival"`, the fitted curves over the Kaplan-Meier curve;
  `"hazard"`, the hazard of each fitted curve (per unit of the data's
  times) over the data's hazard, the events divided by the time at risk
  in intervals with equal numbers of events (an interval per 10 events,
  from 1 to 10 intervals); or `"cloglog"`, the Kaplan-Meier cumulative
  hazard of each group against time, both on log scales, as survival's
  `plot.survfit(fun = "cloglog")`; `"residuals"`, each curve's
  Nelson-Aalen cumulative hazard of its Cox-Snell residuals against
  them, which follows the line of equality when the curve suits the data
  ([`pex_fit_residuals()`](https://pexeasy.ipen.page/reference/pex_fit_residuals.md));
  or `"hazard_ratio"`, for curves fitted to groups, each group's hazard
  ratio against the first over time from each curve, with the data's in
  three intervals with equal numbers of events (item 119). The shape of
  a curve's hazard carries on beyond the data and decides the
  extrapolation. On the log cumulative hazard plot, parallel lines
  suggest that one curve with a group effect suits the groups, and
  straight lines suggest a Weibull curve (NICE DSU TSD 14); it shows the
  data only, and `max_time` is not used, unless `fitted = TRUE` (one
  panel per group with the curves). The vertical axis of the hazard plot
  runs to twice the data's largest hazard: a curve whose hazard rises
  higher, or is infinite at time 0 (a shape below 1), leaves the top of
  the plot.

- at_risk:

  For `type = "survival"`, `TRUE` (the default) writes the number of
  people at risk at each time on the axis under each group's panel:
  those whose time is at least that time.

- smooth:

  For `type = "hazard"`, `TRUE` draws the data's hazard smoothed with a
  kernel instead of in intervals: the Nelson-Aalen estimate's increments
  smoothed with the Epanechnikov kernel, with Mueller and Wang's
  boundary kernels near time 0 and the group's last time (negative
  values there taken as 0), from time 0 to the last time at which 10
  people are at risk (the group's last time with fewer than 20 people).

- bandwidth:

  For `smooth = TRUE`, the kernel's half-width in the unit of the data;
  by default a quarter of each group's last time, times (8 / E)^(1/5)
  for its E events. A wider kernel gives a smoother hazard.

- fitted:

  For `type = "cloglog"`, `TRUE` draws a panel per group with the
  cumulative hazard of each curve in `distributions`, -log S(t), over
  the Kaplan-Meier curve's, to `max_time`, both axes on log scales: a
  Weibull curve is a straight line, and the curve whose line follows the
  data's suits them. The vertical axis runs to 4 times the data's
  largest cumulative hazard.

- average:

  A curve from
  [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md)
  to draw too, dashed, as survival, hazard (from its survival) or
  cumulative hazard.

- general:

  The general population's survival from
  [`pex_general_survival()`](https://pexeasy.ipen.page/reference/pex_general_survival.md),
  drawn dotted on the survival and hazard plots from the data's time 0
  (item 160): a fitted curve should not stay above it, nor its hazard
  below it, unless the patients can live longer than the population.

## Value

`pex_fit_survival()` returns a `pex_survival_fits` object: a list of the
curves that converged, named by distribution, each a `pex_survival_fit`
(see
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md))
whose `statistics` hold the number of people and events, the
log-likelihood, the AIC and the BIC counting people (`bic`, as
flexsurv's [`BIC()`](https://rdrr.io/r/stats/AIC.html)) and events
(`bic_events`; D75), and whose `cure_fraction`, for a cure model, holds
the cure fraction of each group with its 95% interval.
[`summary()`](https://rdrr.io/r/base/summary.html) returns a data frame
with a row per distribution, sorted by AIC with the curves that did not
converge last. [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
draws a panel per group with its Kaplan-Meier curve and the fitted
curves, or their hazards, or one panel of the groups' log cumulative
hazards, and returns `x` invisibly.

## Details

Each curve is estimated on the scale flexsurv estimates it on: the log
of each parameter above 0, and the others as they are. The estimates
agree with those of flexsurv's `flexsurvreg()`. With `group`, each group
other than the first has a coefficient on the curve's location
parameter, as flexsurv's `~ group`: the rate of the exponential,
Gompertz and gamma, the scale of the Weibull and log-logistic, the
`meanlog` of the lognormal and the `mu` of the generalised gamma. This
is a hazard ratio for the Gompertz, a time ratio for the log-logistic,
lognormal, gamma and generalised gamma, and both for the exponential and
Weibull. For separate curves per group, fit each group's rows on their
own.

With `cure = "mixture"` or `cure = "non_mixture"`, each curve is a cure
model as flexsurvcure's `flexsurvcure()` fits it (Amdahl 2025): a cure
fraction theta, the share of people who never have the event, and the
distribution's curve S(t) for the others. The survival of a mixture
model is theta + (1 - theta) S(t), and that of a non-mixture model
theta^(1 - S(t)) (Lambert et al. 2007). The cure fraction is estimated
on the scale of its `link`: its logit (the parameter
`<name>_logit_theta`) by default, or its probit or log(-log) (E16). With
`group`, each group other than the first has a coefficient on the cure
fraction's scale as well as one on the location parameter, as
flexsurvcure's `~ group` with `anc` giving `~ group` to the location
parameter; `cure_covariates` adds patient characteristics that act on
the cure fraction. Each curve's `cure_fraction` gives the cure fraction
of each group with its 95% interval. A cure fraction is an
extrapolation, which the data within the follow-up seldom tell apart
from a hazard that keeps falling: check that it is plausible, such as
against longer follow-up or the mortality of the general population
(Rutherford et al. 2020).

A spline curve, `"spline_<k>"`, `"spline_odds_<k>"` or
`"spline_normal_<k>"`, is a Royston-Parmar curve as flexsurv's
`flexsurvspline()` fits it, with k = 1 to 5 internal knots (Royston and
Parmar 2002): a natural cubic spline s(x) of log time x is the log
cumulative hazard (hazard scale), the log cumulative odds of the event
(odds scale) or minus the probit of survival (normal scale). Its knots
are flexsurvspline's: the smallest and largest log event time, and the
quantiles of the log event times at equal steps of probability between
them, all groups together. Its parameters are flexsurvspline's `gamma0`,
`gamma1`, ..., and its formulas use
[`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and
[`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md), or
their `_odds` and `_normal` forms, with the knots written in them; the
curve's `curve$knots` holds them. With `group`, each group other than
the first has a coefficient on `gamma0`, as flexsurvspline's `~ group`:
a log hazard ratio on the hazard scale, a log odds ratio on the odds
scale and a shift of the probit on the normal scale. Beyond the last
knot, s is a straight line in log time, so the curve carries on as a
Weibull, log-logistic or lognormal curve, whose shape the data near the
last knot set. Each knot adds a parameter: more knots follow the data
more closely and may follow their noise. A spline is fitted where it
falls at every event, but it can rise between events; one that rises at
its best values, so is not a survival curve, is listed as not converged,
as is one whose knots coincide, which happens with few distinct event
times. Spline curves have no cure model.

With `on_shape`, the group or covariates also act on each curve's shape
(E19), as flexsurv's `anc`: the shape of the Weibull, Gompertz,
log-logistic and gamma, the lognormal's `sdlog` and the `sigma` of the
generalised gamma and F; the exponential has no shape. The group on the
shape lets the hazard ratio or time ratio change over time (a dependent
model without proportional hazards, NICE DSU TSD 14), with coefficients
named `<name>_<shape>_<group><value>`. `fixed` holds estimates at given
values, such as a Weibull shape of 1 or a coefficient known from
elsewhere, and `start` gives starting values (E24). With `time_upper`,
events seen only between two visits are interval-censored (E21): each
counts the chance that the event happened between the last time without
it and the first time with it, S(time) - S(time_upper); the plots and
residuals take each interval's middle.

Where the likelihood keeps rising as a cure fraction falls towards 0,
its maximum is at the edge of the model, where the estimate and its
standard error are not reliable. A fit whose best values have a cure
fraction below 0.0001 is listed as not converged, with the groups whose
cure fraction falls: with that distribution, the data fit those groups
best with no one cured. Such a fit is stopped once a cure fraction falls
below 1e-8.

The fits start from simpler ones (the Weibull, Gompertz and gamma from
the exponential, the generalised gamma from the best of the Weibull,
lognormal and gamma, which it contains, and a spline from the Weibull,
log-logistic or lognormal curve, its curve with no knots), so a curve
fits at least as well as those it contains. A spline curve's likelihood
has at most one maximum, which its exact gradient and Hessian find. Cure
models start in the same way from the cure models they contain, and a
cure fraction with nothing to start from at the end of its group's
Kaplan-Meier curve. A curve whose likelihood has no maximum, which
happens with few events or with a distribution that does not suit the
data, is listed in the summary as not converged and has no curve. The
BIC uses the number of people, as flexsurv's
[`BIC()`](https://rdrr.io/r/stats/AIC.html) does.

## References

Amdahl J. flexsurvcure: flexible parametric cure models. R package
version 1.3.3; 2025.

Jackson C. flexsurv: a platform for parametric survival modeling in R.
*Journal of Statistical Software*. 2016;70(8):1-33.

Lambert PC, Thompson JR, Weston CL, Dickman PW. Estimating and modeling
the cure fraction in population-based cancer survival analysis.
*Biostatistics*. 2007;8(3):576-594.

Latimer N. *NICE DSU Technical Support Document 14: survival analysis
for economic evaluations alongside clinical trials - extrapolation with
patient-level data*. 2011 (updated 2013).

Royston P, Parmar MKB. Flexible parametric proportional-hazards and
proportional-odds models for censored survival data, with application to
prognostic modelling and estimation of treatment effects. *Statistics in
Medicine*. 2002;21(15):2175-2197.

Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical
Support Document 21: flexible methods for survival analysis*. 2020.

## See also

[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
for curves fitted with flexsurv or flexsurvcure,
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
[`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md).

## Examples

``` r
# Recurrence-free survival of 686 women with breast cancer, by prognostic
# group
fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                         group = "group")
fits
#> Survival curves fitted to 686 people, 299 events, times in years
#> Groups (group): Good, Medium, Poor; a group changes each curve's location parameter
#> 
#>       distribution parameters log-likelihood     AIC BIC (people) BIC (events)
#>  generalised gamma          5        -787.57 1585.14      1607.79      1603.64
#>  lognormal                  4        -790.77 1589.53      1607.65      1604.33
#>  log-logistic               4        -799.05 1606.10      1624.23      1620.91
#>  gamma                      4        -805.80 1619.60      1637.72      1634.40
#>  Weibull                    4        -811.94 1631.88      1650.01      1646.69
#>  Gompertz                   4        -825.39 1658.77      1676.90      1673.57
#>  exponential                3        -831.11 1668.21      1681.80      1679.31
#> 
#> Lowest AIC: generalised gamma; lowest BIC: lognormal counting people, generalised gamma counting events
#> Each curve, such as x$gengamma, goes into a model with pex_add_survival_fit().
plot(fits, distributions = c("weibull", "lognormal", "gengamma"),
     max_time = 15)

plot(fits, distributions = c("weibull", "lognormal", "gengamma"),
     max_time = 15, type = "hazard")

plot(fits, type = "cloglog")

fits$weibull$formulas
#>    group                                                        survival
#> 1   Good                        surv_weibull(time, rfs_shape, rfs_scale)
#> 2 Medium surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupMedium))
#> 3   Poor   surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor))
#>                                                                   probability
#> 1                        tp_weibull(time, cycle_length, rfs_shape, rfs_scale)
#> 2 tp_weibull(time, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupMedium))
#> 3   tp_weibull(time, cycle_length, rfs_shape, rfs_scale * exp(rfs_groupPoor))

# Mixture cure models: each group's cure fraction with its 95% interval
cure_fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                              group = "group", cure = "mixture")
cure_fits
#> Mixture cure curves fitted to 686 people, 299 events, times in years
#> Groups (group): Good, Medium, Poor; a group changes each curve's cure fraction and location parameter
#> 
#>                     distribution parameters log-likelihood     AIC BIC (people)
#>  mixture cure, lognormal                  7        -788.64 1591.28      1623.00
#>  mixture cure, log-logistic               7        -794.62 1603.24      1634.96
#>  mixture cure, gamma                      7        -798.01 1610.01      1641.73
#>  mixture cure, Weibull                    7        -805.58 1625.16      1656.88
#>  mixture cure, Gompertz                   7        -823.74 1661.47      1693.19
#>  mixture cure, exponential                6                                    
#>  mixture cure, generalised gamma          8                                    
#>  BIC (events)
#>       1617.19
#>       1629.15
#>       1635.91
#>       1651.06
#>       1687.38
#>              
#>              
#>                                                                                                               note
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>  did not converge: the likelihood keeps rising as the cure fractions of 'Good', 'Medium' and 'Poor' fall towards 0
#>                       did not converge: the likelihood keeps rising as the cure fraction of 'Poor' falls towards 0
#> 
#> Lowest AIC: mixture cure, lognormal; lowest BIC: mixture cure, lognormal counting people, mixture cure, lognormal counting events
#> Each curve, such as x$lognormal, goes into a model with pex_add_survival_fit().
cure_fits$lognormal$cure_fraction
#>    group  estimate     lower     upper
#> 1   Good 0.3802149 0.1339682 0.7086935
#> 2 Medium 0.2492989 0.1096522 0.4724252
#> 3   Poor 0.1116973 0.0340932 0.3093690

# Spline curves with 1 and 2 internal knots on the hazard scale
splines <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                            group = "group",
                            distributions = c("weibull", "spline_1",
                                              "spline_2"))
summary(splines)
#>   distribution                                  label parameters log_likelihood
#> 1     spline_2 spline, hazard scale, 2 internal knots          6      -791.4957
#> 2     spline_1  spline, hazard scale, 1 internal knot          5      -792.8638
#> 3      weibull                                Weibull          4      -811.9419
#>        aic      bic bic_events converged note
#> 1 1594.991 1622.177   1617.194      TRUE     
#> 2 1595.728 1618.382   1614.230      TRUE     
#> 3 1631.884 1650.007   1646.686      TRUE     
plot(splines, max_time = 15, type = "hazard")
```
