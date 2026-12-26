# Costs from the payer's and society's perspectives

Each strategy's costs from the payer's perspective (without the cost
categories whose `perspective` is `"societal"`, such as lost
productivity, informal care and travel) and from society's (all
categories), with the QALYs and each perspective's ICER against the
comparator (D278), from one base-case run. The model's setting
`perspective` chooses which of the two the other results and analyses
count. In a patient-level simulation, the cost outcomes (`outcomes` of
kind `"cost"`) have the `perspective`.

## Usage

``` r
pex_perspectives(results, comparator = NULL)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- comparator:

  The strategy compared with; by default the model's comparator, else
  the first strategy.

## Value

A data frame with `strategy`, `cost_payer`, `cost_societal`, `qaly`,
`icer_payer` and `icer_societal` (`NA` for the comparator).

## See also

[`pex_productivity_cost()`](https://pexeasy.ipen.page/reference/pex_productivity_cost.md),
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)

## Examples

``` r
m <- pex_example("hiv")
m$cost_categories <- rbind(m$cost_categories, data.frame(
  name = "productivity", description = "Work lost", unit = "cycle",
  perspective = "societal"))
m$state_values <- rbind(m$state_values, data.frame(
  strategy = rep(m$strategies$name, each = 3),
  state = rep(m$states$name[1:3], 2), value = "productivity",
  expression = rep(c("1000", "3000", "8000"), 2)))
pex_perspectives(pex_run(m))
#>      strategy cost_payer cost_societal     qaly icer_payer icer_societal
#> 1 Monotherapy   44663.45      69828.10 7.991207         NA            NA
#> 2 Combination   50601.65      75432.69 8.937389   6275.956      5923.378
```
