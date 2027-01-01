# Put a decision tree in front of a Markov model

A submodel at another level (item 248): the decision tree `tree` comes
first, and each of its end nodes hands its patients to a state of the
Markov model `markov`, as a tree with a Markov model at its ends. The
result is one Markov model: each strategy's starting shares are the
chances of reaching the end nodes that lead to each state, written as
the products of the branches' probabilities along their paths, and the
tree's costs, QALYs and outcomes in their own units, each node's value
times the chance of reaching it, are counted once at the start. As
formulas of the tree's parameters, which the model takes, the DSA, the
PSA and every other analysis vary the tree and the Markov model
together.

## Usage

``` r
pex_tree_front(markov, tree, leaves)
```

## Arguments

- markov:

  A `pex_model` of type `"markov"`.

- tree:

  A `pex_model` of type `"decision_tree"` with the same strategies.

- leaves:

  Where each end node of the tree leads: a named character vector, end
  node = state, such as `c(Cured = "Well", Relapse = "Sick")`. Every end
  node must lead to a state.

## Value

The Markov model with the tree in front.

## Details

The tree's branches are chances or labels (a node's single branch);
summation and logic nodes are refused, as are trees whose strategies are
not the Markov model's. Linked subtrees are copied first. A probability
written `C` (or `#`) is one minus its siblings'. The tree's life years
are not carried: the Markov model counts life years from its trace. The
Markov model's own starting shares are replaced. Parameters,
calculations, tables and functions of the same name in both models must
be the same. The tree is kept as joined in the model's section `front`,
which changes no result, so that
[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
draws the tree and the states as one picture (survey L13).

## Examples

``` r
t <- pex_example("migraine_tree")
ends <- setdiff(t$nodes$name, t$nodes$parent)
ends
#> [1] "No recurrence"   "Recurrence"      "Endures attack"  "Relief in ER"   
#> [5] "Hospitalisation"
```
