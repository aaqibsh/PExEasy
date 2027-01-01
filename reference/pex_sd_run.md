# Run a system dynamics model

Solves the model's stocks over its horizon for each strategy, by
Runge-Kutta of order 4 (or Euler) at its time step, and integrates its
outcomes, discounted continuously at its rate and undiscounted.

## Usage

``` r
pex_sd_run(model, strategies = NULL, wtp = 20000, values = NULL)
```

## Arguments

- model:

  A model from
  [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md).

- strategies:

  The strategies to run; by default all of them (or the base case alone
  when the model has none).

- wtp:

  The willingness to pay per unit of effect, for the net benefit.

- values:

  Optional: parameters' values in place of the model's, named.

## Value

A list of class `pex_sd_results`: `trajectory` (a data frame of
`strategy`, `time`, `name`, `level` and `value`, for each stock, flow
and variable at each time step), `summary` (each strategy's discounted
and undiscounted costs and effects, with
[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)'s
columns and the net benefit when the model has costs and effects) and
`warnings`.

## See also

[`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md),
[`pex_sd_psa()`](https://pexeasy.ipen.page/reference/pex_sd_psa.md)

## Examples

``` r
r <- pex_sd_run(pex_sd_example("waiting_list"))
plot(r, "waiting")
```
