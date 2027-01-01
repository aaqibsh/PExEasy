# Evidence cases of a Bayesian network side by side

Computes the probabilities of the network's nodes for several sets of
findings at once, such as patients with different test results: one
column per case. The cases are a data frame, or the path of a CSV file,
with one row per case and a column per observed node (a blank cell is
not observed); a column `case` names the cases.

## Usage

``` r
pex_network_cases(net, cases, nodes = NULL)
```

## Arguments

- net:

  A network from
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md).

- cases:

  A data frame of cases, or the path of a CSV file of them.

- nodes:

  The nodes to show (by default the chance nodes not observed in every
  case).

## Value

A data frame with `node`, `state`, `prior` and a column of probabilities
per case, with the probability of each case's evidence as the attribute
`p_evidence`.

## See also

[`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)

## Examples

``` r
net <- pex_network_example("diagnosis")
cases <- data.frame(case = c("A", "B"), Test = c("positive", "negative"),
                    Smoker = c("yes", ""))
pex_network_cases(net, cases)
#>      node   state    prior         A           B
#> 1  Smoker      no 0.750000 0.0000000 0.775885478
#> 2  Smoker     yes 0.250000 1.0000000 0.224114522
#> 3     Old      no 0.600000 0.5366539 0.617570749
#> 4     Old     yes 0.400000 0.4633461 0.382429251
#> 5 Disease  absent 0.913066 0.1878647 0.990077229
#> 6 Disease present 0.086934 0.8121353 0.009922771
```
