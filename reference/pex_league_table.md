# League table and expansion path of programmes

Ranks programmes by the order in which they would be bought as the
budget grows, in the manner of WHO-CHOICE's generalised
cost-effectiveness analysis (Hutubessy, Chisholm and Tan-Torres Edejer,
2003) (D315). Each step buys the programme, or the upgrade within a
group of alternatives, with the lowest incremental cost per unit of
health gained; programmes of different groups add up. A programme that
is never bought is dominated, or extendedly dominated within its group.
With a budget, the steps that fit within it are marked.

## Usage

``` r
pex_league_table(
  data,
  intervention = "intervention",
  cost = "cost",
  effect = "effect",
  group = NULL,
  budget = NULL
)
```

## Arguments

- data:

  A data frame with a row per programme.

- intervention, cost, effect:

  The names of the columns of the programme, its total cost and its
  health gain (QALYs gained or DALYs averted, more being better), each
  against doing nothing.

- group:

  The name of the column of groups of alternatives (such as one
  programme at several levels of coverage), of which at most one is
  chosen; `NULL` makes every programme its own group.

- budget:

  The budget, or `NULL`.

## Value

A data frame with a row per step of the expansion path: `step`,
`intervention`, `group`, `replaces` (the alternative of its group that
it replaces, or `""`), the incremental `cost` and `effect`, the `icer`,
`cumulative_cost`, `cumulative_effect` and, with a budget,
`within_budget`. The attribute `left_out` names the programmes never
bought, and `chosen` those bought within the budget.

## References

Hutubessy R, Chisholm D, Tan-Torres Edejer T. Generalized
cost-effectiveness analysis for national-level priority-setting in the
health sector. Cost Eff Resour Alloc. 2003;1(1):8.
[doi:10.1186/1478-7547-1-8](https://doi.org/10.1186/1478-7547-1-8)

## Examples

``` r
d <- data.frame(intervention = c("A", "B", "C low", "C high"),
                cost = c(100, 300, 200, 500), effect = c(10, 15, 10, 20),
                group = c("A", "B", "C", "C"))
pex_league_table(d, group = "group", budget = 650)
#>   step intervention group replaces cost effect icer cumulative_cost
#> 1    1            A     A           100     10   10             100
#> 2    2            B     B           300     15   20             400
#> 3    3        C low     C           200     10   20             600
#> 4    4       C high     C    C low  300     10   30             900
#>   cumulative_effect within_budget
#> 1                10          TRUE
#> 2                25          TRUE
#> 3                35          TRUE
#> 4                45         FALSE
```
