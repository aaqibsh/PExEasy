# Plot the calibration targets over the model's shares

Draws a panel for each state with targets: the share of each strategy's
cohort in the state over time, and its targets as points. For the
results of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), the base
case and the model's calibration targets that can be used; for a
calibration, the shares at the calibrated values (solid lines) and at
the start of the best search (dashed), and its targets.

## Usage

``` r
pex_plot_calibration(x)
```

## Arguments

- x:

  The result of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  model with calibration targets, or of
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md).

## Value

The targets drawn, invisibly, with the model's shares (`model`, or
`start` and `calibrated` for a calibration).

## See also

[`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md),
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)

## Examples

``` r
pex_plot_calibration(pex_run(pex_example("thr")))
```
