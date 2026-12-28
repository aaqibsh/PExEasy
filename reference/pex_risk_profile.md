# Risk profiles of a decision tree

Each strategy's risk profile (item 132): the chance of each payoff at
the tree's end nodes, from each path's probability, with the payoffs
sorted, their cumulative chance and the chance that the payoff is above
or below each value. The plot draws the cumulative profiles, one step
line per strategy.

## Usage

``` r
pex_risk_profile(model, outcome = "qaly")
```

## Arguments

- model:

  A decision tree `pex_model`.

- outcome:

  The payoff: `"cost"`, `"qaly"` (the default), `"ly"`, a cost category
  or an outcome counted in its own units.

## Value

A data frame of class `pex_risk_profile`: `strategy`, `value` (each
distinct payoff), `probability`, `cumulative` (the chance of a payoff at
most the value) and `above` (the chance of more), with the attribute
`outcome`; the mean, standard deviation and range of each strategy's
payoff in the attribute `summary`.

## Examples

``` r
rp <- pex_risk_profile(pex_example("migraine_tree"), "cost")
attr(rp, "summary")
#>              strategy      mean       sd   min     max
#> 1         Sumatriptan 22.058057 16.07894 16.10 1172.26
#> 2 Caffeine-Ergotamine  4.714972 17.86818  1.32 1157.48
plot(rp)

#> Error in rect(left, top, r, b, angle = angle, density = density, ...): invalid color name 'Sumatriptan'
```
