# Survival of each strategy

Summarizes the share of the cohort alive (overall survival) of each
strategy and, in a partitioned survival model, the share under each of
its survival curves, as the base case uses them: their medians and their
means over the time horizon, to compare with a trial and to judge
whether the extrapolation is plausible.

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
`at_end` (the share at the end of the time horizon).

## Details

The curves come from the trace of the results. In a partitioned survival
model, the curve of an alive state is the share in that state or an
earlier alive state of the states table, as the model used it: a curve
that was lowered because it crossed a later one is lowered here too. A
Markov model has overall survival only: the share in the states that are
not death.

The median is the time when the curve first falls to 50% or below, with
straight lines between the cycle boundaries. The mean is the time under
the curve over the time horizon, undiscounted and with the model's
half-cycle correction, so the mean of overall survival equals the
undiscounted life years of the results. It is restricted to the time
horizon: if a curve is still well above zero at the end, the mean over a
lifetime is longer.

## See also

[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
to plot the curves.

## Examples

``` r
res <- pex_run(pex_example("cancer_psm"))
pex_survival_summary(res)
#>                      curve      strategy   median     mean       at_end
#> 1         Progression-free Standard care 0.820784 1.024685 4.950158e-17
#> 2         Progression-free      New drug 1.234873 1.541799 1.647295e-10
#> 3 Alive (overall survival) Standard care 1.890686 2.474474 2.905373e-05
#> 4 Alive (overall survival)      New drug 2.427852 3.176934 3.957322e-04
```
