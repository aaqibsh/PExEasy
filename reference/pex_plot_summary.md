# One-page summary of the cost-effectiveness results

The main results on one page (item 133): the cost-effectiveness plane of
a strategy against the comparator, the acceptability curves, the tornado
of a one-way analysis (the distribution of the incremental net monetary
benefit without one) and the expected value of perfect information, for
a slide or a report.

## Usage

``` r
pex_plot_summary(
  psa,
  dsa = NULL,
  intervention = NULL,
  comparator = NULL,
  wtp_max = NULL
)
```

## Arguments

- psa:

  The result of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- dsa:

  Optional result of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  for the tornado.

- intervention, comparator:

  The strategies compared on the plane and in the tornado: the model's
  comparator and the first other strategy by default.

- wtp_max:

  The highest threshold of the curves; twice the model's threshold by
  default.

## Value

`NULL`, invisibly; called to draw.

## See also

[`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_plot_tornado()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_plot_evpi()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
m <- pex_example("hiv")
pex_plot_summary(pex_run_psa(m, n_sim = 200, seed = 1), pex_run_dsa(m))
```
