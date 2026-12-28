# Multi-criteria decision analysis

Scores options on several criteria and weighs them into one value, in
the simplest form of multi-criteria decision analysis: a linear value
function per criterion and a weighted sum (Thokala et al., 2016) (D316).
Each criterion's performance becomes a value from 0 (its worst) to 100
(its best); the weights are scaled to add up to 1. For each criterion,
the range of its weight over which the best option stays best, the other
weights keeping their proportions, shows how much the choice rests on
it.

## Usage

``` r
pex_mcda(performance, weights, direction = NULL, worst = NULL, best = NULL)
```

## Arguments

- performance:

  A data frame: the options' names in its first column and a numeric
  column per criterion.

- weights:

  The criteria's weights, named by criterion or in the order of the
  columns; scaled to add up to 1.

- direction:

  `"higher"` (more is better, the default) or `"lower"` for each
  criterion.

- worst, best:

  The performance that scores 0 and 100 on each criterion; by default
  the worst and best of the options.

## Value

A data frame with a row per option: its name, the value on each
criterion (columns `value_<criterion>`), the weighted `total` and its
`rank` (1 is best), with the attributes `weights` and `weight_ranges`
(each criterion's weight and the range of it over which the best option
stays best).

## References

Thokala P, Devlin N, Marsh K, et al. Multiple criteria decision analysis
for health care decision making - an introduction: report 1 of the ISPOR
MCDA Emerging Good Practices Task Force. Value Health. 2016;19(1):1-13.
[doi:10.1016/j.jval.2015.12.003](https://doi.org/10.1016/j.jval.2015.12.003)

## Examples

``` r
p <- data.frame(option = c("X", "Y", "Z"), efficacy = c(0.8, 0.9, 0.7),
                cost = c(10, 20, 8), safety = c(3, 4, 5))
pex_mcda(p, c(efficacy = 0.5, cost = 0.3, safety = 0.2),
         direction = c("higher", "lower", "higher"))
#>   option value_efficacy value_cost value_safety total rank
#> 1      X             50   83.33333            0    50    2
#> 2      Y            100    0.00000           50    60    1
#> 3      Z              0  100.00000          100    50    3
```
