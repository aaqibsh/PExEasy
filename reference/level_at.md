# Continuous values between events

Functions of a value that changes continuously, such as a biomarker,
usable in simulation formulas: the value is kept at each event with its
rate, and between events follows its law. `level_at()` gives its level
`t` years on, `mean_level()` its mean over those years (to count it over
the time to the next event) and `time_to_level()` the years it takes to
reach `level` (`Inf` if it never does), which a reaction schedules as an
event: a treatment that changes the rate then moves the event with
`change_time`. A level the patients share, such as a tank or a waiting
list, with an inflow and an outflow, is a resource of kind `"stock"`
([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).
Laws: `"linear"`, x(t) = x0 + rate t; `"exponential"`, x(t) = x0
exp(rate t), x0 above 0; `"logistic"`, rising (rate above 0) or falling
towards `top` or 0, x0 between 0 and `top`.

## Usage

``` r
level_at(x0, rate, t, law = "linear", top = NA)

time_to_level(x0, rate, level, law = "linear", top = NA)

mean_level(x0, rate, t, law = "linear", top = NA)
```

## Arguments

- x0:

  The value now.

- rate:

  Its rate of change per year (for the exponential and logistic laws,
  the relative rate).

- t:

  Years from now.

- law:

  `"linear"`, `"exponential"` or `"logistic"`.

- top:

  The logistic law's upper limit.

- level:

  The level to reach.

## Value

Numbers, as many as the longest argument.

## Examples

``` r
# eGFR of 60 falling 3 a year: below 15 in 15 years.
time_to_level(60, -3, 15)
#> [1] 15
level_at(60, -3, 5)
#> [1] 45
mean_level(60, -3, 5)
#> [1] 52.5
```
