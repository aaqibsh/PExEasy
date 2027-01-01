# Insert a node into a decision tree

Puts a new node between a node and its branches (item 132): the new node
branches from `node`, with probability 1 (`C`, the complement, in every
strategy), and `node`'s branches branch from it, keeping their
probabilities and values. A node without branches gets the new node as
its only branch.

## Usage

``` r
pex_insert_node(model, node, name, description = "")
```

## Arguments

- model:

  A decision tree `pex_model`.

- node:

  Name of the node the new node branches from.

- name:

  Name of the new node, not used by another node.

- description:

  Its description.

## Value

The model with the node inserted.

## See also

[`pex_copy_subtree()`](https://pexeasy.ipen.page/reference/pex_copy_subtree.md)

## Examples

``` r
m <- pex_example("diet_tree")
m2 <- pex_insert_node(m, m$nodes$name[2], "Follow-up visit")
m2$nodes
#>              name                               description  parent link kind
#> 1         Outcome                   The programme's outcome                  
#> 2         Success                    The programme succeeds Outcome          
#> 3 Follow-up visit                                           Success          
#> 4         Failure The programme fails and a stent is needed Outcome          
```
