# Compare strategies in every subgroup and in the population

Compares strategies with a comparator in the base case, in every
subgroup and in the population of a
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
result, as
[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
does. The population's ICER is that of its mean costs and QALYs, not an
average of the subgroups' ICERs.

## Usage

``` r
pex_compare_subgroups(x, intervention = NULL, comparator = NULL, wtp = NULL)
```

## Arguments

- x:

  A `pex_subgroups` object from
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md).

- intervention:

  Strategies to compare with the comparator; by default all the others.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

## Value

A data frame with one row per strategy and subgroup, in the order of the
runs: `subgroup`, `weight`, `strategy`, `comparator`, `inc_cost`,
`inc_qaly`, `icer`, `inmb`, `quadrant` and `cost_effective`.

## See also

[`pex_plot_subgroups()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
m <- pex_set_subgroups(pex_example("thr"),
                       data.frame(age_init = c(50, 70), sex = c(0, 1)),
                       names = c("Women 50", "Men 70"), weights = c(2, 1))
pex_compare_subgroups(pex_run_subgroups(m), wtp = 20000)
#>     subgroup    weight strategy comparator  inc_cost   inc_qaly      icer
#> 1  Base case        NA      NP1   Standard  97.87858 0.04451095 2198.9773
#> 2   Women 50 0.6666667      NP1   Standard  19.54919 0.11286533  173.2081
#> 3     Men 70 0.3333333      NP1   Standard 115.43684 0.02307958 5001.6871
#> 4 Population 1.0000000      NP1   Standard  51.51174 0.08293675  621.0967
#>        inmb                    quadrant cost_effective
#> 1  792.3405 more costly, more effective           TRUE
#> 2 2237.7574 more costly, more effective           TRUE
#> 3  346.1548 more costly, more effective           TRUE
#> 4 1607.2232 more costly, more effective           TRUE
```
