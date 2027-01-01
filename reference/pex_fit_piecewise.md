# Fit a piecewise exponential curve

Fits a survival curve whose hazard is constant between chosen times
(D269): each interval's hazard is its events divided by its time at
risk, the maximum likelihood estimate, with a gamma distribution (shape
the events, rate the time at risk) for the probabilistic analysis. The
curve, in a group of the data or each group, uses
[`surv_pwexp()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and [`tp_pwexp()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and is added to a model with
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md).
With groups, the result also has
[`pex_ph_test()`](https://pexeasy.ipen.page/reference/pex_ph_test.md)'s
test of proportional hazards over the same intervals.

## Usage

``` r
pex_fit_piecewise(
  data,
  time,
  event,
  name,
  cuts,
  group = NULL,
  unit = "years",
  clock = "time"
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

- cuts:

  The times, in the unit of the data, at which a new hazard starts after
  time 0; those beyond the last time are left out.

- group:

  Name of a column of `data` whose values are groups, such as treatment
  arms, or `NULL` for one curve. The first group (the first level of a
  factor, otherwise the first value in sorted order) is the reference.
  Each group needs at least one event. The column cannot be named
  `survival`, `probability` or `cure_fraction`, nor, in a cure model,
  `estimate`, `lower` or `upper`: the curves' tables have columns of
  those names beside it.

- unit:

  Unit of the times in `data`: `"years"`, `"months"`, `"weeks"` or
  `"days"`. The formulas convert the model's years to it.

- clock:

  The curves' clock, as in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).

## Value

A `pex_survival_fit` object, as
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
gives, with the distribution `"piecewise"`, the `cuts` in `curve`, and
with groups `ph_test`. An interval without events has a hazard of 0,
fixed.

## See also

[`pex_ph_test()`](https://pexeasy.ipen.page/reference/pex_ph_test.md),
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)

## Examples

``` r
set.seed(1)
d <- data.frame(time = rexp(200, 0.1), event = rbinom(200, 1, 0.8),
                arm = rep(c("A", "B"), 100))
fit <- pex_fit_piecewise(d, "time", "event", "os", cuts = c(5, 10),
                         group = "arm")
fit
#> Survival curve 'os': Piecewise exponential, fitted in years; formulas on the clock 'time'
#> 200 people, 156 events; log-likelihood -549.77, AIC 1111.54, BIC 1131.33 counting people, 1129.84 counting events
#> 
#>        name  dist     value        se
#>  os_A_rate1 gamma 0.0707663 0.0131410
#>  os_A_rate2 gamma 0.0675768 0.0163898
#>  os_A_rate3 gamma 0.1033430 0.0177231
#>  os_B_rate1 gamma 0.0526546 0.0112260
#>  os_B_rate2 gamma 0.0960184 0.0188308
#>  os_B_rate3 gamma 0.0872269 0.0164843
#> 
#> 0 correlations between the parameters
#> 
#> arm = A
#>   survival:    surv_pwexp(time, c(0, 5, 10), c(os_A_rate1, os_A_rate2, os_A_rate3))
#>   probability: tp_pwexp(time, cycle_length, c(0, 5, 10), c(os_A_rate1, os_A_rate2, os_A_rate3))
#> 
#> arm = B
#>   survival:    surv_pwexp(time, c(0, 5, 10), c(os_B_rate1, os_B_rate2, os_B_rate3))
#>   probability: tp_pwexp(time, cycle_length, c(0, 5, 10), c(os_B_rate1, os_B_rate2, os_B_rate3))
```
