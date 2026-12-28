# Part of a PSA, and the values of its outputs

`pex_psa_subset()` keeps some samples of a PSA (item 178): those where
an input or an output meets a condition, such as the samples in which a
relative risk is above 0.6, to analyze the results of that part, or the
first samples, to try a slow analysis (an EVPPI of a large group, an
EVSI) on fewer of them. Every PSA analysis takes the result.
`pex_psa_values()` gives the samples of an output of a strategy, or of
its difference from another, for a plot or
[`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md),
which fits distributions to them.

## Usage

``` r
pex_psa_subset(psa, rows)

pex_psa_values(
  psa,
  outcome = c("cost", "qaly", "ly", "nmb"),
  strategy = NULL,
  comparator = NULL,
  wtp = NULL
)
```

## Arguments

- psa:

  A PSA from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- rows:

  The samples to keep: whole numbers, or `TRUE` and `FALSE` for each
  sample.

- outcome:

  `"cost"`, `"qaly"`, `"ly"` (life years) or `"nmb"` (net monetary
  benefit at `wtp`).

- strategy:

  A strategy of the PSA; by default the first that is not the
  comparator.

- comparator:

  With a comparator, the difference of the strategy's output from the
  comparator's; `NULL` for the strategy's own values.

- wtp:

  The threshold of the net monetary benefit; by default the model's.

## Value

`pex_psa_subset()`: a PSA of the samples kept. `pex_psa_values()`: a
numeric vector, a value per sample.

## See also

[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
[`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
high <- pex_psa_subset(psa, psa$params[, "rr_comb"] > 0.55)
pex_evpi(high, wtp = 6300)
#>    wtp     evpi
#> 1 6300 412.5753
costs <- pex_psa_values(psa, "cost", "Combination")
pex_fit_distribution(costs)
#> Distributions fitted to 500 values; lowest AIC: Lognormal 
#>  Distribution Parameters                        AIC                         
#>  Normal       mean = 52375, sd = 22551          11446.5                     
#>  Lognormal    meanlog = 10.784, sdlog = 0.39898 11287.9                     
#>  Gamma        shape = 6.2332, rate = 0.00011901 11318.5                     
#>  Beta                                           needs values between 0 and 1
#>  KS    Mean  SD   
#>  0.124 52370 22550
#>  0.047 52230 21700
#>  0.075 52370 20980
#>                   
```
