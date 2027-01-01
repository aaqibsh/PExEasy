# Plot the calibration targets over the model's shares

Draws a panel for each state with targets: the share of each strategy's
cohort in the state over time, and its targets as points. For the
results of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), the base
case and the model's calibration targets that can be used; for a
calibration, the shares at the calibrated values (solid lines) and at
the start of the best search (dashed), and its targets. A Bayesian
calibration (`method = "SIR"`) also draws the 95% posterior predictive
interval of the model's share at each target: the 2.5% and 97.5%
percentiles of the share over the posterior samples.

## Usage

``` r
pex_plot_calibration(x, show = "targets")
```

## Arguments

- x:

  The result of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  model with calibration targets, or of
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md).

- show:

  `"targets"` (the default), for a Bayesian calibration `"parameters"`,
  or for an MCMC calibration `"trace"` or `"autocorrelation"`.

## Value

The targets drawn, invisibly, with the model's shares (`model`, or
`start` and `calibrated` for a calibration); for `show = "parameters"`,
each parameter's prior and posterior mean and percentiles.

## Details

With `show = "parameters"`, a Bayesian calibration draws a panel for
each calibrated parameter instead: the densities of its prior samples
(gray) and of its posterior samples (colored), with the posterior mean,
the calibrated value, as a vertical line.

With `show = "trace"` or `show = "autocorrelation"`, a calibration by
`method = "MCMC"` draws its convergence diagnostics (item 180): each
parameter's chains over the steps after the burn-in, which should
overlap and wander over the same range, with each parameter's R-hat, or
the autocorrelation of each parameter's states at lags up to 50,
averaged over the chains, which should fall towards 0.

## See also

[`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md),
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)

## Examples

``` r
pex_plot_calibration(pex_run(pex_example("thr")))
```
