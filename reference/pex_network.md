# Bayesian networks and influence diagrams

Builds a network of nodes: chance nodes with a probability for each
state given the states of their parents, decisions with the options to
choose from, and value nodes of costs and effects (such as QALYs). A
network of chance nodes alone is a Bayesian network, whose probabilities
given evidence
[`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)
computes; with decisions and values it is an influence diagram, which
[`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md)
solves.

## Usage

``` r
pex_network(nodes, probabilities = NULL, values = NULL, restrictions = NULL)
```

## Arguments

- nodes, probabilities, values, restrictions:

  Data frames, or lists of columns: see Details.

## Value

An object of class `pex_network`.

## Details

`nodes` has a row per node: `name`; `kind`, one of `"chance"` (the
default), `"decision"`, `"cost"` and `"effect"` (`"utility"` is an
effect); `states`, the states of a chance node or the options of a
decision, separated by commas; `parents`, separated by commas: for a
chance node the nodes its probabilities depend on, for a decision the
chance nodes observed before it is made (and earlier decisions), and for
a value node the nodes its value depends on. Optional columns: `model`,
for a chance node `"table"` (the default), `"noisy_or"` or
`"noisy_max"`; `reveals`, for a chance node observed only after a
decision takes an option, written `"Decision = option"`; `n`, for a
chance node, the number of observations its probabilities come from,
which draws them from Dirichlet (or beta) distributions in
[`pex_network_psa()`](https://pexeasy.ipen.page/reference/pex_network_psa.md)
(blank or 0: fixed); and `description`.

`probabilities` has a row per probability: `node`, `parents` (the
parents' states, as `"Disease = yes, Age = old"`), `state` and
`probability`. A row that leaves out a parent, or gives it as `*`, holds
for every state of it, as a branch of a probability tree does. A row can
also name several states of a parent, separated by `|`, such as
`"Severity = mild|moderate"`, and for a parent whose states are all
numbers a range: `"Age >= 65"`, `">"`, `"<="`, `"<"`, or
`"Age = 40..64"` (both ends included), so that each probability is
written once, as in an algebraic decision diagram (survey A18). Of the
rows that hold for the parents' states, those naming the most parents
win, and of those the row whose states lie within the others', so that a
row can make an exception to a wider one; rows that overlap otherwise,
such as rows of different parents, are refused. The probabilities of a
node add up to 1 for each combination of its parents' states. For a
`"noisy_or"` node, whose states are absent and present (in that order),
a row gives the chance of the second state from one parent's state alone
(`parents` as `"Smoker = yes"`); a row with blank `parents` is the leak,
the chance with no cause present (0 when left out). A `"noisy_max"` node
has ordered states; its rows give, for one parent's state, a
distribution over the node's states, and with blank `parents` the
leak's. A parent's first state has no effect.

`values` has a row per value: `node`, `parents` (as for probabilities)
and `value`, with an optional `se` for the PSA (costs then drawn from
gamma distributions, effects from normal ones). `restrictions` has a row
per option that cannot be chosen: `decision`, `option` and `when`
(states of nodes known when the decision is made, as for `parents`).

## See also

[`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md),
[`pex_network_cases()`](https://pexeasy.ipen.page/reference/pex_network_cases.md),
[`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md),
[`pex_network_psa()`](https://pexeasy.ipen.page/reference/pex_network_psa.md),
[`pex_network_learn()`](https://pexeasy.ipen.page/reference/pex_network_learn.md),
[`pex_network_example()`](https://pexeasy.ipen.page/reference/pex_network_example.md)

## Examples

``` r
net <- pex_network_example("diagnosis")
pex_network_query(net, evidence = list(Test = "positive"))
#>      node    state     prior posterior
#> 1  Smoker       no 0.7500000 0.5669529
#> 2  Smoker      yes 0.2500000 0.4330471
#> 3     Old       no 0.6000000 0.4757498
#> 4     Old      yes 0.4000000 0.5242502
#> 5 Disease   absent 0.9130660 0.3684871
#> 6 Disease  present 0.0869340 0.6315129
#> 7    Test negative 0.8761061 0.0000000
#> 8    Test positive 0.1238939 1.0000000
```
