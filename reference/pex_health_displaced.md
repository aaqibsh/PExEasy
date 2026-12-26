# Health displaced by the budget impact

The health that a budget impact displaces elsewhere in the health system
(D267): each year's net budget impact divided by `k`, the cost at which
the system produces a QALY with the money it would have spent otherwise,
beside the QALYs the new mix gains that year, and their difference, the
net health effect. NICE's budget impact test asks for a commercial
discussion when the net budget impact is more than 20 million pounds in
any of the first three years; the result says whether it is (for budgets
in GBP).

## Usage

``` r
pex_health_displaced(budget, k = NULL)
```

## Arguments

- budget:

  A budget impact from
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md).

- k:

  The cost per QALY of the health that the budget displaces; by default
  the model's willingness to pay. Estimates for the NHS in England are
  about 15,000 pounds (Claxton et al. 2015).

## Value

A data frame with `year`, `impact`, `qaly_gained` (the new mix's
undiscounted QALYs minus the current mix's), `displaced` (`impact / k`)
and `net_health`, with the attribute `nice_test`: a list of the largest
impact in the first three years and whether it is above 20 million (`NA`
for a budget in another currency).

## References

Claxton K, Martin S, Soares M, et al. (2015). Methods for the estimation
of the National Institute for Health and Care Excellence
cost-effectiveness threshold. *Health Technology Assessment* 19(14).

## See also

[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)

## Examples

``` r
b <- pex_budget_impact(pex_run(pex_example("hiv")))
pex_health_displaced(b, k = 15000)
#>   year   impact qaly_gained displaced net_health
#> 1    1 466415.2    1.203431  31.09435 -29.890915
#> 2    2 611010.1    6.044618  40.73401 -34.689390
#> 3    3 417482.7   15.026642  27.83218 -12.805538
#> 4    4 570790.6   27.805146  38.05271 -10.247561
#> 5    5 655092.2   43.210889  43.67281  -0.461924
```
