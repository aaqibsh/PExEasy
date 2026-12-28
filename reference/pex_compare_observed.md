# Compare the model's survival with observed survival

Compares each survival curve of the model, as
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
names them, with the observed survival saved with the model (the
`observed` table of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), such
as the Kaplan-Meier estimates of the trial the curves were fitted to. A
curve far from the data it was fitted to often means a parameter in
other units or another parametrization than the formula expects;
[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws the data over the curves.

## Usage

``` r
pex_compare_observed(results)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

## Value

A data frame with one row per curve and strategy with observed points,
by curve as in
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md):
`curve`, `strategy`, `points` (the observed points within the time
horizon, or before the last simulation ends, which are compared),
`last_time` (years: the time of the last observed point),
`largest_difference` (the model's survival minus the observed survival
where their difference is largest in absolute value; `NA` without points
to compare) and `at_time` (years: where it is).

## Details

The model's curve is joined by straight lines between the cycle
boundaries, as for the median, and compared with each observed point
within the time horizon. The absolute value of the largest difference is
the Kolmogorov-Smirnov distance between the curves at the observed
times. Rows that
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
reports as unusable are left out. The step curve of a patient-level
simulation (see
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md))
is compared with the points up to the time its last simulation ends,
with its value at each observed time.

## See also

[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
to draw the observed survival with the curves.

## Examples

``` r
# Overall survival in the NCCTG lung cancer trial against the Weibull curve
# that flexsurv fits to it (shape 1.32, scale 1.14 years)
if (requireNamespace("survival", quietly = TRUE)) {
  os <- survival::Surv(survival::lung$time / 365.25,
                       survival::lung$status == 2)
  km <- summary(survival::survfit(os ~ 1), times = seq(0, 2.5, 0.5))
  m <- pex_model(
    type = "psm",
    settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = "Trial cohort",
    curves = data.frame(state = "Alive",
                        expression = "surv_weibull(time, 1.32, 1.14)"),
    observed = data.frame(strategy = "Trial cohort", time = km$time,
                          survival = km$surv))
  pex_compare_observed(pex_run(m))
}
#>                      curve     strategy points last_time largest_difference
#> 1 Alive (overall survival) Trial cohort      6       2.5         0.02196257
#>   at_time
#> 1       1
```
