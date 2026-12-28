# Expected values at each node of a decision tree

Rolls a decision tree back (D270): for each node of each strategy, the
probability of its branch, the share of the cohort that reaches it, and
the expected cost, QALYs and life years of the people who reach it, its
own values and those of the nodes after it, weighted by their branches'
probabilities. The first node's are the strategy's results.
`pex_diagram_svg(model, values = TRUE)` writes them under each node.

## Usage

``` r
pex_tree_rollback(model, strategy = NULL)
```

## Arguments

- model:

  A decision tree model.

- strategy:

  The strategies; by default all.

## Value

A data frame with `strategy`, `node`, `probability`, `reach`, `cost`,
`qaly` and `ly`, in the order of the nodes; a node that no one reaches
has `NA` values.

## See also

[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)

## Examples

``` r
pex_tree_rollback(pex_example("migraine_tree"))
#>               strategy            node probability      reach        cost
#> 1          Sumatriptan          Attack       1.000 1.00000000   22.058057
#> 2          Sumatriptan          Relief       0.558 0.55800000    6.536600
#> 3          Sumatriptan   No recurrence       0.594 0.33145200    0.000000
#> 4          Sumatriptan      Recurrence       0.406 0.22654800   16.100000
#> 5          Sumatriptan       No relief       0.442 0.44200000    5.227680
#> 6          Sumatriptan  Endures attack       0.920 0.40664000    0.000000
#> 7          Sumatriptan  Emergency room       0.080 0.03536000   65.346000
#> 8          Sumatriptan    Relief in ER       0.998 0.03528928    0.000000
#> 9          Sumatriptan Hospitalization       0.002 0.00007072 1093.000000
#> 10 Caffeine-Ergotamine          Attack       1.000 1.00000000    4.714972
#> 11 Caffeine-Ergotamine          Relief       0.379 0.37900000    0.392040
#> 12 Caffeine-Ergotamine   No recurrence       0.703 0.26643700    0.000000
#> 13 Caffeine-Ergotamine      Recurrence       0.297 0.11256300    1.320000
#> 14 Caffeine-Ergotamine       No relief       0.621 0.62100000    5.227680
#> 15 Caffeine-Ergotamine  Endures attack       0.920 0.57132000    0.000000
#> 16 Caffeine-Ergotamine  Emergency room       0.080 0.04968000   65.346000
#> 17 Caffeine-Ergotamine    Relief in ER       0.998 0.04958064    0.000000
#> 18 Caffeine-Ergotamine Hospitalization       0.002 0.00009936 1093.000000
#>             qaly          ly
#> 1   0.0011413030 0.002737851
#> 2   0.0026266940 0.000000000
#> 3   0.0027378508 0.000000000
#> 4   0.0024640657 0.000000000
#> 5  -0.0007339192 0.000000000
#> 6  -0.0008213552 0.000000000
#> 7   0.0002715948 0.000000000
#> 8   0.0002737851 0.000000000
#> 9  -0.0008213552 0.000000000
#> 10  0.0005510635 0.002737851
#> 11  0.0026565366 0.000000000
#> 12  0.0027378508 0.000000000
#> 13  0.0024640657 0.000000000
#> 14 -0.0007339192 0.000000000
#> 15 -0.0008213552 0.000000000
#> 16  0.0002715948 0.000000000
#> 17  0.0002737851 0.000000000
#> 18 -0.0008213552 0.000000000
```
