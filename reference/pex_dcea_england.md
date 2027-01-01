# England's population by deprivation fifth, for a distributional analysis

The five groups of England's population by the Index of Multiple
Deprivation (IMD) of the neighbourhoods they live in, from the most to
the least deprived fifth, as
[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) takes
them: about 11.2 million people each (a fifth of England's 56.0 million
in mid-2018); their quality-adjusted life expectancy at birth in 2017-18
(Love-Koh et al. 2023, Table 2: 62.19 to 73.27 QALYs); equal shares of
the patients, to be replaced by those of the disease (such as its
hospital episodes by deprivation fifth); and their shares of the health
lost when the NHS spends more, which falls more on the deprived
(Love-Koh et al. 2020, Table 5: 26.36% to 13.88%).

## Usage

``` r
pex_dcea_england()
```

## Value

A data frame with `group`, `population`, `health`, `patients` and
`opportunity_cost`.

## References

Love-Koh J, Schneider P, McNamara S, Doran T, Gutacker N (2023).
Decomposition of quality-adjusted life expectancy inequalities by
mortality and health-related quality of life dimensions.
PharmacoEconomics 41(7), 831-841.
[doi:10.1007/s40273-023-01264-9](https://doi.org/10.1007/s40273-023-01264-9)

Love-Koh J, Cookson R, Claxton K, Griffin S (2020). Estimating social
variation in the health effects of changes in health care expenditure.
Medical Decision Making 40(2), 170-182.
[doi:10.1177/0272989X20904360](https://doi.org/10.1177/0272989X20904360)

## See also

[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)

## Examples

``` r
pex_dcea_england()
#>                    group population health patients opportunity_cost
#> 1  IMD 1 (most deprived)   11200000  62.19      0.2           0.2636
#> 2                  IMD 2   11200000  65.54      0.2           0.2193
#> 3                  IMD 3   11200000  69.54      0.2           0.2180
#> 4                  IMD 4   11200000  71.12      0.2           0.1603
#> 5 IMD 5 (least deprived)   11200000  73.27      0.2           0.1388
```
