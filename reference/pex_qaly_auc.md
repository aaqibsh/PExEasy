# QALYs from repeated utility measurements

Computes each patient's QALYs as the area under their utility curve,
from repeated measurements such as EQ-5D scores at the visits of a trial
(D313): straight lines join the measurements (the trapezoidal rule),
from the first to the last. A patient who dies should have a row with a
utility of 0 at the time of death. With `group`, it also gives each
group's mean QALYs and the difference from the first group, unadjusted
and adjusted for baseline utility by regression (Manca, Hawkins and
Sculpher, 2005), as baseline utility is part of the area and rarely
balanced between arms.

## Usage

``` r
pex_qaly_auc(
  data,
  id = "id",
  time = "time",
  utility = "utility",
  group = NULL,
  discount = 0
)
```

## Arguments

- data:

  A data frame in long format: one row per measurement.

- id, time, utility:

  The names of the columns of the patient, the time of the measurement
  in years and the utility.

- group:

  The name of the column of the arm or group, or `NULL`.

- discount:

  A yearly discount rate applied to the utilities before the area is
  taken, 0 by default (within a year it seldom matters).

## Value

A data frame with a row per patient (`id`, `group` where given,
`baseline`, the utility at the first measurement, and `qaly`), with the
attribute `summary` when `group` is given: each group's number of
patients and mean QALYs, and the difference from the first group with
its standard error, unadjusted and adjusted for baseline.

## References

Manca A, Hawkins N, Sculpher MJ. Estimating mean QALYs in trial-based
cost-effectiveness analysis: the importance of controlling for baseline
utility. Health Econ. 2005;14(5):487-496.
[doi:10.1002/hec.944](https://doi.org/10.1002/hec.944)

## See also

[`pex_trial_cea()`](https://pexeasy.ipen.page/reference/pex_trial_cea.md)

## Examples

``` r
d <- data.frame(id = rep(1:4, each = 3), time = rep(c(0, 0.5, 1), 4),
                utility = c(0.6, 0.7, 0.8, 0.5, 0.5, 0.6,
                            0.7, 0.8, 0.9, 0.4, 0.6, 0.7),
                arm = rep(c("A", "B"), each = 6))
q <- pex_qaly_auc(d, group = "arm")
attr(q, "summary")
#>   group n   mean difference        se adjusted_difference adjusted_se
#> 1     A 2 0.6125      0.000        NA               0.000          NA
#> 2     B 2 0.6875      0.075 0.1425219               0.075  0.06708204
```
