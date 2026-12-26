# Cost-benefit analysis and return on investment

Compares each strategy with the comparator in money (D280), as public
health programmes are often judged: the investment (the extra costs of
the cost categories named as the programme's), the savings (the lower
costs of the other categories), the health gained valued in money (the
extra QALYs times `value_per_qaly`), the net benefit, the benefit-cost
ratio, the return on investment, (benefits - investment) / investment,
and the payback year, when the benefits so far first reach the
investment so far. With `value_per_qaly = 0` the return is financial
only.

## Usage

``` r
pex_cost_benefit(
  results,
  investment,
  value_per_qaly = 0,
  comparator = NULL,
  discounted = TRUE
)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  cohort model or a tree.

- investment:

  The cost categories of the programme.

- value_per_qaly:

  The money value of a QALY.

- comparator:

  The strategy compared with; by default the model's.

- discounted:

  Whether the costs and QALYs are discounted.

## Value

A data frame with a row for each other strategy: `strategy`,
`compared_to`, `investment`, `savings`, `health_value`, `benefits`,
`net_benefit`, `bcr`, `roi` and `payback_year` (years from the start,
`NA` if the benefits never reach the investment or for a tree).

## See also

[`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md),
[`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)

## Examples

``` r
r <- pex_run(pex_example("hiv"))
pex_cost_benefit(r, investment = "drug", value_per_qaly = 20000)
#>      strategy compared_to investment   savings health_value benefits
#> 1 Combination Monotherapy   5114.486 -823.7115     18923.64 18099.93
#>   net_benefit      bcr      roi payback_year
#> 1    12985.45 3.538954 2.538954            4
```
