# Check the regressions of the EVPPI and EVSI

The regression that
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) (or,
with a `design`,
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) for one
size of study) fits to estimate the value of information, with its
fitted values, residuals and share of the net benefit's variance it
explains (item 127). Residuals that follow a pattern against the fitted
values, or a normal plot far from a straight line in the middle, point
to a regression that does not follow the net benefit; a small explained
share is expected, as the other parameters vary too.

## Usage

``` r
pex_voi_check(
  psa,
  parameters,
  design = NULL,
  n = 100,
  sd = NULL,
  wtp = NULL,
  seed = psa$seed,
  followup = NULL,
  rate = NULL
)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- parameters:

  The parameter or group of parameters (EVPPI), or those the study
  informs (EVSI).

- design:

  Optional: a study's design as in
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), to
  check its regression on the study's statistic.

- n:

  For a design, the number of people of the study, one number.

- sd:

  For `"normal_known"`, `"trial_normal"` and `"gamma_known"` only: the
  standard deviation of one observation, a number above 0.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- seed:

  Random seed of the study's data and of the draws of the standard
  errors; by default the PSA's. `NULL` continues the session's random
  numbers.

- followup:

  For `"poisson"`, `"survival"` and `"trial_survival"` only: the years
  each person is followed, a number above 0; 1 by default.

- rate:

  For `"trial_survival"` only: the event rate per year in the
  comparator's group, a number above 0.

## Value

A list of class `pex_voi_check`: `fitted` and `residuals` (matrices with
a column per strategy against the comparator), `r2` (each column's
explained share of variance) and `label`.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
residuals against the fitted values and their normal quantiles, for each
strategy (up to three).

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
chk <- pex_voi_check(psa, "rr_comb")
chk$r2
#> Combination 
#>   0.6837848 
plot(chk)
```
