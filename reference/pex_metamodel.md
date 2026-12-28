# Net benefit as a function of one or two inputs, from the PSA

Fits the PSA's net monetary benefit of each strategy against one or two
inputs with the regressions of
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) (item
174): the expected net benefit given the inputs, the others averaged
over their uncertainty, as a one-way or two-way sensitivity analysis
drawn from the PSA without running the model again (a metamodel). With
one input, [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
draws each strategy's curve; with two, each sample at its two values,
colored by the strategy the metamodel finds best there.

## Usage

``` r
pex_metamodel(psa, parameters, wtp = NULL)

# S3 method for class 'pex_metamodel'
plot(x, ...)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- parameters:

  One or two parameters (or calculations that do not change over the
  cycles).

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- x:

  A result of `pex_metamodel()`.

- ...:

  Not used.

## Value

A data frame of class `pex_metamodel` with a row per sample: the inputs,
then each strategy's expected net benefit given them, and `best`, the
strategy with the highest; attributes `parameters`, `strategies` and
`wtp`.

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
mm <- pex_metamodel(psa, "rr_comb", wtp = 6300)
plot(mm)
```
