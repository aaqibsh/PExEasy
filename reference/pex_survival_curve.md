# Survival curves from published parameters

Makes a survival curve from a distribution and the values of its
parameters, such as those of a publication, of a submission's appendix
or of a fit made elsewhere. The curve is the one
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
gives for a fit with these estimates: a parameter for each estimate, the
formula of the survival, for the curves of a partitioned survival model,
and the formula of the probability of the event in each cycle, for the
transitions of a Markov model. With the covariance matrix of the
estimates, the parameters also get the distributions and correlations of
a fit's, for the probabilistic analysis.
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds the parameters to a model.

## Usage

``` r
pex_survival_curve(
  name,
  distribution,
  ...,
  knots = NULL,
  cure = "none",
  link = "logistic",
  unit = "years",
  clock = "time",
  cov = NULL,
  se = NULL,
  software = "flexsurv"
)
```

## Arguments

- name:

  Prefix of the parameter names, such as `"os"`: the parameters are then
  `os_shape`, `os_scale` and so on, and a cure fraction, on its link's
  scale, `os_logit_theta` (`os_loglog_theta`, `os_probit_theta`, or
  `os_theta` with the identity link).

- distribution:

  The distribution: `"exponential"`, `"weibull"`, `"weibull_ph"`
  (Weibull with proportional hazards), `"gompertz"`, `"loglogistic"`,
  `"lognormal"`, `"gamma"`, `"gengamma"` (generalized gamma), or a
  spline of log time on the hazard (`"spline"`), odds (`"spline_odds"`)
  or normal (`"spline_normal"`) scale. flexsurv's names `"exp"`,
  `"weibullPH"`, `"llogis"` and `"lnorm"` are also accepted.

- ...:

  The parameters of the curve, each by name and once, in any order, such
  as `shape = 1.2, scale = 18`, with `theta` for a cure model.

- knots:

  For a spline curve, its knots on log time: at least two numbers in
  increasing order, such as a flexsurv fit's `knots`.

- cure:

  `"none"`, or `"mixture"` or `"non_mixture"` for a cure model, whose
  survival is theta + (1 - theta) S(t) or theta^(1 - S(t)) (see
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)).

- link:

  The link of the cure fraction, on whose scale `cov` gives its
  variance: `"logistic"`, `"loglog"`, `"probit"` or `"identity"`, as in
  flexsurvcure.

- unit:

  Unit of time of the parameters: `"years"`, `"months"`, `"weeks"` or
  `"days"`. The formulas convert the model's years to it.

- clock:

  The curve's clock: `"time"`, the time since the start of the model, or
  `"time_in_state"`, the time since entering the current state, for the
  transitions out of a state of a Markov model (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).

- cov:

  `NULL`, or the covariance matrix of the estimates (see Details), with
  a row and a column for each parameter, named after them in any order,
  or unnamed and in the order of the parameters, `theta` first.

- se:

  `NULL`, or, without `cov`, the standard errors of the estimates on the
  scale of `cov`, one for each parameter, named after them in any order,
  or unnamed and in the order of the parameters, `theta` first.

- software:

  `"flexsurv"`, the default, for flexsurv's parametrization, or the
  software whose estimates the parameters, `cov` and `se` are, converted
  to flexsurv's (see Details): `"survreg"` (also for SAS's PROC
  LIFEREG), `"stata_ph"` or `"stata_aft"`.

## Value

A `pex_survival_fit` object, as
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
returns, with `statistics` `NULL` and `source = "parameters"` in
`curve`, and, with another `software`, its name in `software` and the
estimates given in `reported`. Without `cov`, the interval of a cure
model's `cure_fraction` is the estimate itself.

## Details

