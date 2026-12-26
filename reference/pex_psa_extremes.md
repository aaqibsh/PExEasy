# Inputs behind the most extreme PSA results

Which inputs drive the PSA's most extreme results (item 124): the
samples with the highest (or lowest) incremental net monetary benefit,
cost or QALYs of a strategy against the comparator, a share of them such
as the top 10%, are compared with all the samples, input by input. An
input whose values in those samples sit far from its values in all of
them is one the extreme results depend on.

## Usage

``` r
pex_psa_extremes(
  psa,
  outcome = c("inmb", "inc_cost", "inc_qaly"),
  intervention = NULL,
  comparator = NULL,
  wtp = NULL,
  share = 0.1,
  side = c("upper", "lower")
)
```

## Arguments

- psa:

  The result of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- outcome:

  `"inmb"` (incremental net monetary benefit at `wtp`), `"inc_cost"` or
  `"inc_qaly"`.

- intervention, comparator:

  The strategies compared: the model's comparator and the first other
  strategy by default.

- wtp:

  The threshold of the net benefit, the model's by default.

- share:

  The share of the samples that are extreme, between 0 and 0.5.

- side:

  `"upper"` for the highest results, `"lower"` for the lowest.

## Value

A data frame with a row per input that varies in the PSA, the most
different first: `parameter`, `mean_all` and `mean_extreme` (its mean
over all the samples and over the extreme ones), `difference` (their
difference in standard deviations of all the samples) and
`share_above_median` (the share of the extreme samples where it is above
its median over all of them, 0.5 when it does not matter), with the
attributes `n_extreme` and `cutoff` (the outcome's value that bounds the
extreme samples).
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
differences.

## See also

[`pex_plot_psa_scatter()`](https://pexeasy.ipen.page/reference/pex_psa_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
ex <- pex_psa_extremes(psa, share = 0.1)
head(ex)
#>   parameter     mean_all mean_extreme difference share_above_median
#> 1   rr_comb    0.5134573 4.111258e-01 -1.1788004         0.06666667
#> 2   c_med_C 9600.4211272 1.970775e+04  0.9664973         0.80000000
#> 3   c_med_A 2803.7620543 1.046465e+03 -0.6603687         0.20000000
#> 4      n_AD   16.8042129 1.812125e+01  0.3096476         0.63333333
#> 5      n_BB  729.0005227 7.358352e+02  0.2498682         0.66666667
#> 6   c_med_B 3145.1526403 2.564854e+03 -0.1806803         0.46666667
plot(ex)
```
