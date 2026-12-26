# Extended cost-effectiveness analysis by income group

The health gained, the out-of-pocket spending averted and the cases of
catastrophic health spending averted in each income group when patients
move from the comparator to a strategy (D284), as in an extended
cost-effectiveness analysis (Verguet et al. 2016). A patient's yearly
spending is the undiscounted cost of the chosen cost categories in the
model's first year (a tree's whole cost) times the share paid out of
pocket under each strategy; spending is catastrophic when it is more
than `threshold` of the household's yearly income. With `income_sd`,
incomes in a group follow a log-normal distribution with the group's
mean, so a share of its patients spends catastrophically; without it,
all or none do.

## Usage

``` r
pex_ecea(
  results,
  groups,
  strategy = NULL,
  comparator = NULL,
  threshold = 0.1,
  income_sd = NULL,
  categories = NULL
)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  cohort model or a tree.

- groups:

  A data frame with `group`, `patients` (the number treated), `income`
  (mean yearly household income), `oop_comparator` and `oop_strategy`
  (the shares of the cost paid out of pocket, 0 to 1).

- strategy, comparator:

  The strategies; by default the model's comparator and the first other
  strategy.

- threshold:

  The share of income beyond which spending is catastrophic, such as 0.1
  or 0.25.

- income_sd:

  The standard deviation of income within each group, as a share of its
  mean (one number or one per group); `NULL` for none.

- categories:

  The cost categories paid by patients; by default all.

## Value

A data frame with a row for each group and a total: `group`, `patients`,
`qalys_gained`, `oop_comparator`, `oop_strategy`, `oop_averted`,
`catastrophic_comparator`, `catastrophic_strategy` and
`catastrophic_averted` (numbers of patients).

## References

Verguet S, Kim JJ, Jamison DT (2016). Extended cost-effectiveness
analysis for health policy assessment: a tutorial. PharmacoEconomics
34(9), 913-923.

## See also

[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)

## Examples

``` r
r <- pex_run(pex_example("hiv"))
g <- data.frame(group = c("Poorest", "Middle", "Richest"),
                patients = c(500, 300, 200), income = c(4000, 12000, 40000),
                oop_comparator = 0.6, oop_strategy = 0.1)
pex_ecea(r, g, threshold = 0.25, income_sd = 0.5)
#>     group patients qalys_gained oop_comparator oop_strategy oop_averted
#> 1 Poorest      500     473.0911      1638770.6     366411.5   1272359.1
#> 2  Middle      300     283.8547       983262.4     219846.9    763415.5
#> 3 Richest      200     189.2364       655508.2     146564.6    508943.6
#> 4   Total     1000     946.1822      3277541.2     732822.9   2544718.2
#>   catastrophic_comparator catastrophic_strategy catastrophic_averted
#> 1              498.506440          1.682815e+02           330.224968
#> 2              199.210367          9.006236e-01           198.309743
#> 3                3.356705          1.181803e-05             3.356693
#> 4              701.073512          1.691821e+02           531.891405
```
