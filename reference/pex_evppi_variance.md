# The value of learning inputs for estimating an output

The expected fall in the variance of an output, such as a strategy's
incremental net benefit or its incremental cost, if some inputs were
known (item 172): the variance of the output's expected value given the
inputs, estimated by the same regressions as
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
(Jackson et al. 2019). Where the EVPPI values information for a
decision, this values it for an estimate, such as the budget impact or
the incremental cost, with no decision involved.

## Usage

``` r
pex_evppi_variance(
  psa,
  outcome = c("inmb", "inc_cost", "inc_qaly", "cost", "qaly"),
  parameters = NULL,
  strategy = NULL,
  wtp = NULL
)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- outcome:

  `"inmb"` (incremental net monetary benefit against the comparator, at
  `wtp`), `"inc_cost"`, `"inc_qaly"`, `"cost"` or `"qaly"` (the
  strategy's own).

- parameters:

  Names of the parameters, one EVPPI each; or a list whose elements are
  a parameter's name or the names of a group of parameters, labelled by
  the list's names (an unnamed group by its parameters joined with " +
  "). By default every parameter with a distribution, then every usable
  group of the model's `parameter_groups` that the PSA has enough
  samples for.

- strategy:

  A strategy; by default the first that is not the comparator.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

## Value

A data frame with `parameter`, `n_parameters`, `variance_reduction` (in
the output's squared units) and `share` (of the output's variance), the
largest first, with attributes `outcome`, `strategy` and `variance`.

## References

Jackson CH, Baio G, Heath A, Strong M, Welton NJ, Wilson ECF. Value of
information analysis in models to inform health policy. Annu Rev Stat
Appl. 2022;9:95-118.

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
pex_evppi_variance(psa, outcome = "inc_cost",
                   parameters = c("rr_comb", "c_med_A", "c_med_C"))
#>   parameter n_parameters variance_reduction      share
#> 1   c_med_A            1         3375907.45 0.64679475
#> 2   c_med_C            1         1837986.18 0.35214230
#> 3   rr_comb            1           78768.44 0.01509135
```
