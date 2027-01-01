# PSA of a system dynamics model

Draws the parameters with a distribution (`dist` and `se` of the
parameters table: normal, gamma or lognormal with that mean and standard
error, beta by its method of moments), each row drawn on its own, runs
every strategy with each sample and returns the costs and effects, as
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) does, for
CEACs and the value of information.

## Usage

``` r
pex_sd_psa(model, n_samples = 500, wtp = 20000, seed = 1)
```

## Arguments

- model:

  A model from
  [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md).

- n_samples:

  The number of samples.

- wtp:

  The willingness to pay per unit of effect, for the net benefit.

- seed:

  The seed of the random numbers (the session's are left as they were).

## Value

The PSA, as
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) returns
it.

## See also

[`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md),
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)

## Examples

``` r
# \donttest{
psa <- pex_sd_psa(pex_sd_example("waiting_list"), n_samples = 100)
# }
```
