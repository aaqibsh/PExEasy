# Severity rules of HTA agencies as QALY weights

The severity rules of NICE, the Netherlands and Norway as the weights of
[`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)
(D282). NICE weights QALYs by 1.2 or 1.7. The Netherlands (Zorginstituut
Nederland, Cost-effectiveness in practice, 2015) has reference values of
20,000, 50,000 and 80,000 euros per QALY for a burden of disease
(proportional shortfall) from 0.1, 0.41 and 0.71: weights 1, 2.5 and 4
at 20,000 euros. Norway (Meld. St. 34 (2015-2016) and the Norwegian
Medicines Agency's guidelines) has six classes of absolute shortfall,
from 0, 4, 8, 12, 16 and 20 QALYs, with thresholds of 275,000 to 825,000
kroner per QALY: weights 1 to 3 at 275,000 kroner. Each agency says how
to compute its shortfall (discounting, life tables and utilities): give
[`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)
the general population's QALYs computed that way.

## Usage

``` r
pex_severity_weights(agency = c("nice", "netherlands", "norway"))
```

## Arguments

- agency:

  `"nice"`, `"netherlands"` or `"norway"`.

## Value

A data frame with columns `weight`, `proportional` and `absolute`, with
attributes `wtp` (the threshold the weights multiply, `NULL` for NICE,
which keeps the model's) and `currency`.

## See also

[`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)

## Examples

``` r
pex_severity_weights("norway")
#>   weight proportional absolute
#> 1    1.0           NA        0
#> 2    1.4           NA        4
#> 3    1.8           NA        8
#> 4    2.2           NA       12
#> 5    2.6           NA       16
#> 6    3.0           NA       20
sev <- pex_severity(pex_run(pex_example("hiv")), general_qalys = 20,
                    weights = "netherlands")
#> Warning: pex_severity(): the rule's threshold is in EUR but the model's currency is GBP.
```
