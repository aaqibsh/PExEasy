# Compare the model with its calibration targets

The share of each strategy's cohort in a state at a time, as the model
gives it, next to the model's calibration targets (see
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).
Between two cycle boundaries the share is joined by a straight line, as
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
does. Targets that cannot be used, which
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
reports, are left out.

## Usage

``` r
pex_compare_targets(results)
```

## Arguments

- results:

  The result of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  Markov or partitioned survival model.

## Value

A data frame with a row per target: `strategy`, `state`, `time`, `share`
(the target), `weight` (1 when blank), `n` (the people observed for a
count, else `NA`), `model` (the model's share) and `difference` (the
model's share minus the target). Without counts, the weighted sum of
squared differences that
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
minimizes is `sum(weight * difference^2)`.

## See also

[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md),
[`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)

## Examples

``` r
cmp <- pex_compare_targets(pex_run(pex_example("thr")))
cmp
#>   strategy       state time  share weight  n        model    difference
#> 1 Standard RevisionTHR   19 0.0025      1 NA 0.0021952295 -0.0003047705
#> 2      NP1 RevisionTHR   19 0.0008      1 NA 0.0005836624 -0.0002163376
sum(cmp$weight * cmp$difference^2)
#> [1] 1.39687e-07
```
