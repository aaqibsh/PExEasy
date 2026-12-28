# Compare strategies with one comparator

Computes incremental costs, effects, the ICER and the incremental net
monetary benefit (INMB) of every strategy against a comparator, and says
which quadrant of the cost-effectiveness plane each lies in. The ICER is
only reported when costs and effects move in the same direction; in the
south-west quadrant (less costly, less effective) it is the saving per
QALY lost, and the strategy is cost-effective when it exceeds the
threshold.

## Usage

``` r
pex_compare(cost, effect, strategy, comparator, wtp)
```

## Arguments

- cost, effect:

  Numeric vectors of costs and effects (e.g. QALYs).

- strategy:

  Character vector of strategy names.

- comparator:

  Name of the comparator strategy.

- wtp:

  Willingness-to-pay threshold per unit of effect.

## Value

A data frame with `strategy`, `comparator`, `inc_cost`, `inc_effect`,
`icer`, `inmb`, `quadrant` and `cost_effective` (`inmb > 0`).

## Examples

``` r
pex_compare(cost = c(100, 200), effect = c(1, 2),
            strategy = c("old", "new"), comparator = "old", wtp = 150)
#>   strategy comparator inc_cost inc_effect icer inmb                    quadrant
#> 1      new        old      100          1  100   50 more costly, more effective
#>   cost_effective
#> 1           TRUE
```
