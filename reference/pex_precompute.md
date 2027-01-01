# Results precomputed for others to browse

Runs a model at every combination of chosen values of some parameters
(item 203) and keeps each combination's results, for people without
PExEasy: a table to filter, as a CSV file, or a web page with a section
per value of the first parameter, which opens without any program or
script.

## Usage

``` r
pex_precompute(model, values, wtp = NULL, file = NULL)
```

## Arguments

- model:

  A Markov, partitioned survival or decision tree model.

- values:

  The values of each parameter, a list named by parameter; at most
  10,000 combinations.

- wtp:

  The threshold of the net monetary benefit; by default the model's.

- file:

  A file to write: ending in `.csv` or `.html`; `NULL` for none.

## Value

A data frame with a column per parameter, each strategy's cost, QALYs
and net monetary benefit, and the `optimal` strategy, invisibly when a
file is written.

## See also

[`pex_multiway()`](https://pexeasy.ipen.page/reference/pex_multiway.md)

## Examples

``` r
pex_precompute(pex_example("hiv"),
               list(c_zido = c(2000, 2278, 2600), rr_comb = c(0.45, 0.509, 0.6)))
#>   c_zido rr_comb cost_Monotherapy qaly_Monotherapy nmb_Monotherapy
#> 1   2000   0.450         43041.80         7.991207        116782.3
#> 2   2278   0.450         44663.45         7.991207        115160.7
#> 3   2600   0.450         46541.77         7.991207        113282.4
#> 4   2000   0.509         43041.80         7.991207        116782.3
#> 5   2278   0.509         44663.45         7.991207        115160.7
#> 6   2600   0.509         46541.77         7.991207        113282.4
#> 7   2000   0.600         43041.80         7.991207        116782.3
#> 8   2278   0.600         44663.45         7.991207        115160.7
#> 9   2600   0.600         46541.77         7.991207        113282.4
#>   cost_Combination qaly_Combination nmb_Combination     optimal
#> 1         49044.41         9.051110        131977.8 Combination
#> 2         50846.99         9.051110        130175.2 Combination
#> 3         52934.87         9.051110        128087.3 Combination
#> 4         48818.26         8.937389        129929.5 Combination
#> 5         50601.65         8.937389        128146.1 Combination
#> 6         52667.31         8.937389        126080.5 Combination
#> 7         48461.61         8.761999        126778.4 Combination
#> 8         50215.30         8.761999        125024.7 Combination
#> 9         52246.56         8.761999        122993.4 Combination
```
