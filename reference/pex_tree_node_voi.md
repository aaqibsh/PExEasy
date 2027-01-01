# The value of knowing a chance node's outcome

The expected value of perfect information about one chance node of a
decision tree (item 217): how much more net benefit per person a choice
made after learning the node's outcome would give, as if the node were
moved before the decision. The tree is run once with each outcome made
certain (its branch's probability 1, the others 0) in every strategy;
with \\p_b\\ the base case's probability of outcome \\b\\ and
\\NB_s(b)\\ strategy \\s\\'s net monetary benefit given it, the value is
\\\sum_b p_b \max_s NB_s(b) - \max_s \sum_b p_b NB_s(b)\\. The node's
probabilities must be the same in every strategy that reaches it, as the
outcome is then one fact to learn whatever the choice.

## Usage

``` r
pex_tree_node_voi(model, node, wtp = NULL)
```

## Arguments

- model:

  A decision tree (`type = "decision_tree"`).

- node:

  The name of a chance node with two or more branches.

- wtp:

  The willingness to pay per QALY; the model's by default.

## Value

A `pex_tree_voi`: `outcomes`, a row per branch of the node with its
`probability`, each strategy's net benefit given it and the best
strategy then; `value`, the expected value of knowing the outcome per
person; `best`, the best strategy without knowing it; and `wtp`.

## See also

[`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)

## Examples

``` r
# Knowing whether a patient has the disease before choosing to treat
tree <- pex_model(
  type = "decision_tree", name = "Treat or not", strategies = c("Treat", "Wait"),
  settings = pex_settings(wtp = 1000),
  nodes = data.frame(name = c("Start", "Disease", "Healthy"),
                     parent = c("", "Start", "Start")),
  node_values = data.frame(
    strategy = rep(c("Treat", "Wait"), each = 6),
    node = rep(rep(c("Disease", "Healthy"), 3), 2),
    value = rep(rep(c("probability", "cost", "qaly"), each = 2), 2),
    expression = c("0.3", "C", "100", "100", "0.9", "0.95",
                   "0.3", "C", "0", "0", "0.5", "1")))
pex_tree_node_voi(tree, "Start")
#> Value of knowing the outcome of 'Start' before choosing, at 1,000 per QALY: 90 GBP per person
#> Without knowing it, the best strategy is 'Wait'.
#> 
#>  outcome probability Treat Wait  best
#>  Disease         0.3   800  500 Treat
#>  Healthy         0.7   850 1000  Wait
```
