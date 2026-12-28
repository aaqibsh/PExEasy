# A curve's survival and its draws written for another model

The survival of a fitted or published curve at chosen times, with draws
of its parameters as the PSA draws them (item 161), as a table to use in
a model built elsewhere: a row per time and profile (such as each
group), the estimate, and a column per draw; written to a CSV file or a
workbook when `file` is given.

## Usage

``` r
pex_export_curves(
  fit,
  times,
  n_sim = 1000L,
  file = NULL,
  distribution = NULL,
  seed = 12345L
)
```

## Arguments

- fit:

  A curve from
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md),
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  or
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- times:

  Times, in years since the start.

- n_sim:

  Number of draws (0 for the estimates alone), up to 10,000.

- file:

  Optional path of a `.csv` file or an `.xlsx` workbook.

- distribution:

  For the result of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  the curve's name; by default the one with the lowest AIC.

- seed:

  Random seed of the draws.

## Value

A data frame with the profile's columns, `time`, `estimate` and
`draw_1`, `draw_2`, ...; invisibly when `file` is given.

## See also

[`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)

## Examples

``` r
curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6,
                            cov = matrix(c(0.01, 0, 0, 0.02), 2))
head(pex_export_curves(curve, times = 0:10, n_sim = 5))
#>   time  estimate    draw_1    draw_2    draw_3    draw_4    draw_5
#> 1    0 1.0000000 1.0000000 1.0000000 1.0000000 1.0000000 1.0000000
#> 2    1 0.8900557 0.8853363 0.9070020 0.9057224 0.9242904 0.9223650
#> 3    2 0.7652287 0.7451377 0.7801490 0.7851814 0.8177298 0.8319432
#> 4    3 0.6470865 0.6109111 0.6513994 0.6651570 0.7058175 0.7425086
#> 5    4 0.5407822 0.4913364 0.5318096 0.5539713 0.5979149 0.6577728
#> 6    5 0.4477619 0.3890906 0.4261998 0.4550499 0.4987251 0.5793051
```
