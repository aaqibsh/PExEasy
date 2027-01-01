# Outcomes counted in their own units

Each strategy's total of each outcome that a model counts in its own
units (`natural_outcomes` of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), such
as strokes or cases detected, with the cost of each one avoided or
gained: the incremental analysis of
[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md) with the
outcome as the effect, its total for an outcome that is better when
there are more, and its total with the sign changed for one that is
better when there are fewer. From a probabilistic analysis, each
strategy's mean total with its 95% interval.

## Usage

``` r
pex_outcomes(x, comparator = NULL)
```

## Arguments

- x:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) or a
  `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- comparator:

  Name of the strategy the differences are from; by default the model's
  comparator.

## Value

A data frame with a row for each outcome and strategy: `outcome`,
`strategy` and `better`, then

- from a base case: `value` (the total as the outcome counts it),
  `value_undisc` (without discounting), `difference` (from the
  comparator), and from the incremental analysis `status`,
  `compared_to`, `inc_cost`, `inc_effect` (the number avoided, or
  gained, compared with the strategy before it on the frontier) and
  `icer` (the cost of each one avoided or gained);

- from a probabilistic analysis: `mean`, `lower` and `upper` (the 2.5%
  and 97.5% quantiles over the samples) of the total, and `difference`,
  `difference_lower` and `difference_upper` of its difference from the
  comparator.

## Details

A decision tree counts each outcome once at each node, weighted by the
share of the cohort that reaches it. A model with cycles counts an
outcome as it counts costs: in each state per cycle or per year
(`unit`), on entering a state and at the start, discounted at the
effects' rate when its `discount` is `TRUE`. A simulation compares its
outcomes of kind `"other"` whose column `better` (of the `outcomes`
section) is `"fewer"` or `"more"`, as the simulation counts them, in its
base case and in each PSA sample (L34).
[`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
and
[`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
give the one-way and scenario analyses of an outcome's difference and of
the cost of each one avoided or gained, for every model type.

## See also

[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md),
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
res <- pex_run(pex_example("tegaderm_tree"))
pex_outcomes(res)
#>   outcome strategy better     value value_undisc difference    status
#> 1   crbsi Standard  fewer 0.0148000    0.0148000  0.0000000 dominated
#> 2   crbsi Tegaderm  fewer 0.0059496    0.0059496 -0.0088504 reference
#> 3     lsi Standard  fewer 0.0014000    0.0014000  0.0000000 dominated
#> 4     lsi Tegaderm  fewer 0.0005628    0.0005628 -0.0008372 reference
#>   compared_to inc_cost inc_effect icer
#> 1        <NA>       NA         NA   NA
#> 2        <NA>       NA         NA   NA
#> 3        <NA>       NA         NA   NA
#> 4        <NA>       NA         NA   NA
```
