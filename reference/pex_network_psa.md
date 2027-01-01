# PSA of an influence diagram

Draws the network's uncertain probabilities and values and computes each
strategy's expected cost and effect in every sample: the strategies are
the options of the first decision, each with the later decisions made as
the policy of
[`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md)
makes them at `wtp`, so a strategy is the same in every sample. The
probabilities of a chance node with `n` observations are drawn from
Dirichlet distributions (beta for noisy-or), each table's column of
probabilities p from Dirichlet(n p); values with a standard error are
drawn from gamma distributions (costs) or normal ones (effects). The
result is that of
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md), for CEACs
and the value of information.

## Usage

``` r
pex_network_psa(net, n_samples = 1000, wtp = 20000, order = NULL, seed = 1)
```

## Arguments

- net:

  A network from
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md)
  with decisions and value nodes.

- n_samples:

  The number of samples.

- wtp:

  The willingness to pay per unit of effect.

- order:

  Optional: the decisions in the order they are made.

- seed:

  The seed of the random numbers (the session's are left as they were).

## Value

The PSA, as
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) returns
it.

## See also

[`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md),
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)

## Examples

``` r
# \donttest{
psa <- pex_network_psa(pex_network_example("test_treat"), n_samples = 200)
# }
```
