# Strategies from the decisions inside a tree

A decision tree's strategies are the choices at its first node. A choice
made later, such as the treatment after a positive test, is a node whose
branches are the options: `pex_tree_policies()` puts in place of each
strategy one strategy for each combination of options at the nodes
`decisions` (a policy), in which the chosen branch has probability 1 and
the other branches 0. The policies are then compared as any strategies
are, by their costs and effects.

## Usage

``` r
pex_tree_policies(model, decisions)
```

## Arguments

- model:

  A decision tree (`type = "decision_tree"`).

- decisions:

  The names of the nodes where a choice is made, each with two branches
  or more.

## Value

The model with the policies as its strategies, named by the strategy and
the options chosen, such as `"Test: Treat A"`. A policy has its
strategy's values, and the rows of its budget tables and calibration
targets; the comparator and the strategy of the threshold analysis
become their strategy's first policy.

## Details

A branch can also be taken by a condition, as a logic node routes
people: give it a probability such as `ifelse(age >= 65, 1, 0)` and the
other branch `C`.

## Examples

``` r
p <- pex_tree_policies(pex_example("migraine_tree"), "Emergency room")
p$strategies$name
#> [1] "Sumatriptan: Relief in ER"           
#> [2] "Sumatriptan: Hospitalization"        
#> [3] "Caffeine-Ergotamine: Relief in ER"   
#> [4] "Caffeine-Ergotamine: Hospitalization"
```
