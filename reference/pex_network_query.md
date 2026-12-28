# Probabilities of a Bayesian network given evidence

Computes the probability of each state of the network's chance nodes,
before and after the evidence, exactly (by variable elimination).
Evidence is a state of a node, as `list(Test = "positive")`, or
likelihoods of its states, as
`list(Test = c(positive = 0.9, negative = 0.2))` (soft evidence), and in
an influence diagram can fix decisions' options.

## Usage

``` r
pex_network_query(net, evidence = NULL, nodes = NULL)
```

## Arguments

- net:

  A network from
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md).

- evidence:

  A list of evidence, named by node.

- nodes:

  The nodes to show (by default every chance node).

## Value

A data frame with `node`, `state`, `prior` and `posterior`, with the
probability of the evidence as the attribute `p_evidence`.

## See also

[`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md),
[`pex_network_cases()`](https://pexeasy.ipen.page/reference/pex_network_cases.md)

## Examples

``` r
net <- pex_network_example("diagnosis")
pex_network_query(net, list(Test = "positive", Smoker = "yes"))
#>      node    state     prior posterior
#> 1  Smoker       no 0.7500000 0.0000000
#> 2  Smoker      yes 0.2500000 1.0000000
#> 3     Old       no 0.6000000 0.5366539
#> 4     Old      yes 0.4000000 0.4633461
#> 5 Disease   absent 0.9130660 0.1878647
#> 6 Disease  present 0.0869340 0.8121353
#> 7    Test negative 0.8761061 0.0000000
#> 8    Test positive 0.1238939 1.0000000
```
