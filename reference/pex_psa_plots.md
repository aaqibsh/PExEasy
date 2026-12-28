# More plots of the probabilistic and one-way analyses

`pex_plot_psa_distribution()` draws how an outcome is spread over the
samples of a probabilistic sensitivity analysis (PSA): a histogram of
the incremental net monetary benefit (INMB), cost or QALYs of one
strategy against another, with the share of samples above 0, or the
density of each strategy's cost or QALYs. `pex_plot_psa_scatter()` draws
one sampled input against an incremental outcome, with a smoothed line
and Spearman's rank correlation, to show which inputs drive the results.
`pex_plot_net_benefit()` draws each strategy's expected net monetary
benefit across willingness-to-pay thresholds, from a PSA (its means) or
from a base case; the strategy with the highest line is the optimal one.
`pex_plot_spider()` draws a spider diagram from
[`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md): the
INMB of one strategy against another as each parameter moves over its
range, all parameters on one axis of change from their base case values.

## Usage

``` r
pex_plot_psa_distribution(
  psa,
  outcome = c("inmb", "inc_cost", "inc_qaly", "cost", "qaly"),
  intervention = NULL,
  comparator = NULL,
  wtp = NULL
)

pex_plot_psa_scatter(
  psa,
  parameter,
  outcome = c("inmb", "inc_cost", "inc_qaly"),
  intervention = NULL,
  comparator = NULL,
  wtp = NULL
)

pex_plot_net_benefit(x, wtp = NULL, range = NULL)

pex_plot_spider(oneway, intervention = NULL, comparator = NULL)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- outcome:

  For `pex_plot_psa_distribution()`: `"inmb"` (the default),
  `"inc_cost"` or `"inc_qaly"` of `intervention` against `comparator`,
  or `"cost"` or `"qaly"` of every strategy. For
  `pex_plot_psa_scatter()`: `"inmb"`, `"inc_cost"` or `"inc_qaly"`.

- intervention, comparator:

  The strategies compared: by default the model's comparator and the
  first other strategy.

- wtp:

  The willingness to pay per QALY for the INMB, and for
  `pex_plot_net_benefit()` the threshold marked on the plot; the model's
  by default.

- parameter:

  A sampled input of the PSA (a column of `psa$params`).

- x:

  A `pex_psa` object or a `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- range:

  For `pex_plot_net_benefit()`, the lowest and highest willingness to
  pay drawn; from 0 to twice `wtp` by default.

- oneway:

  A `pex_oneway` object from
  [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md).

## Value

The plotted data, invisibly.

## Examples

``` r
m <- pex_example("hiv")
psa <- pex_run_psa(m, n_sim = 200)
pex_plot_psa_distribution(psa)

pex_plot_psa_distribution(psa, "cost")

pex_plot_psa_scatter(psa, "rr_comb")

pex_plot_net_benefit(psa)

ow <- pex_oneway(m, parameters = c("rr_comb", "c_med_A", "c_med_C"), n = 11)
pex_plot_spider(ow)
```
