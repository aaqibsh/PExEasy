# Productivity costs by the human capital or friction cost method

The cost of work lost to illness (D278): by the human capital method,
every day lost times the cost of a day's work; by the friction cost
method, only the days until the worker is replaced (the friction
period), times the elasticity of the work lost (the share not made up by
others). The friction period, elasticity and wages are set by each
country's costing guidance, such as the Dutch costing manual: give the
current values. The result can be the cost of a state per cycle in a
category whose perspective is `"societal"`.

## Usage

``` r
pex_productivity_cost(
  days_lost,
  cost_per_day,
  method = c("human_capital", "friction"),
  friction_days = NULL,
  elasticity = 1
)
```

## Arguments

- days_lost:

  Days of work lost.

- cost_per_day:

  The cost of a day's work, such as the mean wage with the employer's
  costs.

- method:

  `"human_capital"` or `"friction"`.

- friction_days:

  The friction period in days, for the friction method.

- elasticity:

  The share of the work lost that is not made up, for the friction
  method.

## Value

The productivity costs, one for each value of `days_lost`.

## See also

[`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md)

## Examples

``` r
pex_productivity_cost(c(30, 200), 250)
#> [1]  7500 50000
pex_productivity_cost(c(30, 200), 250, "friction", friction_days = 85,
                      elasticity = 0.8)
#> [1]  6000 17000
```
