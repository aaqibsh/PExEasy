# Censored survival data simulated from a curve

Draws a data set of times to the event from a fitted or published curve
(item 166), with the censoring of a trial: people enter uniformly over
`accrual` and are followed until `follow_up` after the last entry, or
until a time drawn from an exponential censoring rate; a cure curve's
cured people never have the event. For checking a fit, planning a study
or teaching.

## Usage

``` r
pex_simulate_survival(
  curve,
  n,
  follow_up,
  accrual = 0,
  censor_rate = 0,
  groups = NULL,
  max_time = 100,
  distribution = NULL,
  seed = 1L
)
```

## Arguments

- curve:

  A curve from
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md),
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  or
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  (with `distribution` naming one of the latter's).

- n:

  Number of people (of each group, with several groups).

- follow_up:

  Follow-up after the last person enters, in years.

- accrual:

  Length of the time over which people enter, in years.

- censor_rate:

  A yearly rate of other censoring (loss to follow-up).

- groups:

  The rows of the curve's formulas to draw from (all by default), such
  as each arm.

- max_time:

  Longest time of the grid, in years.

- distribution:

  For the result of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  the curve's name, such as `"weibull"`.

- seed:

  Random seed.

## Value

A data frame with `time` (years), `event` (1 or 0) and, for a curve with
several rows, the columns that name them (such as the group).

## Details

Each time is the time at which the curve's survival falls to a uniform
random number, found on a fine grid of the curve to `max_time` and
interpolated on the log scale; one beyond `max_time` is censored there.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6)
d <- pex_simulate_survival(curve, n = 300, follow_up = 3, accrual = 2)
summary(d)
#>       time             event       
#>  Min.   :0.09993   Min.   :0.0000  
#>  1st Qu.:2.34182   1st Qu.:0.0000  
#>  Median :3.37556   Median :0.0000  
#>  Mean   :3.12559   Mean   :0.4133  
#>  3rd Qu.:4.15053   3rd Qu.:1.0000  
#>  Max.   :4.99613   Max.   :1.0000  
fits <- pex_fit_survival(d, "time", "event", "os", distributions = "weibull")
fits$weibull$parameters[, c("name", "value")]
#>       name    value
#> 1 os_shape 1.251946
#> 2 os_scale 6.479921
```
