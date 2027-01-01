# Statistics of one's choice of a simulation's patients

Summarises each patient's outcome in a simulation's base case by the
statistics one chooses (item 190): besides the mean, the median and
other percentiles, the spread, the extremes, and the share of patients
above or below a value, such as the share who live longer than five
years.

## Usage

``` r
pex_patient_statistics(
  results,
  outcome = "qaly",
  statistics = c("mean", "sd", "median", "p2.5", "p97.5"),
  above = NULL,
  below = NULL
)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  simulation.

- outcome:

  An outcome kept for each patient: `"cost"`, `"qaly"`, `"ly"`, their
  undiscounted versions (such as `"ly_undisc"`), or an item kept for
  each patient.

- statistics:

  The statistics: any of `"mean"`, `"sd"`, `"se"`, `"median"`, `"min"`,
  `"max"` and percentiles written `"p"` and the per cent, such as
  `"p2.5"` or `"p90"`.

- above, below:

  Values: the share of patients whose outcome is above (or below) each.

## Value

A data frame with a row per strategy, `n` (the patients with a value:
missing values are left out) and a column per statistic; shares are
named `above_<value>` and `below_<value>`.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
# \donttest{
r <- pex_run(pex_example("sick_sicker_microsim"))
pex_patient_statistics(r, "ly_undisc", c("mean", "median", "p10", "p90"),
                       above = 20)
#>       strategy    n   mean median p10 p90 above_20
#> 1 no_treatment 1000 25.303     30  11  30    0.778
#> 2    treatment 1000 25.303     30  11  30    0.778
# }
```
