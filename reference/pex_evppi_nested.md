# EVPPI by nested Monte Carlo simulation

The expected value of partial perfect information of a parameter or
group of parameters by two nested loops (item 127), the reference
against which the regression estimates of
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) are
judged: each of `n_outer` draws of the parameters fixes them, and
`n_inner` draws of the other parameters give the net benefit each
strategy would then have on average; the EVPPI is the mean over the
outer draws of the best of these, less the best overall mean. It runs
the model `n_outer * n_inner` times, so it suits cohort models of
moderate size; a few inner draws bias it upwards.

## Usage

``` r
pex_evppi_nested(
  model,
  parameters,
  n_outer = 100L,
  n_inner = 1000L,
  wtp = NULL,
  seed = 12345L,
  scenario = NULL,
  progress = NULL
)
```

## Arguments

- model:

  A cohort `pex_model`.

- parameters:

  The names of the parameters (one group).

- n_outer, n_inner:

  The numbers of outer and inner draws.

- wtp:

  The willingness-to-pay threshold; the model's by default.

- seed:

  The random seed; the session's random numbers are restored afterwards.

- scenario:

  Optional name of a scenario of the model to run.

- progress:

  Optional function of the outer draws done and their number.

## Value

A data frame with `parameter` (the names joined by `" + "`), `evppi`,
`se` (the Monte Carlo standard error over the outer draws, of each
draw's gain over the strategy best on average), `n_outer` and `n_inner`,
with the attribute `wtp`.

## Details

The other parameters are drawn as the PSA draws them, independently of
the chosen ones: the chosen parameters cannot be correlated with others,
share a Dirichlet group or a set of samples with them, or be in a
constraint with them.

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)

## Examples

``` r
pex_evppi_nested(pex_example("hiv"), "rr_comb", n_outer = 20, n_inner = 100)
#>   parameter evppi se n_outer n_inner
#> 1   rr_comb     0  0      20     100
```
