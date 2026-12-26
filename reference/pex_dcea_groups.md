# Groups of a distributional analysis from a country's life table

Builds the groups of
[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) for any
country (D283): each group's health is its quality-adjusted life
expectancy from `age`, from the country's life table
([`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md))
with every age's hazard of death multiplied by the group's mortality
ratio, and the general population's utilities by age multiplied by the
group's utility ratio (at most 1). Mortality and utility ratios by
income, deprivation or education are published for many countries where
full tables of health by group are not. Life years are counted at
mid-year, without discounting, to age 100.

## Usage

``` r
pex_dcea_groups(
  country,
  groups,
  mortality_ratio,
  utility_ratio = 1,
  population = 1,
  patients = NULL,
  opportunity_cost = NULL,
  age = 0,
  utility = 1,
  male_share = 0.5
)
```

## Arguments

- country:

  A country's name or code, as for
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md).

- groups:

  The groups' names, from the worst off to the best off.

- mortality_ratio:

  Each group's hazard ratio of death against the whole population.

- utility_ratio:

  Each group's utility relative to the population's.

- population:

  Each group's number of people (or one number for each).

- patients, opportunity_cost:

  Each group's share of the patients and of the health lost to the
  costs; by default the groups' shares of the population.

- age:

  The age from which health is counted.

- utility:

  The population's utilities by age: a source of
  [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  or one number for every age.

- male_share:

  The share of men in the life table.

## Value

A data frame with `group`, `population`, `health`, `patients` and
`opportunity_cost`, as
[`pex_dcea_england()`](https://pexeasy.ipen.page/reference/pex_dcea_england.md).

## See also

[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)

## Examples

``` r
pex_dcea_groups("Spain", paste("Income", 1:5), c(1.4, 1.15, 1, 0.9, 0.75),
                c(0.95, 0.98, 1, 1.01, 1.02), utility = "spain_3l")
#>      group population   health patients opportunity_cost
#> 1 Income 1          1 71.04974      0.2              0.2
#> 2 Income 2          1 74.78712      0.2              0.2
#> 3 Income 3          1 77.36526      0.2              0.2
#> 4 Income 4          1 78.92153      0.2              0.2
#> 5 Income 5          1 80.98872      0.2              0.2
```
