# Add scenarios of other discount rates

Adds to a model one scenario per rate, in which costs and health effects
are both discounted at that rate. The default rates, 1.5% and 0%, are
the scenarios HTA bodies often ask for: 1.5% for effects that last a
long time (NICE), and no discounting, which shows how much discounting
changes the results.

## Usage

``` r
pex_add_discount_scenarios(model, rates = c(0.015, 0))
```

## Arguments

- model:

  A `pex_model` other than a decision tree, which has no time.

- rates:

  Annual discount rates, each at least 0 and below 1 (0.015 for 1.5%).

## Value

The model with the scenarios added.

## Details

A scenario is named "Discounting at 1.5%" ("No discounting" at 0%), and
it replaces a scenario of the same name, so that adding the scenarios
again changes nothing. As in every scenario that changes a discount
rate, the rate holds for the whole time horizon: rates of the base case
that change after some years are left out (D261). A rate that the model
already uses for both costs and effects is left out, as its scenario
would be the base case.

## See also

[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
and the `scenarios` argument of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) for
other scenarios.

## Examples

``` r
m <- pex_add_discount_scenarios(pex_example("thr"))
m$scenarios
#>                scenario            input value
#> 1                   Men              sex     1
#> 2 Time horizon 20 years     time_horizon    20
#> 3   Discount rates 3.5%   discount_costs 0.035
#> 4   Discount rates 3.5% discount_effects 0.035
#> 5   Discounting at 1.5%   discount_costs 0.015
#> 6   Discounting at 1.5% discount_effects 0.015
#> 7        No discounting   discount_costs     0
#> 8        No discounting discount_effects     0
```
