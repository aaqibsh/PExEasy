# Hazards from a survival table

Turns a survival table, such as a Kaplan-Meier curve read off a figure
or a published life table, into the hazard of each interval between its
times (item 164): the constant hazard that takes the survival from one
time to the next, `-log(S(t[i + 1]) / S(t[i])) / (t[i + 1] - t[i])`, or
those hazards smoothed with a moving average of `smooth` intervals,
weighted by their lengths; an interval in which the survival reaches 0
keeps its infinite hazard.

## Usage

``` r
pex_hazard_table(time, survival, smooth = 1L)
```

## Arguments

- time:

  Times, increasing, the first usually 0.

- survival:

  The survival at each time, from 1 down, never rising.

- smooth:

  A whole number of intervals to average the hazards over (an odd number
  centres the average); 1 for no smoothing.

## Value

A data frame with a row per interval: `start`, `end`, `survival` at the
start, `hazard` (per unit of `time`) and `probability` of the event over
the interval.

## See also

[`pex_fit_piecewise()`](https://pexeasy.ipen.page/reference/pex_fit_piecewise.md),
[`tp_pwexp()`](https://pexeasy.ipen.page/reference/pex_survival.md)

## Examples

``` r
pex_hazard_table(c(0, 1, 2, 3, 5), c(1, 0.8, 0.65, 0.55, 0.4))
#>   start end survival    hazard probability
#> 1     0   1     1.00 0.2231436   0.2000000
#> 2     1   2     0.80 0.2076394   0.1875000
#> 3     2   3     0.65 0.1670541   0.1538462
#> 4     3   5     0.55 0.1592269   0.2727273
```
