# Convergence of a probabilistic sensitivity analysis

Shows whether a PSA has enough samples. PSA results are averages over
random samples, so they carry Monte Carlo error, which shrinks as more
samples are drawn. For each strategy other than the comparator, this
gives the mean incremental net monetary benefit (INMB) of the first 1,
2, ..., n samples with its 95% Monte Carlo interval: the mean plus or
minus 1.96 times the standard deviation of those samples divided by the
square root of their number (for antithetic samples, whose two of a pair
are not independent, the standard deviation of the pairs' means divided
by the square root of the number of pairs; for Latin hypercube and Sobol
samples the interval is wider than their true precision, so it errs on
the side of more samples). When the mean no longer drifts and the
interval is narrow compared with it (or clearly on one side of 0), more
samples would not change the conclusion. The interval describes the
precision of the mean only, not the uncertainty in the parameters, which
the cost-effectiveness plane and the acceptability curves show.

## Usage

``` r
pex_convergence(psa, wtp = NULL, comparator = NULL)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- comparator:

  Strategy the others are compared with; defaults to the model's
  comparator.

## Value

A data frame with one row per number of samples `n` and strategy other
than the comparator: `strategy`, `inmb` (the mean INMB of the first `n`
samples), `lower` and `upper` (its 95% Monte Carlo interval, `NA` for
one sample), with attributes `wtp`, `comparator` and `strategies` (all
strategies, in order). With one strategy it has no rows.

## Details

The INMB is used rather than the ICER: it is an average, so its Monte
Carlo error is known, whereas an ICER jumps when the mean incremental
QALYs come near 0.

## See also

[`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
conv <- pex_convergence(psa)
conv[c(100, 500, 1000), ]
#>         n    strategy     inmb    lower    upper
#> 100   100 Combination 13098.34 12338.66 13858.03
#> 500   500 Combination 12572.97 12237.46 12908.47
#> 1000 1000 Combination 12837.62 12595.99 13079.25
pex_plot_convergence(conv, currency = "GBP")
```
