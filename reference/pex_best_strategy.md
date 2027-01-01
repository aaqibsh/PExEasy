# The best strategy under constraints

The strategy with the highest net monetary benefit at a threshold among
those that meet constraints beside it (item 182): a cost of at most
`max_cost` (a budget per person) and QALYs of at least `min_qaly` (a
minimum effect), in the base case and in each sample of a PSA.

## Usage

``` r
pex_best_strategy(x, wtp = NULL, max_cost = Inf, min_qaly = -Inf)
```

## Arguments

- x:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), or a
  PSA from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- wtp:

  The threshold; by default the model's.

- max_cost:

  The highest cost per person allowed.

- min_qaly:

  The fewest QALYs per person allowed.

## Value

A data frame with a row per strategy: `cost`, `qaly`, `nmb`, whether it
is `allowed` and whether it is `best` (base case); for a PSA, the share
of samples in which it is allowed and in which it is the best allowed
(`share_allowed`, `share_best`), and the share with no strategy allowed
as the attribute `none`.

## See also

[`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md)

## Examples

``` r
res <- pex_run(pex_example("hiv"))
pex_best_strategy(res, wtp = 20000, max_cost = 50000)
#>      strategy     cost     qaly      nmb allowed  best
#> 1 Monotherapy 44663.45 7.991207 115160.7    TRUE  TRUE
#> 2 Combination 50601.65 8.937389 128146.1   FALSE FALSE
```
