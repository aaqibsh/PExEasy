# Which inputs drive the uncertainty

Regresses each sample's result of a probabilistic analysis on the
sampled parameters (D294): the incremental net monetary benefit of a
strategy against the comparator (or its incremental cost or QALYs). It
gives each parameter's standardized coefficient (the change in the
result, in its standard deviations, for one standard deviation of the
parameter), the share of the result's variance it explains alone (its
squared correlation), and the share lost when it is left out of the
regression (its partial R squared), which accounts for correlated
parameters.

## Usage

``` r
pex_psa_drivers(
  psa,
  strategy = NULL,
  comparator = NULL,
  outcome = c("inmb", "cost", "qaly"),
  wtp = NULL,
  calculations = NULL
)
```

## Arguments

- psa:

  The result of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- strategy, comparator:

  The strategies; by default the model's comparator and the first other
  strategy.

- outcome:

  `"inmb"`, `"cost"` or `"qaly"` (incremental).

- wtp:

  The willingness to pay of the INMB; by default the model's.

- calculations:

  Names of calculations that do not change over the cycles, regressed on
  beside the parameters, their values computed from each sample's
  parameters (item 173).

## Value

A data frame with `parameter`, `coefficient` (standardized), `r2_alone`
and `r2_partial`, ordered by the size of the coefficient, with the
attribute `r2`, the share of variance the parameters explain together.

## See also

[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 300)
head(pex_psa_drivers(psa))
#>   parameter  coefficient     r2_alone   r2_partial
#> 1   rr_comb -0.833129461 6.192647e-01 6.545525e-01
#> 2   c_med_A -0.561348260 2.264275e-01 3.004641e-01
#> 3   c_med_C  0.270952491 5.754695e-02 7.216663e-02
#> 4   c_med_B  0.016923386 4.461900e-04 2.804756e-04
#> 5      n_AC  0.014368668 3.952376e-04 1.963161e-04
#> 6      n_AA -0.008931279 4.026079e-05 7.793553e-05
```
