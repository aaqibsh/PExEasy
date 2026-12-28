# Expected value of individualized care

The value of choosing each subgroup's best strategy instead of the one
best for everyone (item 127; Basu and Meltzer 2007): the weighted mean
over the subgroups of their best net benefit, less the best weighted
mean net benefit of one strategy for all. With a PSA of every subgroup
([`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)),
the net benefits are the samples' means, and the value of individualized
care with perfect information on the parameters is given too: the mean
over the samples of the subgroups' best net benefits, less the same best
mean.

## Usage

``` r
pex_evic(x, wtp = NULL)
```

## Arguments

- x:

  The result of
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  or
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md).

- wtp:

  The willingness-to-pay threshold; the model's by default.

## Value

A list of class `pex_evic`: `evic` (per person), `evic_perfect` (with a
PSA, the value with perfect information too, else `NA`), `subgroups`
(each subgroup's `weight`, `best` strategy and the net benefit of its
best strategy and of the strategy best for all) and `best_for_all`.

## See also

[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)

## Examples

``` r
pex_evic(pex_run_subgroups(pex_example("lines_psm")))
#> Expected value of individualized care at a threshold of 1e+05 per QALY
#> Per person: 0 
#> Best for everyone: Strategy 1 
#>  Subgroup  Weight Best       Its net benefit With the best for all
#>  Patient 1 0.333  Strategy 1 -191,245        -191,245             
#>  Patient 2 0.333  Strategy 1 -181,136        -181,136             
#>  Patient 3 0.333  Strategy 1 -189,598        -189,598             
```
