# Solve an influence diagram

Finds the policy that maximizes the expected net monetary benefit
(willingness to pay x effects - costs) of an influence diagram: for each
decision, the option to choose given what is known when it is made (the
chance nodes observed before it, those its options revealed and the
earlier decisions). The diagram is solved through its equivalent
decision tree, which branches on the decisions and the observed nodes
only, the other nodes being summed out exactly; options that
`restrictions` forbid are not offered, and a node that a decision's
option reveals is observed only after that option (asymmetric problems).

## Usage

``` r
pex_network_solve(net, wtp = 20000, order = NULL, evidence = NULL)
```

## Arguments

- net:

  A network from
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md)
  with decisions and value nodes.

- wtp:

  The willingness to pay per unit of effect.

- order:

  Optional: the decisions in the order they are made.

- evidence:

  Optional: states of chance nodes known before any decision, as for
  [`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md).

## Value

A list of class `pex_network_solution`: `value` (the expected cost,
effect and net benefit of the best policy), `policy` (for each decision
and what is known: the option chosen and the net benefit of each
option), `strategies` (the options of the first decision, with
[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)'s
columns), `order`, `tree` (the paths of the equivalent tree under the
policy, with their probabilities, costs and effects) and `wtp`.

## Details

The decisions are made in the order of `order`, by default the order of
the network's links; decisions that no link orders are unordered, and
every order of them is tried (at most 6 decisions), the best kept. The
options of the first decision are the strategies: each with the later
decisions made as the policy makes them, with their expected costs,
effects and incremental cost-effectiveness ratios
([`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)).

## See also

[`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md),
[`pex_network_psa()`](https://pexeasy.ipen.page/reference/pex_network_psa.md)

## Examples

``` r
id <- pex_network_example("test_treat")
pex_network_solve(id, wtp = 20000)
#> Influence diagram solved at a willingness to pay of 20,000 per unit of effect
#> Decisions in order: Test, Treat
#> Best policy: cost 1085, effect 9.8053, net benefit 195021
#> 
#>  decision                          known       choose
#>      Test                     no parents         test
#>     Treat Test = test, Result = negative no treatment
#>     Treat Test = test, Result = positive    treatment
#> 
#> The options of Test as strategies:
#>  strategy cost effect    status compared_to inc_cost inc_effect     icer
#>   no test    0 9.6000 reference        <NA>       NA         NA       NA
#>      test 1085 9.8053  frontier     no test     1085     0.2053 5284.949
#>                                                note    nmb
#>    Lowest-cost strategy on the efficiency frontier. 192000
#>  On the efficiency frontier, compared with no test. 195021
```
