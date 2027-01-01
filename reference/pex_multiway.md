# Multi-way sensitivity analysis

Runs the model at every combination of a few values of several
parameters, every other input at its base-case value, and finds the
strategy with the highest net monetary benefit at each combination: how
the decision depends on three or more parameters together.
[`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) maps
two parameters on a fine grid; this function covers more parameters on a
coarser one.

## Usage

``` r
pex_multiway(
  model,
  parameters,
  ranges = NULL,
  n = 5L,
  wtp = NULL,
  progress = NULL
)
```

## Arguments

- model:

  A `pex_model`.

- parameters:

  Names of two or more parameters.

- ranges:

  Optional list of the lowest and highest values of some of the
  parameters, named by them; the others take their DSA low and high
  values.

- n:

  Number of values of each parameter, from 2 to 21: one number for all,
  or one for each parameter.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- progress:

  Optional function called after each chunk of runs with the number of
  runs done and the total.

## Value

An object of class `pex_multiway`: a list with the `model`, the
`parameters`, their `values` (a list named by them), `wtp`, `grid` (a
data frame with a column for each parameter, the first varying fastest,
and `optimal`, the strategy with the highest net benefit), `cost` and
`qaly` (matrices of combinations x strategies) and `base` (a list with
the parameters' base-case `values` and the `optimal` strategy there).
[`print()`](https://rdrr.io/r/base/print.html) gives the share of the
combinations in which each strategy is optimal;
[`pex_plot_multiway()`](https://pexeasy.ipen.page/reference/pex_plot_multiway.md)
draws them.

## Details

The model is run at the combinations of `n` evenly spaced values of each
parameter (at most 100,000 combinations), together as vectors in chunks
of 5,000 runs, and at the base case. Ties go to the strategy listed
first, as in the PSA. In a patient-level simulation, each combination is
a run with the same patients and random numbers as the base case, so
give a slow simulation few values.

## See also

[`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md),
[`pex_plot_multiway()`](https://pexeasy.ipen.page/reference/pex_plot_multiway.md)

## Examples

``` r
mw <- pex_multiway(pex_example("hiv"), c("rr_comb", "c_lami", "c_med_A"),
                   ranges = list(c_lami = c(0, 10000)), n = 5)
mw
#> Multi-way analysis of 3 parameters
#>   rr_comb: 5 values from 0.364951 to 0.709905
#>   c_lami: 5 values from 0 to 10,000
#>   c_med_A: 5 values from 69.7759 to 10,166.6
#> Optimal strategy at GBP 20,000 per QALY: Monotherapy in 29%, Combination in 71% of the 125 combinations; Combination at the base case.
pex_plot_multiway(mw)
```
