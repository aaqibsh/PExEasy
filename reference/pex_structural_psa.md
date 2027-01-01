# Structural uncertainty: scenarios averaged inside the PSA

Treats the base case and scenarios of
[`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
as rival model structures with weights, such as experts' beliefs in each
(D297). Each sample of the result takes its costs, effects and
parameters from one structure, each structure getting its weight's share
of the samples in an order drawn with `seed`, so that the summaries,
acceptability curves and EVPI of the result include the uncertainty
about the structure (the parameter approach of Bojke et al. 2009). The
runs share the parameters' draws, so a sample's structure is all that
its choice changes.

## Usage

``` r
pex_structural_psa(x, weights = NULL, wtp = NULL, seed = 12345L)
```

## Arguments

- x:

  The result of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md).

- weights:

  The structures' weights, named by the runs of `x` (the base case's
  name and the scenarios'); runs left out are not used. They are scaled
  to add up to 1. By default, equal weights for every run.

- wtp:

  The willingness to pay of the value of knowing the structure; by
  default the model's. Several values give one row each.

- seed:

  The seed of the order of the structures among the samples.

## Value

A PSA, as from
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
with the field `structure` (each sample's structure) and the attributes
`structures` (a data frame of `structure` and `weight`) and
`structure_value` (a data frame of `wtp` and `value`, per person).

## Details

The value of knowing which structure is right comes from all the
structures' samples, not only those drawn: the weighted mean of each
structure's largest expected net benefit minus the largest weighted mean
net benefit.

## References

Bojke L, Claxton K, Sculpher M, Palmer S. Characterizing structural
uncertainty in decision analytic models: a review and application of
methods. Value Health. 2009;12(5):739-749.

## See also

[`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md),
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md)

## Examples

``` r
m <- pex_add_discount_scenarios(pex_example("hiv"))
x <- pex_run_psa_scenarios(m, n_sim = 200, seed = 1)
w <- c("Base case" = 0.6, "Time horizon 10 years" = 0.4)
s <- pex_structural_psa(x, w)
attr(s, "structure_value")
#>     wtp        value
#> 1 20000 1.455192e-11
```
