# Survival of each strategy

Summarizes the share of the cohort alive (overall survival) of each
strategy and, in a partitioned survival model, the share under each of
its survival curves, as the base case uses them: their medians and their
means over the time horizon, to compare with a trial and to judge
whether the extrapolation is plausible. In a patient-level simulation,
it summarizes the share of the simulated patients whose simulation has
not ended.

## Usage

``` r
pex_survival_summary(results)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

## Value

A data frame with one row per curve and strategy, by curve: `curve` (the
names of the states it covers; the last one is
`"Alive (overall survival)"`), `strategy`, `median` (years; `NA` if the
curve stays above 50% over the time horizon), `mean` (years) and
`at_end` (the share at the end of the time horizon; `NA` in a
patient-level simulation, whose curve ends at 0).

## Details

The curves come from the trace of the results. In a partitioned survival
model, the curve of an alive state is the share in that state or an
earlier alive state of the states table, as the model used it: a curve
that was lowered because it crossed a later one is lowered here too. A
Markov model has overall survival only: the share in the states that are
not death.

The median is the time when the curve first falls to 50% or below. In a
partitioned survival model it is solved from the curves' formulas
between the two cycle boundaries where the trace crosses 50% (lowered
curves included), except where a curve, or a later one it is lowered to,
is built cycle by cycle with `surv_from_tp()`; there, and in a Markov
model, whose curve is known at the cycle boundaries only, it takes
straight lines between the boundaries. The mean is the time under the
curve over the time horizon, undiscounted and with the model's
half-cycle correction, so the mean of overall survival equals the
undiscounted life years of the results. It is restricted to the time
horizon: if a curve is still well above zero at the end, the mean over a
lifetime is longer.

The curve of a patient-level simulation is a step curve, the `survival`
of [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md): it
falls at each time a patient's simulation ends, and to 0 when the last
one ends. It is overall survival when a simulation ends at death; a
simulation that ends at a time horizon ends the curve there. The median
is the first time when the curve is 50% or less, and the mean is the
area under its steps, the mean time until a patient's simulation ends,
undiscounted. It equals the undiscounted life years of the results when
the first event of every patient is at time 0.

## See also

[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
to plot the curves.

## Examples

``` r
res <- pex_run(pex_example("cancer_psm"))
pex_survival_summary(res)
#>                      curve      strategy    median     mean       at_end
#> 1         Progression-free Standard care 0.8204518 1.024685 4.950158e-17
#> 2         Progression-free      New drug 1.2346164 1.541799 1.647295e-10
#> 3 Alive (overall survival) Standard care 1.8904305 2.474474 2.905373e-05
#> 4 Alive (overall survival)      New drug 2.4277451 3.176934 3.957322e-04
```
