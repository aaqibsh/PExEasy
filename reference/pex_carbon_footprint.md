# A carbon footprint from the costs

Turns each strategy's costs into greenhouse gas emissions (item 191), as
environmentally extended input-output analysis does: each cost
category's spending times its emission factor, in kilograms of carbon
dioxide equivalent (kg CO2e) per unit of currency, such as the factors a
national health service publishes for its spending. Emissions are not
discounted by default, as they are reported as totals.

## Usage

``` r
pex_carbon_footprint(model, factors, discounted = FALSE)
```

## Arguments

- model:

  A model, or the results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- factors:

  The emission factors, kg CO2e per unit of currency: one number for
  every cost category, or numbers named by category (a category not
  named counts 0).

- discounted:

  `TRUE` uses the discounted costs.

## Value

A data frame with a row per strategy: `co2e` (kg) and, by category,
`co2e_<category>`, and `difference`, the difference from the model's
comparator (or the first strategy).

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
pex_carbon_footprint(pex_example("hiv"), c(drug = 0.15, medical = 0.3))
#>      strategy     co2e co2e_medical co2e_drug difference
#> 1 Monotherapy 16392.97     13662.37  2730.595      0.000
#> 2 Combination 18098.69     14424.85  3673.841   1705.723
```
