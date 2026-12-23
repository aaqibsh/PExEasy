# Standard error from a confidence interval

Converts a confidence interval into the standard error that a PEx Easy
parameter's distribution takes, for estimates published with an interval
only.

## Usage

``` r
pex_se_from_ci(lower, upper, dist, level = 0.95)
```

## Arguments

- lower, upper:

  Lower and upper limits of the interval (vectors of the same length).

- dist:

  The parameter's distribution: `"normal"`, `"lognormal"`, `"beta"` or
  `"gamma"`. It has no default, because the lognormal's standard error
  is on another scale.

- level:

  Confidence level of the interval.

## Value

The standard error, one per interval.

## Details

For a lognormal distribution the standard error is on the log scale,
\\(\log(upper) - \log(lower)) / (2 z)\\, where \\z\\ is the standard
normal quantile of the confidence level (1.96 for 95%): the interval of
a ratio, such as a hazard ratio, is symmetric on that scale. For the
normal, beta and gamma distributions it is \\(upper - lower) / (2 z)\\,
the normal approximation; beta and gamma distributions with this
standard error have an interval close to the published one unless it is
very skewed. The app shows the interval each distribution then has, to
check.

## Examples

``` r
# A hazard ratio of 0.509 (95% CI 0.365 to 0.710), a lognormal parameter
pex_se_from_ci(0.365, 0.710, "lognormal")
#> [1] 0.1697398
# A utility of 0.85 (95% CI 0.79 to 0.91), a beta parameter
pex_se_from_ci(0.79, 0.91, "beta")
#> [1] 0.03061281
```
