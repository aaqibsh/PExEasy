# A PSA made elsewhere

Makes a probabilistic sensitivity analysis (PSA) from its samples, made
in a spreadsheet, in TreeAge or with another R package: each sample's
costs and effects of each strategy and, for the value of information of
parameters, each sample's values of the parameters. The result is a
`pex_psa`, as
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
gives, so that
[`summary()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
[`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md),
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) (and
with it
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)),
[`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
and
[`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
take it, as the web tools SAVI and BCEAweb take a PSA's samples (Tuffaha
et al. 2021).

## Usage

``` r
pex_psa(
  cost,
  effect,
  parameters = NULL,
  strategies = NULL,
  wtp = 20000,
  comparator = NA,
  currency = "GBP",
  seed = 12345L
)
```

## Arguments

- cost:

  The costs: a data frame or matrix of numbers with a row per sample and
  a column per strategy.

- effect:

  The effects, usually QALYs, as `cost`: the same samples and
  strategies, in the same order.

- parameters:

  `NULL`, or the values of the parameters: a data frame or matrix of
  numbers with a row per sample (the samples of `cost`, in the same
  order) and a column per parameter, named by the parameter.

- strategies:

  The names of the strategies, one per column of `cost`; by default the
  column names of `cost` (or of `effect`).

- wtp:

  Willingness-to-pay threshold per QALY, the default of the functions
  that analyze the PSA, as a model's setting.

- comparator:

  The strategy the others are compared with, or `NA` for the first.

- currency:

  Currency label used when displaying results.

- seed:

  Random seed of the standard errors of
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  of the study's data in
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) (their
  default `seed`), or `NULL` to continue the session's random numbers.
  If the samples were drawn in R, give a seed other than theirs:
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) start
  their draws past one uniform per sample and parameter, and the samples
  may have taken more (two per draw of
  [`stats::rnorm()`](https://rdrr.io/r/stats/Normal.html), for one),
  which those draws would then reuse.

## Value

A `pex_psa` object (see
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md))
whose `model` is not a model but a list of what the functions that
analyze a PSA read: `strategies`, `settings` (`wtp`, `comparator` and
`currency`), `parameters` (`name`, `description` and `dist`, `"fixed"`
for a parameter with one value and `"samples"` for the others) and
`parameter_groups` (none). `ly`, the undiscounted results and
`costs_by_year` are `NULL`.

## Details

The columns of `cost` and `effect` are the strategies, taken in order,
as dampack, BCEA and voi take them. A file written by
[`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html) keeps
the row names as a first column unless `row.names = FALSE`: leave that
column out, or it is read as a strategy. The strategies are named by
`strategies`, else by the column names of `cost`, else by those of
`effect`, else "Strategy 1", "Strategy 2" and so on. Without
`strategies`, columns of `cost` and `effect` named differently are
refused, as they may be in different orders: `strategies` takes them in
their order. With `strategies`, a table whose columns are those
strategies in another order is refused.

The effects are called QALYs in the results: the net benefit is the
threshold times the effects less the costs, so with another measure of
effect, such as life years, the threshold is per unit of it. Each column
of `parameters` is a parameter, named as the column is, spaces included.
One that takes the same value in every sample is fixed, so that
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates by default the EVPPI of the others; groups of parameters are
given to
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md).

Such a PSA has no model, so
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
and
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
refuse it, and no life years (its summary gives `NA`), undiscounted
results or costs by year.

## References

Tuffaha H, Rothery C, Kunst N, Jackson C, Strong M, Birch S. A review of
web-based tools for value-of-information analysis. Appl Health Econ
Health Policy. 2021;19(5):645-651.
[doi:10.1007/s40258-021-00662-4](https://doi.org/10.1007/s40258-021-00662-4)

## See also

[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
for the PSA of a model.

## Examples

``` r
# A PSA's costs, effects and parameters, as a spreadsheet would write
# them: here those of a PSA of the HIV example.
psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
files <- tempfile(c("costs", "effects", "parameters"), fileext = ".csv")
utils::write.csv(psa$cost, files[1], row.names = FALSE)
utils::write.csv(psa$qaly, files[2], row.names = FALSE)
utils::write.csv(psa$params, files[3], row.names = FALSE)
made <- pex_psa(utils::read.csv(files[1]), utils::read.csv(files[2]),
                utils::read.csv(files[3]), wtp = 6300)
summary(made)
#> PSA results, mean (95% interval) over 500 samples
#>  Strategy    Cost                       QALYs                 
#>  Monotherapy 46,606 (18,816 to 106,017) 8.006 (7.605 to 8.388)
#>  Combination 52,375 (24,518 to 110,941) 8.926 (8.404 to 9.433)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost               Inc. QALYs             ICER 
#>  Combination 5,769 (1,853 to 10,807) 0.920 (0.556 to 1.224) 6,272
#>  P(cost-effective)
#>  0.524            
#> 
#> Share of samples in each quadrant of the cost-effectiveness plane
#>   Combination: more costly, more effective >99%; dominant <1%; less costly, less effective 0%; dominated 0% 
#> 
#> Probability each strategy is optimal at GBP 6,300 per QALY:
#>   Monotherapy: 0.476
#>   Combination: 0.524 
pex_evppi(made)
#>    parameter description n_parameters      evppi
#> 1    c_med_A                        1 696.397472
#> 2    c_med_C                        1 405.862312
#> 3    rr_comb                        1 322.261005
#> 4       n_CD                        1 101.012620
#> 5       n_AA                        1  98.595294
#> 6       n_AB                        1  71.386327
#> 7    c_med_B                        1  68.354669
#> 8       n_AC                        1  53.044645
#> 9       n_BC                        1  44.328993
#> 10      n_BD                        1  32.353887
#> 11      n_CC                        1   8.256458
#> 12      n_AD                        1   7.733584
#> 13      n_BB                        1   0.000000
```
