# Set state costs from resource use and unit costs

Writes each state's cost of a cost category as the sum of the resources
it uses times their unit costs (D275), such as
`2 * c_gp_visit + 0.1 * c_admission`, so that the model's formulas keep
the breakdown and each quantity and unit cost can be a parameter that
the analyses vary. A row without a strategy is for every strategy; a
strategy's own rows for a state replace them for that strategy.

## Usage

``` r
pex_set_resource_costs(model, resources, category)
```

## Arguments

- model:

  A Markov or partitioned survival model.

- resources:

  A data frame with columns `state`, `item` (a label), `quantity` and
  `unit_cost` (each a number or a formula, such as a parameter's name),
  and optionally `strategy`. Quantities are per cycle or per year as the
  cost category's unit says.

- category:

  The cost category set; it must exist.

## Value

The model with the category's state values replaced, and the attribute
`breakdown`: the rows with their formula terms.

## See also

[`pex_drug_cost()`](https://pexeasy.ipen.page/reference/pex_drug_cost.md)

## Examples

``` r
m <- pex_example("hiv")
use <- data.frame(state = c("CD4 200-500", "CD4 200-500", "AIDS"),
                  item = c("GP visit", "Blood test", "Admission"),
                  quantity = c(4, 2, 0.5), unit_cost = c(39, 8, 2500))
m2 <- pex_set_resource_costs(m, use, category = "medical")
m2$state_values[m2$state_values$value == "medical", ]
#>       strategy         state   value     expression
#> 2  Monotherapy   CD4 200-500 medical 4 * 39 + 2 * 8
#> 5  Monotherapy CD4 below 200 medical        c_med_B
#> 8  Monotherapy          AIDS medical     0.5 * 2500
#> 11 Combination   CD4 200-500 medical 4 * 39 + 2 * 8
#> 14 Combination CD4 below 200 medical        c_med_B
#> 17 Combination          AIDS medical     0.5 * 2500
```
