# People eligible for a budget impact

The number of people eligible to start a strategy in each year (D268),
from a population and the fractions of it that are eligible, such as the
prevalence, the share diagnosed and the share treated, each year's
population growing by `growth`: for
[`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)'s
`eligible`.

## Usage

``` r
pex_eligible(population, fractions = 1, years = 5, growth = 0)
```

## Arguments

- population:

  The population in year 1.

- fractions:

  The fractions from 0 to 1 applied one after another, such as
  `c(prevalence = 0.01, diagnosed = 0.6, treated = 0.8)`.

- years:

  The number of years.

- growth:

  The yearly growth of the population, such as 0.005 for 0.5%.

## Value

A numeric vector of the people eligible in each year.

## See also

[`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md),
[`pex_uptake()`](https://pexeasy.ipen.page/reference/pex_uptake.md)

## Examples

``` r
pex_eligible(1e6, c(prevalence = 0.01, diagnosed = 0.6, treated = 0.8),
             years = 5, growth = 0.005)
#> [1] 4800.000 4824.000 4848.120 4872.361 4896.722
```
