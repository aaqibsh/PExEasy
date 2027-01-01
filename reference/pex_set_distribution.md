# Give a parameter a distribution

Sets the distribution of a parameter of a model from
[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md):
its `dist`, `value`, `se`, `min` and `max`, leaving its name,
description, source and one-way range as they are.

## Usage

``` r
pex_set_distribution(model, parameter, distribution)
```

## Arguments

- model:

  A `pex_model`.

- parameter:

  The name of one of its parameters.

- distribution:

  A `pex_distribution` object.

## Value

The model with the parameter's distribution set.

## See also

[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)

## Examples

``` r
m <- pex_set_distribution(pex_example("hiv"), "rr_comb",
                          pex_distribution("lognormal", value = 0.509,
                                           lower = 0.365, upper = 0.71))
m$parameters[m$parameters$name == "rr_comb", ]
#>       name
#> 10 rr_comb
#>                                                                      description
#> 10 Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#>    value      dist        se min max   dsa_low  dsa_high
#> 10 0.509 lognormal 0.1697398  NA  NA 0.3649514 0.7099055
#>                                                                                                                    source
#> 10 Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative
#>    unit confidential
#> 10             FALSE
```
