# Start a Markov model from a decision tree

Joins a decision tree that covers the first weeks, such as an acute
event, to a Markov model of what follows (D288): each end node of the
tree starts people in a state of the model. Each strategy's starting
shares become the sums of the reach probabilities of its end nodes, and
the tree's costs and QALYs become values counted at the start, both
written as formulas of the tree's parameters, which join the model's, so
that one-way and probabilistic analyses vary the tree too. The tree's
life years are not carried over, and the tree is not discounted.

## Usage

``` r
pex_join_tree(tree, model, ends)
```

## Arguments

- tree:

  A decision tree with the same strategies as `model`.

- model:

  A Markov model.

- ends:

  Named text: each end node of the tree (names) and the state of the
  model where its people start (values).

## Value

The Markov model with the tree's parameters, calculations and tables,
the starting shares and the values at the start.

## See also

[`pex_tree_rollback()`](https://pexeasy.ipen.page/reference/pex_tree_rollback.md),
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
