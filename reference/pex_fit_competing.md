# Fit a competing risks mixture model

Fits Larson and Dinse's mixture model for competing risks to data with
the cause of each event (item 226): each person fails from cause k with
probability \\\pi_k\\, and the time to failure from that cause follows a
parametric distribution of its own. It gives the cumulative incidence of
each cause, \\\pi_k (1 - S_k(t))\\, the overall survival \\\sum_k \pi_k
S_k(t)\\ and, for a Markov model, the probability of each cause in a
cycle among those alive at its start, \\\pi_k (S_k(t) - S_k(t + h)) /
S(t)\\, as formulas of the model's time. The likelihood is maximised in
base R: an event of cause k adds \\\log \pi_k + \log f_k(t)\\, a
censored time \\\log \sum_k \pi_k S_k(t)\\.

## Usage

``` r
pex_fit_competing(
  data,
  time,
  cause,
  name,
  distributions = "weibull",
  unit = "years",
  clock = "time",
  censored = 0
)
```

## Arguments

- data:

  A data frame with a row per person.

- time:

  The name of the column of times, numbers above 0.

- cause:

  The name of the column of each person's cause of failure, with
  `censored` for those censored.

- name:

  A name for the fit, the start of its parameters' names.

- distributions:

  The distribution of each cause's times, any that
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits but splines and the poly-Weibull: one for every cause, or one per
  cause named by the causes.

- unit, clock:

  As in
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- censored:

  The value or values of `cause` that mean censored (0 by default);
  missing values are censored too.

## Value

A `pex_competing_fit`: `parameters` and `correlations` for the model,
which
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds; `formulas`, a row per cause with `probability` (in a cycle, given
alive), `cumulative_incidence` and `survival` (overall); `shares`, each
cause's share with its 95% interval; `statistics` (people, events,
log-likelihood, AIC, BIC); and the data's cumulative incidence
(`observed`, the Aalen-Johansen estimate), which
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws with the
fitted curves.

## Details

Unlike cause-specific hazards, the mixture says directly how many people
each cause takes in the end (the shares), which suits causes whose
timing differs, such as early complications and later relapse. Each
cause needs some events.

## References

Larson MG, Dinse GE. A mixture model for the regression analysis of
competing risks data. *Journal of the Royal Statistical Society Series
C*. 1985;34(3):201-211.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md),
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)

## Examples

``` r
set.seed(4)
n <- 600
relapse <- runif(n) < 0.6
t <- ifelse(relapse, rweibull(n, 1.5, 3), rweibull(n, 0.8, 8))
end <- runif(n, 1, 10)
cause <- ifelse(t <= end, ifelse(relapse, "relapse", "death"), "0")
d <- data.frame(years = pmin(t, end), cause = cause)
fit <- pex_fit_competing(d, "years", "cause", "cr")
fit
#> Competing risks mixture 'cr' in years: 600 people, 395 events; log-likelihood -1169.95, AIC 2349.90
#> 
#>    cause events distribution  share  lower  upper
#>    death    104      weibull 0.3952 0.3470 0.4464
#>  relapse    291      weibull 0.6048 0.5536 0.6530
#> 
#>                name    value        se
#>  cr_relapse_logodds 0.425377 0.1038930
#>      cr_death_shape 0.825116 0.0868429
#>      cr_death_scale 9.488560 0.1420230
#>    cr_relapse_shape 1.621400 0.0502001
#>    cr_relapse_scale 2.940750 0.0452535
fit$formulas$probability
#> [1] "1 / (1 + exp(cr_relapse_logodds)) * (surv_weibull(time, cr_death_shape, cr_death_scale) - surv_weibull(time + cycle_length, cr_death_shape, cr_death_scale)) / (1 / (1 + exp(cr_relapse_logodds)) * surv_weibull(time, cr_death_shape, cr_death_scale) + exp(cr_relapse_logodds) / (1 + exp(cr_relapse_logodds)) * surv_weibull(time, cr_relapse_shape, cr_relapse_scale))"                              
#> [2] "exp(cr_relapse_logodds) / (1 + exp(cr_relapse_logodds)) * (surv_weibull(time, cr_relapse_shape, cr_relapse_scale) - surv_weibull(time + cycle_length, cr_relapse_shape, cr_relapse_scale)) / (1 / (1 + exp(cr_relapse_logodds)) * surv_weibull(time, cr_death_shape, cr_death_scale) + exp(cr_relapse_logodds) / (1 + exp(cr_relapse_logodds)) * surv_weibull(time, cr_relapse_shape, cr_relapse_scale))"
```