The parameters are those of flexsurv and of PExEasy's survival helpers
(see
[pex_survival](https://pexeasy.ipen.page/reference/pex_survival.md)),
each on its own scale: a Weibull's `shape` and `scale`, a Gompertz's
`shape` and `rate`, a generalized gamma's `mu`, `sigma` and `Q`, and so
on. A spline curve has one coefficient per knot, `gamma0`, `gamma1`
(above 0, for the curve to start at 1) and so on, and its `knots` on log
time, as flexsurv's `flexsurvspline()` gives them. A cure model has a
cure fraction `theta`, the share of people who never have the event,
between 0 and 1 (0 and 1 themselves only with the identity link and
without `cov`). Other software parametrizes some distributions
otherwise: `software` takes their estimates (see below). Covariates are
not part of the curve: write a treatment effect, such as a hazard ratio,
in the model's formulas with the curve's parameters.

With `software`, the parameters are another software's estimates, as it
estimates them and its covariance matrix holds them, converted exactly
to flexsurv's parameters (each is one of them, on its scale, or minus
one): with `"survreg"`, those of survival's `survreg()` without
covariates, its `intercept` (`coef(fit)`) and `log_scale`
(`log(fit$scale)`, shown by `summary(fit)` as `Log(scale)`) of an
`"exponential"` (intercept only), `"weibull"`, `"loglogistic"` or
`"lognormal"` curve, with `vcov(fit)` as `cov`. SAS's PROC LIFEREG
reports the same intercept and the scale itself, whose log is
`log_scale` (check the scale of its covariance matrix: `cov` needs the
log of the scale). With `"stata_ph"`, those of Stata's `streg` in its
proportional hazards metric: the constant `cons` of an `"exponential"`,
`"weibull"` (with `ln_p`) or `"gompertz"` (with `gamma`) curve; with
`"stata_aft"`, its accelerated failure time metric: the constant `cons`
of an `"exponential"`, `"weibull"` (with `ln_p`), `"loglogistic"` (with
`ln_gam`), `"lognormal"` (with `ln_sig`) or `"gengamma"` (with `ln_sig`
and `kappa`) curve, with `e(V)` as `cov`. `cons` is the constant itself,
as `e(b)` holds it: when Stata reports hazard ratios or time ratios, its
table can show the exponential of the constant instead (the baseline
hazard or time), whose log is `cons`. The rows and columns of `cov`, and
the names in `se`, can be named after these estimates or as the software
names them, such as `(Intercept)` and `Log(scale)`, or `_cons` and
`/ln_p`. Stata's proportional hazards Weibull is flexsurv's
`"weibull_ph"`. Cure models and splines are given in flexsurv's
parametrization.

`cov` is the covariance matrix of the estimates on the scale flexsurv
estimates them on, as [`vcov()`](https://rdrr.io/r/stats/vcov.html) of a
flexsurv or flexsurvcure fit gives it: the log of a positive parameter,
such as a Weibull's shape and scale or a lognormal's `sdlog`; a cure
fraction on the scale of its link, such as the logit of `theta`; any
other parameter, such as a Gompertz shape, a lognormal's `meanlog` or a
spline coefficient, as it is. With it, the parameters on the log scale
are lognormal and the others normal, with the standard errors and
correlations of the matrix, as those of
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).
Without it, every parameter is fixed, unless `se` gives the standard
errors of the estimates on the same scale: the parameters are then drawn
independently, with a warning, as the estimates of a curve's parameters
are usually strongly correlated, so that independent draws can
exaggerate or understate the uncertainty of the curve (D121). With the
identity link, the cure fraction is normal on its own scale, and a
warning says when its distribution gives values outside 0 to 1 in more
than 0.1% of the samples of a probabilistic analysis.

## See also

[pex_survival](https://pexeasy.ipen.page/reference/pex_survival.md) for
the formulas,
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
for curves fitted with flexsurv,
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
to fit curves to data, and
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md).

## Examples

``` r
# A Weibull curve of overall survival with its parameters in months
x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18,
                        unit = "months")
x$formulas
#>                                      survival
#> 1 surv_weibull(time * 12, os_shape, os_scale)
#>                                                    probability
#> 1 tp_weibull(time * 12, cycle_length * 12, os_shape, os_scale)

# With the covariance matrix of the estimates, on the log scale, for the
# probabilistic analysis
v <- matrix(c(0.004, -0.001, -0.001, 0.006), 2, 2,
            dimnames = list(c("shape", "scale"), c("shape", "scale")))
x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18,
                        unit = "months", cov = v)
x$parameters[, c("name", "value", "dist", "se")]
#>       name value      dist         se
#> 1 os_shape   1.2 lognormal 0.06324555
#> 2 os_scale  18.0 lognormal 0.07745967
x$correlations
#>   parameter_1 parameter_2 correlation
#> 1    os_shape    os_scale  -0.2041241

# A mixture cure model in which 20% of people are cured
pex_survival_curve("os", "weibull", shape = 1.2, scale = 18, theta = 0.2,
                   cure = "mixture", unit = "months")
#> Survival curve 'os': mixture cure, Weibull, parameters in months; formulas on the clock 'time'
#> 
#>            name  dist    value se
#>  os_logit_theta fixed -1.38629 NA
#>        os_shape fixed  1.20000 NA
#>        os_scale fixed 18.00000 NA
#> 
#> 0 correlations between the parameters
#> 
#>   survival:      plogis(os_logit_theta) + (1 - plogis(os_logit_theta)) * surv_weibull(time * 12, os_shape, os_scale)
#>   probability:   1 - (plogis(os_logit_theta) + (1 - plogis(os_logit_theta)) * surv_weibull((time + cycle_length) * 12, os_shape, os_scale)) / (plogis(os_logit_theta) + (1 - plogis(os_logit_theta)) * surv_weibull(time * 12, os_shape, os_scale))
#>   cure fraction: plogis(os_logit_theta) = 0.2

# The first curve from the estimates of survival's survreg(): its intercept
# and the log of its scale
pex_survival_curve("os", "weibull", intercept = log(18),
                   log_scale = -log(1.2), unit = "months",
                   software = "survreg")
#> Survival curve 'os': Weibull, parameters in months, converted from survival's survreg(); formulas on the clock 'time'
#> 
#>      name  dist value se
#>  os_shape fixed   1.2 NA
#>  os_scale fixed  18.0 NA
#> 
#> 0 correlations between the parameters
#> 
#>   survival:    surv_weibull(time * 12, os_shape, os_scale)
#>   probability: tp_weibull(time * 12, cycle_length * 12, os_shape, os_scale)

# A Weibull curve from Stata's streg in its proportional hazards metric
pex_survival_curve("os", "weibull", cons = -3.9, ln_p = 0.26,
                   unit = "months", software = "stata_ph")
#> Survival curve 'os': Weibull, proportional hazards, parameters in months, converted from Stata's streg, proportional hazards metric; formulas on the clock 'time'
#> 
#>      name  dist     value se
#>  os_shape fixed 1.2969300 NA
#>  os_scale fixed 0.0202419 NA
#> 
#> 0 correlations between the parameters
#> 
#>   survival:    surv_weibull_ph(time * 12, os_shape, os_scale)
#>   probability: tp_weibull_ph(time * 12, cycle_length * 12, os_shape, os_scale)
```
