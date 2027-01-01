# Run the subgroups of a model and pool them

Runs the base case and each subgroup of a model (see the `subgroups`
argument of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) and
[`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md))
as a model of its own, so that a subgroup's results are exactly those of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) on the
model with the subgroup's values. The population's results are the
subgroups' costs, QALYs and life years per person, averaged with the
subgroups' weights: when the outcomes are not linear in the
characteristics that differ between subgroups, such as age, they differ
from the results of the base case run at average characteristics (Zaric
2003). A subgroup with a time horizon of its own counts its costs, QALYs
and life years over that horizon. A simulation runs each subgroup with
the model's seed.

## Usage

``` r
pex_run_subgroups(model)
```

## Arguments

- model:

  A `pex_model` with subgroups.

## Value

An object of class `pex_subgroups`: a list with the `model`, `runs`, a
data frame with `subgroup` (`"Base case"` first, then the subgroups,
then `"Population"`), `weight` (the subgroup's share of the population;
NA for the base case and 1 for the population), `strategy` and the
discounted `cost`, `qaly` and `ly` per person, and `checks`, the
warnings of each subgroup's run that the base case does not have (with
the `subgroup`, `section`, `item` and `message`; warnings about
parameter distributions, DSA ranges and the calibration are left out).
Use
[`pex_compare_subgroups()`](https://pexeasy.ipen.page/reference/pex_compare_subgroups.md)
for incremental results.

## References

Zaric GS (2003). The impact of ignoring population heterogeneity when
Markov models are used in cost-effectiveness analysis. *Medical Decision
Making* 23(5):379-396.
[doi:10.1177/0272989X03256883](https://doi.org/10.1177/0272989X03256883)

## See also

[`pex_plot_subgroups()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
m <- pex_set_subgroups(pex_example("thr"),
                       data.frame(age_init = c(50, 70), sex = c(0, 1)),
                       names = c("Women 50", "Men 70"), weights = c(2, 1))
sg <- pex_run_subgroups(m)
sg
#> Subgroup analysis: 2 subgroups, weighted by their shares of the population
#> Compared with Standard (threshold GBP 20,000 per QALY)
#> 
#> NP1
#>  Subgroup   Share Inc. cost Inc. QALYs ICER  INMB 
#>  Base case        98        0.045      2,199 792  
#>  Women 50   66.7% 20        0.113      173   2,238
#>  Men 70     33.3% 115       0.023      5,002 346  
#>  Population 100%  52        0.083      621   1,607
pex_compare_subgroups(sg)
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
