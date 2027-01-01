# Adjustment for treatment switching by two-stage estimation

The simplified two-stage method (Latimer et al. 2017), one of the
methods of NICE DSU Technical Support Document 16, for a trial whose
control patients may switch to the experimental treatment at or soon
after a secondary baseline, such as disease progression (L44). In the
control arm, the survival after the secondary baseline of the patients
who reached it is fitted by an accelerated failure time model
([`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md))
with switching as a covariate: switching multiplies the time after the
secondary baseline by the time ratio \\e^{\beta}\\. Each switcher's
survival without the switch is then \\S + (T - S) e^{-\beta}\\, from
their time \\T\\ and secondary baseline \\S\\. With each patient's
administrative censoring time \\C\\, the counterfactual times of every
control patient who reached the secondary baseline are recensored at
\\S + (C - S) \min(1, e^{-\beta})\\, so that censoring does not depend
on switching. The control arm's counterfactual times, with the
experimental arm's observed ones, are the data for its curve without
switching: fit them with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

## Usage

``` r
pex_two_stage(
  data,
  time,
  event,
  arm,
  experimental,
  secondary_time,
  switched,
  distribution = "weibull",
  covariates = NULL,
  censor_time = NULL
)

# S3 method for class 'pex_two_stage'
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

- secondary_time:

  The column of each patient's time of the secondary baseline, `NA` for
  those who did not reach it, at most their time.

- switched:

  The column of whether each control patient switched (`TRUE` or 1), at
  their secondary baseline; ignored in the experimental arm.

- distribution:

  The accelerated failure time model of the first stage: `"weibull"`,
  `"lognormal"` or `"llogis"`.

- covariates:

  Names of columns of characteristics at the secondary baseline,
  adjusted for in the first stage.

- censor_time:

  Optional column of each patient's administrative censoring time, at
  least their time, for recensoring; without it the times are not
  recensored.

- x:

  A `pex_two_stage` object.

- ...:

  Not used.

## Value

A list of class `pex_two_stage`: `time_ratio` (the factor by which
switching multiplies the time after the secondary baseline), `lower` and
`upper` (its 95% interval), `coefficient` and `se` (on the log scale),
`hazard_ratio` (of the experimental arm against the control arm without
switching, from a Cox model of the adjusted data; its interval from
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md)),
`n_first_stage` (the control patients who reached the secondary
baseline), `switchers`, `fit` (the first stage's curve) and `data`, the
data with the columns `adjusted_time` and `adjusted_event`.

## Details

The method assumes that switching happens at the secondary baseline,
that there are no unmeasured confounders at that time (give the
prognostic characteristics measured then as `covariates`) and that the
treatment effect of switching is the same for all switchers. The time
ratio's interval is the fit's; the interval of a hazard ratio estimated
from the adjusted data should be bootstrapped, repeating both stages.

## References

Latimer NR, Abrams KR, Lambert PC, et al. Adjusting for treatment
switching in randomised controlled trials: a simulation study and a
simplified two-stage method. Stat Methods Med Res. 2017;26(2):724-751.
[doi:10.1177/0962280214557578](https://doi.org/10.1177/0962280214557578)

Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
survival time estimates in the presence of treatment switching. 2014.

## See also

[`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md),
[`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md),
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md),
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
set.seed(1)
n <- 400
d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
d$progression <- rweibull(n, 1.2, ifelse(d$arm == "new", 2, 1.4))
d$switched <- d$arm == "control" & runif(n) < 0.5
after <- rweibull(n, 1.1, 1.5) * ifelse(d$switched, 1.6, 1)
death <- d$progression + after
d$time <- pmin(death, 6)
d$event <- as.numeric(death <= 6)
d$progression[d$progression >= d$time] <- NA
# Only patients seen to progress could switch
d$switched <- d$switched & !is.na(d$progression)
d$followup <- 6
pex_two_stage(d, "time", "event", "arm", "new", "progression", "switched",
              censor_time = "followup")
#> Two-stage adjustment for treatment switching (weibull first stage, 200 control patients after the secondary baseline, 97 switchers)
#> Switching multiplies the time after the secondary baseline by 1.615 (95% interval 1.194 to 2.184)
#> Hazard ratio of the experimental arm against the control arm without switching: 0.7077 (its interval: pex_switching_bootstrap())
```
