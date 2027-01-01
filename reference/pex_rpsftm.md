# Adjustment for treatment switching

The rank-preserving structural failure time model (RPSFTM; Robins and
Tsiatis, 1991), as NICE DSU Technical Support Document 16 describes it
(D304), for a trial whose control patients switch to the experimental
treatment. Each patient's survival without the treatment is \\U =
T\_{off} + e^{\psi} T\_{on}\\, from the times off and on it; \\\psi\\ is
the value at which U does not differ between the randomised arms (the
log-rank statistic is 0), found on a grid and refined by bisection, and
its 95% interval the values at which the statistic is -1.96 and 1.96.
With each patient's administrative censoring time, the counterfactual
times are recensored at \\\min(C, C e^{\psi})\\, so that censoring does
not depend on treatment. The control arm's counterfactual times, with
the experimental arm's observed ones, are the data for its curve without
switching: fit them with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

## Usage

``` r
pex_rpsftm(
  data,
  time,
  event,
  arm,
  experimental,
  treated_time,
  censor_time = NULL,
  interval = c(-3, 3)
)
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

- treated_time:

  The column of each patient's time on the experimental treatment (0 for
  control patients who did not switch), at most their time.

- censor_time:

  Optional column of each patient's administrative censoring time (from
  randomisation to the data cut-off), at least their time, for
  recensoring; without it the times are not recensored.

- interval:

  The range of \\\psi\\ searched.

## Value

A list of class `pex_rpsftm`: `psi`, `acceleration` (exp(psi), the
factor by which the treatment shortens or lengthens time to the event:
below 1 when it extends survival), `lower` and `upper` (the 95% interval
of psi, `NA` outside `interval`), `hazard_ratio` (of the experimental
arm against the control arm without switching, from a Cox model of the
adjusted data; its interval from
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md)),
`switchers` (control patients with time on treatment) and `data`, the
data with the columns `adjusted_time` and `adjusted_event`.

## References

Robins JM, Tsiatis AA. Correcting for non-compliance in randomized
trials using rank preserving structural failure time models. Commun Stat
Theory Methods. 1991;20(8):2609-2631.

Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
survival time estimates in the presence of treatment switching. 2014.

## See also

[`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md),
[`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md),
[`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md),
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
