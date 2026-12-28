# Example networks

`"diagnosis"`: a Bayesian network of smoking, a disease whose chance
rises with smoking and age (noisy-or), and a test of it. `"test_treat"`:
an influence diagram of whether to test for the disease and whether to
treat, the test's result seen only if the test is done, with costs and
QALYs.

## Usage

``` r
pex_network_example(name = c("diagnosis", "test_treat"))
```

## Arguments

- name:

  The example's name.

## Value

A network from
[`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md).

## Examples

``` r
pex_network_example("test_treat")
#> PExEasy network: 2 chance nodes, 2 decisions, 2 value nodes
#>   Disease (chance: absent, present)
#>   Test (decision: no test, test)
#>   Result (chance: negative, positive) <- Disease, Test
#>   Treat (decision: no treatment, treatment) <- Result, Test
#>   Cost (cost) <- Test, Treat
#>   QALYs (effect) <- Disease, Treat
```
