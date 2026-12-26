# Results by health state

Tabulates the QALYs, life years or costs of each strategy by health
state, with the increments against a comparator: the disaggregated
results that health technology assessment submissions report, which show
where a strategy gains its QALYs and incurs its costs.

## Usage

``` r
pex_by_state(
  results,
  outcome = c("qaly", "ly", "cost"),
  comparator = NULL,
  discounted = TRUE,
  shares = FALSE
)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- outcome:

  `"qaly"` (the default), `"ly"` (life years) or `"cost"`.

- comparator:

  Comparator strategy; defaults to the model setting (or the first
  strategy).

- discounted:

  `TRUE` (the default) for discounted values, `FALSE` for undiscounted
  ones.

- shares:

  `TRUE` to add, after each increment, each state's share of the
  absolute increments: \\100 \|d_s\| / \sum_k \|d_k\|\\, where \\d_s\\
  is the increment in state \\s\\, as in NICE's tables of results by
  health state ("% absolute increment"). The shares add up to 100 in the
  Total row; they are `NA` when the two strategies do not differ in any
  state.

## Value

A data frame with one row per state and a last row `"Total"` (the totals
of the results' summary): `state`, one column per strategy and, for each
strategy other than the comparator, its increment against the comparator
in a column named `"<strategy> vs <comparator>"`, followed with
`shares = TRUE` by its shares in a column named
`"<strategy> vs <comparator>, % of absolute increment"`, with attributes
`outcome`, `comparator`, `discounted` and `shares`. All the values are
in the `by_state` element of the results.

## Details

The life years of a state are the time the cohort spends in it, and
death states have none. QALYs and costs on entry (the values counted
when people move into a state) count for the state entered, so a cost of
dying appears in the death state, and values counted at the start count
for the states where the cohort starts. Costs add up the cost categories
(the results of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) also give
the costs by category). A state that tracks the time spent in it is one
state.

A patient-level simulation has results by health state when its setting
`state_item` names the item that holds each patient's health state (see
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)):
the states are the values of that item, numbers in increasing order or
texts in the order they first appear. A time between two events counts
for the state the patient is in during it, and a value counted at an
event for the state after the event, so a cost of dying appears in the
death state.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
res <- pex_run(pex_example("sick_sicker"))
pex_by_state(res)
#>     state       SoC         A         B        AB  A vs SoC   B vs SoC
#> 1 Healthy 14.700808 14.700808 16.555583 16.555583 0.0000000  1.8547749
#> 2    Sick  3.009568  3.812119  3.637473  4.607466 0.8025514  0.6279057
#> 3  Sicker  3.636092  3.636092  2.648631  2.648631 0.0000000 -0.9874616
#> 4    Dead  0.000000  0.000000  0.000000  0.000000 0.0000000  0.0000000
#> 5   Total 21.346468 22.149020 22.841687 23.811680 0.8025514  1.4952190
#>    AB vs SoC
#> 1  1.8547749
#> 2  1.5978985
#> 3 -0.9874616
#> 4  0.0000000
#> 5  2.4652119
pex_by_state(res, "cost", comparator = "B")
#>     state       SoC         A         B        AB   SoC vs B    A vs B
#> 1 Healthy  29401.62  29401.62  33111.17  33111.17   -3709.55  -3709.55
#> 2    Sick  16051.03  64204.11  82449.39 140648.97  -66398.37 -18245.29
#> 3  Sicker 109082.77 196348.98 148323.32 211890.46  -39240.55  48025.66
#> 4    Dead      0.00      0.00      0.00      0.00       0.00      0.00
#> 5   Total 154535.41 289954.71 263883.88 385650.59 -109348.47  26070.83
#>     AB vs B
#> 1      0.00
#> 2  58199.57
#> 3  63567.14
#> 4      0.00
#> 5 121766.71
pex_by_state(res, shares = TRUE)
#>     state       SoC         A         B        AB  A vs SoC
#> 1 Healthy 14.700808 14.700808 16.555583 16.555583 0.0000000
#> 2    Sick  3.009568  3.812119  3.637473  4.607466 0.8025514
#> 3  Sicker  3.636092  3.636092  2.648631  2.648631 0.0000000
#> 4    Dead  0.000000  0.000000  0.000000  0.000000 0.0000000
#> 5   Total 21.346468 22.149020 22.841687 23.811680 0.8025514
#>   A vs SoC, % of absolute increment   B vs SoC
#> 1                                 0  1.8547749
#> 2                               100  0.6279057
#> 3                                 0 -0.9874616
#> 4                                 0  0.0000000
#> 5                               100  1.4952190
#>   B vs SoC, % of absolute increment  AB vs SoC
#> 1                          53.44954  1.8547749
#> 2                          18.09452  1.5978985
#> 3                          28.45594 -0.9874616
#> 4                           0.00000  0.0000000
#> 5                         100.00000  2.4652119
#>   AB vs SoC, % of absolute increment
#> 1                           41.77294
#> 2                           35.98761
#> 3                           22.23945
#> 4                            0.00000
#> 5                          100.00000
```
