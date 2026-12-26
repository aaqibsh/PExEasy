# Two versions' results side by side

Runs two versions of a model, or takes their results, and puts each
strategy's discounted costs, QALYs and net monetary benefit side by side
with the change (D307), beside
[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
which lists what changed in the inputs. The app keeps versions under
names for this.

## Usage

``` r
pex_compare_versions(old, new, labels = c("Before", "After"), wtp = NULL)
```

## Arguments

- old, new:

  Two models, or their results from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- labels:

  The versions' names.

- wtp:

  The willingness to pay of the net benefit; by default the new
  version's.

## Value

A data frame with a row per strategy of either version: for each of
`cost`, `qaly` and `nmb`, its value in each version (columns named with
`labels`) and the change, with the attribute `wtp`.

## See also

[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)

## Examples

``` r
a <- pex_example("hiv")
b <- a
b$settings$discount_cost <- 0.05
pex_compare_versions(a, b, c("3.5%", "5%"))
#> Warning: pex_run(): these names are not part of a PExEasy model and are ignored: setting 'discount_cost'. Check their spelling (see ?pex_model).
#>      strategy cost_3.5%  cost_5% cost_change qaly_3.5%  qaly_5% qaly_change
#> 1 Monotherapy  44663.45 44663.45           0  7.991207 7.991207           0
#> 2 Combination  50601.65 50601.65           0  8.937389 8.937389           0
#>   nmb_3.5%   nmb_5% nmb_change
#> 1 115160.7 115160.7          0
#> 2 128146.1 128146.1          0
```
