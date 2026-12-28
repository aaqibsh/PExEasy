# Fill a model's budget table from the eligible people and market shares

Sets the budget table of a model, the people who start each strategy in
each year (see
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)),
from the number of people eligible to start in each year and the market
share of each strategy in each year, without the new technology (the
current mix) and with it (the new mix): the people who start a strategy
in a year are the year's eligible people times the strategy's share.

## Usage

``` r
pex_set_budget(
  model,
  eligible,
  current,
  new = NULL,
  scenario = NULL,
  uptake = NULL,
  strategy = NULL
)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

- eligible:

  The number of people eligible to start a strategy in each year: one
  number for every year, or one for each year.

- current, new:

  The market shares of the strategies in each year without and with the
  new technology, as fractions from 0 to 1 that add up to 1 in each
  year: a vector named by strategy (the same shares every year), or a
  matrix or data frame with a column named by each strategy and a row
  for each year (one row for every year). A strategy not named has a
  share of 0. `new` may be left out for `uptake`.

- scenario:

  `NULL` to set the budget table, or the name of a scenario of the
  budget table (the `budget_scenarios` argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md))
  whose rows to set in place of its rows so far.

- uptake, strategy:

  Instead of `new` (D268): the share that the new technology `strategy`
  takes in each year, such as from
  [`pex_uptake()`](https://pexeasy.ipen.page/reference/pex_uptake.md),
  from the other strategies in proportion to their current shares: the
  new mix is the current mix times `1 - uptake`, plus `uptake` of
  `strategy`.

## Value

The model, with its budget table or the scenario's rows set.

## Details

The number of years is the longest of `eligible` and the rows of
`current` and `new`, each of which gives one value for every year or one
for each year. Count the people already treated as eligible in year 1:
each year's people follow the model from its start. The table replaces
the model's budget table, with a row for each year and each strategy
that either mix names.

## See also

[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)

## Examples

``` r
m <- pex_set_budget(pex_example("hiv"), eligible = c(1000, 250, 250, 250),
                    current = c(Monotherapy = 1, Combination = 0),
                    new = rbind(c(Monotherapy = 0.75, Combination = 0.25),
                                c(0.5, 0.5), c(0.3, 0.7), c(0.2, 0.8)))
m$budget
#>   year    strategy current new
#> 1    1 Monotherapy    1000 750
#> 2    1 Combination       0 250
#> 3    2 Monotherapy     250 125
#> 4    2 Combination       0 125
#> 5    3 Monotherapy     250  75
#> 6    3 Combination       0 175
#> 7    4 Monotherapy     250  50
#> 8    4 Combination       0 200
pex_budget_impact(pex_run(m))
#> Budget impact, undiscounted (GBP)
#>  Year Current mix    New mix Budget impact Cumulative impact
#>     1   5,462,569  5,928,984       466,415           466,415
#>     2   7,425,153  8,036,163       611,010         1,077,425
#>     3   9,274,379  9,691,862       417,483         1,494,908
#>     4  10,860,413 11,431,204       570,791         2,065,699
#> Life years and QALYs, undiscounted
#>  Year Life years, current mix Life years, new mix Life years, difference
#>     1                   990.2               991.4                    1.2
#>     2                 1,211.6             1,217.6                    6.0
#>     3                 1,399.2             1,414.2                   15.0
#>     4                 1,550.8             1,578.6                   27.8
#>  QALYs, current mix QALYs, new mix QALYs, difference
#>               990.2          991.4               1.2
#>             1,211.6        1,217.6               6.0
#>             1,399.2        1,414.2              15.0
#>             1,550.8        1,578.6              27.8
#> Cost categories: medical, drug
# A scenario with twice as many people eligible
m <- pex_set_budget(m, eligible = c(2000, 500, 500, 500),
                    current = c(Monotherapy = 1, Combination = 0),
                    new = rbind(c(Monotherapy = 0.75, Combination = 0.25),
                                c(0.5, 0.5), c(0.3, 0.7), c(0.2, 0.8)),
                    scenario = "More people eligible")
pex_budget_impact(pex_run(m))$scenarios
#> Budget impact of each scenario, undiscounted (GBP)
#>  Scenario              Year 1    Year 2  Year 3    Year 4     Total
#>  Base case            466,415   611,010 417,483   570,791 2,065,699
#>  More people eligible 932,830 1,222,020 834,965 1,141,581 4,131,397
#>  Change from the base case
#>                          0
#>                  2,065,699
#> Cost categories: medical, drug
```
