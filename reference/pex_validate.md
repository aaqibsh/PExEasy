# Check a PExEasy model

Checks the structure of the model (names, links between tables,
formulas, distributions) and, if it is sound, runs the base case to
check every transition matrix and value numerically.

## Usage

``` r
pex_validate(model)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

## Value

A data frame of class `pex_checks` with columns `severity` (`"error"` or
`"warning"`), `section`, `item` and `message`. A model with no errors
can be run with
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

## Details

Warnings point to values that are unusual but may be intended, and to
mistakes that leave a model valid but change its results: parameters,
calculations or tables that no formula of the model uses (a scenario's
formula for a calculation counts as a use), a dead state with a utility
or a cost per cycle, a state not marked as dead that people stay in with
a utility of 0, a state no one is ever in, strategies that give the same
costs, QALYs and life years, and a parameter above 0 whose normal
distribution gives values below 0 in more than 0.1% of PSA samples
(except parameters used where a negative value is valid, directly or
through calculations: inside [`exp()`](https://rdrr.io/r/base/Log.html),
as the value of a density or distribution function or the mean or
location of a normal, lognormal, logistic or uniform distribution, in
the coefficients of a spline curve, as a Gompertz shape, a lognormal's
`meanlog`, a generalized gamma's `mu` or `Q`, or
[`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)'s
`start` or `time_on_tx`; in simulations, also through items and the
reactions that set them, as the mean or location of a normal, lognormal
or logistic distribution, flexsurv's Gompertz shape or generalized gamma
`mu` or `Q`, `mvrnorm()`'s `mu`, a coefficient of
[`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) that can
be negative for its distribution, or
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)'s mean
or `meanlog`; not as the shape of the conditional Gompertz functions,
which do not handle a shape of 0 or below). Rows of observed survival
that cannot be used (an unknown strategy or curve, a missing or negative
time, a survival outside 0 to 1) are warnings too, as the data change no
result; they are left out.

## Examples

``` r
pex_validate(pex_example("hiv"))
#> 0 errors and 2 warnings:
#>   [WARNING] Settings: 3.18% of the cohort is still alive at the end of the time horizon in strategy 'Monotherapy'. Use a longer horizon for a lifetime analysis.
#>   [WARNING] Settings: 4.12% of the cohort is still alive at the end of the time horizon in strategy 'Combination'. Use a longer horizon for a lifetime analysis.
#> Read each warning in the light of the model: it may point to a mistake
#> or to something intended, and may or may not be harmless.
```
