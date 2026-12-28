# Results by year from shorter cycles

Adds up each strategy's results by year of the time horizon (D291):
costs, QALYs and life years, without and with discounting, from a model
whose cycles are shorter than a year, such as weekly cycles that capture
early events. Each cycle counts in the year in which it starts, so a
cycle that runs over the end of a year counts in the year it began. The
share of the cohort in each state is the trace at the end of each year.

## Usage

``` r
pex_by_year(results)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  Markov or partitioned survival model.

## Value

A data frame with `strategy`, `year`, `cost`, `qaly`, `ly`, `cost_disc`,
`qaly_disc`, `ly_disc`, a column per state and, with the setting
`start_date`, `date`: the date each year starts (item 221).

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
m <- pex_example("hiv")
m$settings$cycle_length <- 1 / 12
m$settings$n_cycles <- 240
head(pex_by_year(pex_run(m)))
#>      strategy year         cost         qaly           ly    cost_disc
#> 1 Monotherapy    1 5.666762e+04 6.085779e-01 6.085779e-01 5.517491e+04
#> 2 Monotherapy    2 7.826576e+03 6.318673e-02 6.318673e-02 7.241844e+03
#> 3 Monotherapy    3 3.925561e+02 3.008404e-03 3.008404e-03 3.430633e+02
#> 4 Monotherapy    4 1.536379e+01 1.156357e-04 1.156357e-04 1.267164e+01
#> 5 Monotherapy    5 5.455105e-01 4.071693e-06 4.071693e-06 4.245299e-01
#> 6 Monotherapy    6 1.846726e-02 1.372334e-07 1.372334e-07 1.355945e-02
#>      qaly_disc      ly_disc  CD4 200-500 CD4 below 200         AIDS     Death
#> 1 6.085779e-01 6.085779e-01 1.988376e-02  2.646049e-02 1.649260e-01 0.7887297
#> 2 6.318673e-02 6.318673e-02 3.953641e-04  5.653479e-04 1.044358e-02 0.9885957
#> 3 3.008404e-03 3.008404e-03 7.861326e-06  1.129936e-05 4.379709e-04 0.9995429
#> 4 1.156357e-04 1.156357e-04 1.563127e-07  2.247599e-07 1.602493e-05 0.9999836
#> 5 4.071693e-06 4.071693e-06 3.108086e-09  4.469200e-09 5.509305e-07 0.9999994
#> 6 1.372334e-07 1.372334e-07 6.180044e-11  8.886471e-11 1.832967e-08 1.0000000
```
