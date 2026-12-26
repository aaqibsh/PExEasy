# Blended survival curves

`surv_blend()` blends two survival curves over a window of time (D301;
Che, Green and Baio, 2023): the first until `from`, the second after
`to`, and between them \\S(t) = S_1(t)^{1 - w(t)} S_2(t)^{w(t)}\\, whose
weight \\w(t)\\, from `blend_weight()`, rises from 0 to 1 as the beta
distribution function of `(time - from) / (to - from)` with shapes
`shape1` and `shape2` (1 and 1, a straight line). A trial's curve thus
hands over to long-term data, such as a registry's curve from a lookup
table or the general population's; the blended curve is a survival curve
for a partitioned survival model, and a Markov model's probability in a
cycle is `1 - S(time + cycle_length) / S(time)`, each from
`surv_blend()`.

## Usage

``` r
surv_blend(s1, s2, time, from, to, shape1 = 1, shape2 = 1)

blend_weight(time, from, to, shape1 = 1, shape2 = 1)
```

## Arguments

- s1, s2:

  The two curves' survival at `time`: the trial's, then the long-term
  one's.

- time:

  The time.

- from, to:

  The window over which the weight rises from 0 to 1.

- shape1, shape2:

  The beta distribution's shapes.

## Value

The blended survival (`surv_blend()`) or the weight of the second curve
(`blend_weight()`) at each time.

## References

Che Z, Green N, Baio G. Blended survival curves: a new approach to
extrapolation for time-to-event outcomes from clinical trials in health
technology assessment. Med Decis Making. 2023;43(3):299-310.

## Examples

``` r
t <- 0:20
trial <- surv_weibull(t, shape = 1.2, scale = 6)
registry <- exp(-0.08 * t)
round(surv_blend(trial, registry, t, from = 5, to = 12), 3)
#>  [1] 1.000 0.890 0.765 0.647 0.541 0.448 0.396 0.361 0.339 0.330 0.333 0.350
#> [13] 0.383 0.353 0.326 0.301 0.278 0.257 0.237 0.219 0.202
```
