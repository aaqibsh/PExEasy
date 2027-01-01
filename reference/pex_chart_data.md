# The tables of results a chart can draw

The results of a model as tables of variables (item 201), for
[`pex_chart()`](https://pexeasy.ipen.page/reference/pex_chart.md) and
the app's chart builder: `"cycles"`, each strategy's values per cycle
(time, costs, QALYs, life years, discounted and not); `"trace"`, each
strategy's share of the cohort in each state per cycle; `"summary"`,
each strategy's totals; and `"psa"`, each sample of a PSA, its
parameters and each strategy's cost and QALYs.

## Usage

``` r
pex_chart_data(results, source = c("cycles", "trace", "summary", "psa"))
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), or for
  `"psa"` the result of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- source:

  The table: `"cycles"`, `"trace"`, `"summary"` or `"psa"`.

## Value

A data frame, with a column `strategy` but for `"psa"`.

## See also

[`pex_chart()`](https://pexeasy.ipen.page/reference/pex_chart.md)

## Examples

``` r
r <- pex_run(pex_example("hiv"))
head(pex_chart_data(r, "cycles"))
#>      strategy cycle time   df_cost df_effect     cost      qaly        ly
#> 1 Monotherapy     1    0 0.9433962         1 5462.569 0.9901961 0.9901961
#> 2 Monotherapy     2    1 0.8899964         1 6059.511 0.9640015 0.9640015
#> 3 Monotherapy     3    2 0.8396193         1 6393.860 0.9106405 0.9106405
#> 4 Monotherapy     4    3 0.7920937         1 6381.429 0.8346004 0.8346004
#> 5 Monotherapy     5    4 0.7472582         1 6076.782 0.7447853 0.7447853
#> 6 Monotherapy     6    5 0.7049605         1 5573.943 0.6498188 0.6498188
#>   cost_disc qaly_disc   ly_disc
#> 1  5153.367 0.9901961 0.9901961
#> 2  5392.943 0.9640015 0.9640015
#> 3  5368.408 0.9106405 0.9106405
#> 4  5054.689 0.8346004 0.8346004
#> 5  4540.925 0.7447853 0.7447853
#> 6  3929.410 0.6498188 0.6498188
```
