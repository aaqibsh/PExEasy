# The EVPPI over a range of thresholds

Estimates the EVPPI of each parameter or group with
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) at
each willingness-to-pay threshold of `wtp` (D246), so that its value at
a threshold is the one
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) gives
there. The value of learning a parameter is highest where the decision
is most uncertain, near the thresholds at which the optimal strategy
changes, and it can rank the parameters differently at different
thresholds.

## Usage

``` r
pex_evppi_curve(
  psa,
  wtp = NULL,
  parameters = NULL,
  population = 1,
  seed = psa$seed,
  se = FALSE
)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- wtp:

  The thresholds, two or more of at least 0; by default 11 from 0 to
  three times the model's threshold.

- parameters:

  Names of the parameters, one EVPPI each; or a list whose elements are
  a parameter's name or the names of a group of parameters, labelled by
  the list's names (an unnamed group by its parameters joined with " +
  "). By default every parameter with a distribution, then every usable
  group of the model's `parameter_groups` that the PSA has enough
  samples for.

- population:

  Number of people the decision affects, usually from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md);
  the default 1 gives values per person.

- seed:

  Random seed of the draws of the standard errors; by default the PSA's.
  `NULL` continues the session's random numbers.

- se:

  Whether to estimate the standard error of each EVPPI: `TRUE` or
  `FALSE`.

## Value

A data frame of class `pex_evppi_curve` with a row per threshold and
parameter (or group): `wtp`, `parameter`, `description`, `n_parameters`,
`evppi` and, with `se = TRUE`, `se`, as
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) gives
them, with attributes `evpi` (the EVPI at each threshold, as
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) gives
it) and `population`.

## Details

Each threshold fits the regressions again: with many parameters, groups
of five or more (fitted by Gaussian process regression) and many
thresholds it can take minutes; give the parameters of interest in
`parameters`.

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_plot_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
curve <- pex_evppi_curve(psa, wtp = seq(0, 15000, 2500),
                         parameters = c("rr_comb", "c_med_A", "c_med_C"))
head(curve)
#>    wtp parameter
#> 1    0   c_med_C
#> 2    0   rr_comb
#> 3    0   c_med_A
#> 4 2500   c_med_C
#> 5 2500   rr_comb
#> 6 2500   c_med_A
#>                                                                     description
#> 1                 Medical and community costs in state C per year (6948 + 2059)
#> 2 Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#> 3                 Medical and community costs in state A per year (1701 + 1055)
#> 4                 Medical and community costs in state C per year (6948 + 2059)
#> 5 Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#> 6                 Medical and community costs in state A per year (1701 + 1055)
#>   n_parameters     evppi
#> 1            1  7.947085
#> 2            1  0.000000
#> 3            1  0.000000
#> 4            1 50.285684
#> 5            1  0.000000
#> 6            1  0.000000
pex_plot_evppi_curve(curve)
```
