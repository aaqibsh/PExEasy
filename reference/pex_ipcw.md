# Adjustment for treatment switching by inverse probability of censoring weights

Inverse probability of censoring weights (IPCW; Robins and Finkelstein
2000), one of the methods of NICE DSU Technical Support Document 16, for
a trial whose control patients may switch to the experimental treatment
(L44). Each control patient is censored when they switch; those who have
not switched yet are weighted by the inverse of their probability of not
having switched, given their characteristics, so that they also stand
for the switchers like them. The follow-up of each control patient is
cut into periods (every `interval`, at the times of `visits`, at
`eligible_time` and at the switch). The end of each period is a time
they could switch: the probability of switching then is a logistic
regression on time (a natural spline with `time_df` degrees of freedom),
the characteristics at the start (`covariates`) and those measured by
then (`visits`). With `eligible_time`, switching at the moment of
becoming eligible (such as at progression) and switching later are two
regressions, as many switch as soon as they may. Stabilised weights are
multiplied by the share of control patients who had not switched by then
(Kaplan-Meier), the same for all at a time. The weighted data give the
hazard ratio of the experimental arm against the control arm without
switching, from a weighted Cox model (Breslow's method for tied times),
and the control arm's curve without switching: fit `data` with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
its columns `ipcw_stop` and `ipcw_event`, with `entry = "ipcw_start"`
and `weights = "ipcw_weight"`.

## Usage

``` r
pex_ipcw(
  data,
  time,
  event,
  arm,
  experimental,
  switch_time,
  covariates = NULL,
  visits = NULL,
  id = NULL,
  interval = NULL,
  eligible_time = NULL,
  time_df = 3L,
  stabilise = TRUE,
  truncate = NULL
)

# S3 method for class 'pex_ipcw'
print(x, ...)
```

## Arguments

- data:

  A data frame with a row per patient.

- time, event:

  The columns of the observed time and event (1, or 0 if censored).

- arm:

  The column of the randomised arm, with two values.

- experimental:

  The value of `arm` of the experimental arm.

- switch_time:

  The column of the time each control patient switched, `NA` for those
  who did not; ignored in the experimental arm.

- covariates:

  Names of columns of `data` of characteristics at the start, in the
  models of switching.

- visits:

  Optional data frame of characteristics measured during follow-up: a
  column of the patients' identifiers named as `id`, a column `time`,
  and a column for each characteristic, whose value holds from its time
  to the next measurement. Each control patient needs a measurement at
  time 0.

- id:

  The column of `data` of the patients' identifiers, needed with
  `visits`; by default the row numbers.

- interval:

  The length of the periods the follow-up is cut into, in the unit of
  `time`, besides the times of `visits`; needed without `visits`.

- eligible_time:

  Optional column of the time from which each control patient could
  switch, such as their time of progression (`NA` for never); before it,
  their probability of switching is 0. By default every control patient
  could switch from the start.

- time_df:

  Degrees of freedom of the natural spline of time in the models of
  switching: 0 for none, 1 for a straight line.

- stabilise:

  `TRUE` for stabilised weights.

- truncate:

  Optional share, such as 0.99: the weights above that quantile, and
  below 1 minus it, are set to it.

- x:

  A `pex_ipcw` object.

- ...:

  Not used.

## Value

A list of class `pex_ipcw`: `hazard_ratio`, `lower` and `upper` (its 95%
interval from the robust variance), `coefficient` and `se`, `switchers`,
`weights` (the smallest, mean and largest weight of the control
periods), `switch_model` (the coefficients of the regressions of
switching), and `data`, a row per period of a control patient and one
per experimental patient, with the columns of `data` and `ipcw_start`,
`ipcw_stop`, `ipcw_event` and `ipcw_weight`.

## Details

The method assumes that every characteristic that affects both switching
and survival is measured (no unmeasured confounders), and that each
patient could switch or not at each time they were eligible. A weight
holds over a period, so the periods should be short enough that few
patients switch in any one: a warning says when more than 10% do in many
periods. The interval of the hazard ratio is from the robust (sandwich)
variance, which treats the weights as known;
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md)
repeats the whole method on resampled patients for a better one. The
fits' standard errors from `data` count each period as a person:
bootstrap for intervals.

## References

Robins JM, Finkelstein DM. Correcting for noncompliance and dependent
censoring in an AIDS clinical trial with inverse probability of
censoring weighted (IPCW) log-rank tests. Biometrics.
2000;56(3):779-788.

Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
survival time estimates in the presence of treatment switching. 2014.

## See also

[`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md),
[`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md),
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md)

## Examples

``` r
set.seed(2)
n <- 600
d <- data.frame(arm = rep(c("control", "new"), each = n / 2),
                frail = rbinom(n, 1, 0.4))
death <- rexp(n, 0.3 * exp(0.8 * d$frail) * ifelse(d$arm == "new", 0.6, 1))
# Frail control patients switch sooner, and switching extends survival.
switch <- rexp(n, 0.4 * exp(1.2 * d$frail))
gone <- d$arm == "control" & switch < death
death[gone] <- switch[gone] + (death[gone] - switch[gone]) / 0.6
d$time <- pmin(death, 5)
d$event <- as.numeric(death <= 5)
d$switched_at <- ifelse(gone & switch < d$time, switch, NA)
pex_ipcw(d, "time", "event", "arm", "new", "switched_at",
         covariates = "frail", interval = 0.25)
#> Warning: pex_ipcw(): in many periods more than 10% of the patients switch: a shorter 'interval' gives weights that follow the switching more closely.
#> IPCW adjustment for treatment switching (180 switchers, stabilised weights from 0.5734 to 10.32, mean 0.9707)
#> Hazard ratio of the experimental arm against the control arm without switching: 0.7123 (95% interval 0.5496 to 0.9231, robust)
```
