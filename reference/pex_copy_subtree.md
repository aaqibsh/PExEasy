# Copy a branch of a decision tree

Copies a node with every node below it and attaches the copy under
another node, with each strategy's probabilities and values (item 105).
The copied nodes take their names with `suffix` added, as a tree's node
names are unique.

## Usage

``` r
pex_copy_subtree(model, node, under, suffix = " (copy)")
```

## Arguments

- model:

  A decision tree `pex_model`.

- node:

  Name of the node to copy, with the nodes below it.

- under:

  Name of the node the copy branches from; not `node` or a node below
  it.

- suffix:

  Text added to the names of the copied nodes.

## Value

The model with the copy, as the last branch of `under`.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
m <- pex_example("diet_tree")
m2 <- pex_copy_subtree(m, "Failure", under = "Success", suffix = " later")
m2$nodes
#>            name                               description  parent link kind
#> 1       Outcome                   The programme's outcome                  
#> 2       Success                    The programme succeeds Outcome          
#> 3       Failure The programme fails and a stent is needed Outcome          
#> 4 Failure later The programme fails and a stent is needed Success          
```
