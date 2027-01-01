# The EQ-5D value sets built into pex_eq5d()

Each value set that
[`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md) has
built in (D394, D414, D416): its name, the country whose general
population valued the states, the version of the EQ-5D, the value of the
worst state (33333 or 55555), the DOI of its paper and, where the paper
has none, the book or report that gives it. Besides the UK's and
England's, every value set of the eq5d package's tables of published
value sets (Morton and Nijjar, version 0.17.1, MIT licence): the
EQ-5D-5L sets of 45 countries and a pooled Western preference pattern
(Japan's and Peru's also by discrete choice alone, Sweden's of 2020
beside its current one), and the EQ-5D-3L sets of 31 countries by time
trade-off (the Netherlands' of 2006 beside its current one) and of 11 by
a visual analogue scale (marked VAS, 8 of them from Szende, Oppe and
Devlin, eds., 2007, EQ-5D Value Sets: Inventory, Comparative Review and
User Guide, Springer), checked against the values the papers give. Cite
the paper of the value set you use.

## Usage

``` r
pex_eq5d_value_sets()
```

## Value

A data frame with `name`, `country`, `version`, `worst`, `doi` and
`reference`.

## See also

[`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md)

## Examples

``` r
sets <- pex_eq5d_value_sets()
sets[sets$country %in% c("India", "United States", "Germany"), ]
#>          name       country  version      worst
#> 26 germany_3l       Germany EQ-5D-3L -0.2050000
#> 27 germany_5l       Germany EQ-5D-5L -0.6610000
#> 33   india_5l         India EQ-5D-5L -0.9225350
#> 89     usa_3l United States EQ-5D-3L -0.1090707
#> 90     usa_5l United States EQ-5D-5L -0.5730000
#>                                 doi reference
#> 26        10.1007/s10198-004-0264-z      <NA>
#> 27        10.1007/s40273-018-0615-8      <NA>
#> 33      10.1016/j.jval.2021.11.1370      <NA>
#> 89 10.1097/00005650-200503000-00003      <NA>
#> 90       10.1016/j.jval.2019.02.009      <NA>
```
