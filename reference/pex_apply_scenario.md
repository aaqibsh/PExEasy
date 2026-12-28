# Apply a scenario to a PExEasy model

Returns the model with the changes of one of its scenarios (see the
`scenarios` argument of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), for
example to run a DSA or a threshold analysis of that scenario.
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
runs the PSA of a scenario itself, with the warnings of the scenario's
model.

## Usage

``` r
pex_apply_scenario(model, scenario)
```

## Arguments

- model:

  A `pex_model` with scenarios.

- scenario:

  Name of the scenario.

## Value

The changed `pex_model`, without scenarios. Parameters keep their
distribution and DSA range: a new value moves the distribution (its
mean; its median for lognormal and its mode for triangular and PERT
distributions).

## See also

[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)

## Examples

``` r
m <- pex_example("hiv")
m$scenarios
#>                 scenario            input                          value
#> 1  Time horizon 10 years     time_horizon                             10
#> 2 Lamivudine for 3 years               rr ifelse(cycle <= 3, rr_comb, 1)
#> 3 Lamivudine for 3 years         c_lami_t  ifelse(cycle <= 3, c_lami, 0)
#> 4    Discount rates 3.5%   discount_costs                          0.035
#> 5    Discount rates 3.5% discount_effects                          0.035
short <- pex_apply_scenario(m, "Time horizon 10 years")
short$settings$n_cycles
#> [1] 10
```
