# Cost-effectiveness thresholds by country

The thresholds per QALY that HTA bodies and governments state or use
(D273), checked in December 2026 with their sources: a value, an upper
value where they give a range, and notes on how each is used. Thresholds
change and are rarely hard limits: check the current document before a
submission. Poland's is a rule, three times GDP per capita, whose value
is set by Statistics Poland's notice each autumn: the value here is that
of its notice of 29 October 2026 (D395).

## Usage

``` r
pex_thresholds(country = NULL)
```

## Arguments

- country:

  Countries to list; by default all.

## Value

A data frame with `country`, `body`, `case`, `currency`, `threshold`,
`upper` (`NA` without a range), `note` and `source`.

## See also

[`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md),
[`pex_apply_preset()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)

## Examples

``` r
pex_thresholds()[, c("country", "case", "currency", "threshold", "upper")]
#>          country                            case currency threshold  upper
#> 1        England                        Standard      GBP     25000  35000
#> 2       Scotland         Standard (NICE's range)      GBP     25000  35000
#> 3    Netherlands    Burden of disease 0.1 to 0.4      EUR     20000     NA
#> 4    Netherlands   Burden of disease 0.41 to 0.7      EUR     50000     NA
#> 5    Netherlands     Burden of disease 0.71 to 1      EUR     80000     NA
#> 6        Ireland                       Medicines      EUR     45000     NA
#> 7  United States Health-benefit price benchmarks      USD    100000 150000
#> 8          Japan                        Standard      JPY   5000000     NA
#> 9       Thailand                        Standard      THB    160000     NA
#> 10        Brazil                 Reference value      BRL     40000 120000
#> 11        Poland                       Statutory      PLN    270624     NA
```
