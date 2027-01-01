# Full incremental cost-effectiveness analysis

Sorts strategies by cost, removes strongly dominated and then extendedly
dominated strategies, and computes incremental cost-effectiveness ratios
(ICERs) along the efficiency frontier.

## Usage

``` r
pex_icer(cost, effect, strategy)
```

## Arguments

- cost, effect:

  Numeric vectors of costs and effects (e.g. QALYs).

- strategy:

  Character vector of strategy names.

## Value

A data frame ordered by cost with `strategy`, `cost`, `effect`, `status`
(`"reference"`, `"frontier"`, `"dominated"`, `"extendedly dominated"` or
`"identical"`), `compared_to`, `inc_cost`, `inc_effect`, `icer` and an
explanatory `note`.

## Details

A strategy is *dominated* if another costs the same or less and is at
least as effective (and better on one of the two). It is *extendedly
dominated* if its ICER is higher than that of the next more effective
strategy on the frontier, so a mix of its neighbours would do better.
Strategies with exactly the same costs and effects as a cheaper-listed
one are marked `"identical"`.

## See also

[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
for comparisons against one comparator.

## Examples

``` r
pex_icer(cost = c(0, 10000, 30000, 25000, 35000),
         effect = c(0, 1, 1.5, 1.2, 1.4),
         strategy = c("A", "B", "C", "D", "E"))
#>   strategy  cost effect               status compared_to inc_cost inc_effect
#> 1        A     0    0.0            reference        <NA>       NA         NA
#> 2        B 10000    1.0             frontier           A    10000        1.0
#> 3        D 25000    1.2 extendedly dominated        <NA>       NA         NA
#> 4        C 30000    1.5             frontier           B    20000        0.5
#> 5        E 35000    1.4            dominated        <NA>       NA         NA
#>    icer                                                                note
#> 1    NA                    Lowest-cost strategy on the efficiency frontier.
#> 2 10000                        On the efficiency frontier, compared with A.
#> 3    NA                           Extendedly dominated by a mix of B and C.
#> 4 40000                        On the efficiency frontier, compared with B.
#> 5    NA Dominated by C: it costs at least as much and is no more effective.
```
