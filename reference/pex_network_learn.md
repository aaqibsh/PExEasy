# Learn a Bayesian network from data

Learns the probabilities of a Bayesian network, and its links unless
they are given, from a data set with a row per patient (or unit) and a
column per variable. Numbers with more than five values are cut into
`bins` groups of about equal size; rows with a missing value are left
out. The links are found by hill climbing from a network with none (or
the `required` links): at each step the one link added, removed or
reversed that most improves the score, BIC (the log-likelihood less half
the log of the rows per probability) or BDeu (the log marginal
likelihood with `prior` imaginary rows), until none improves it. Links
in `forbidden` are never proposed, those in `required` always kept, and
no node has more than `max_parents` parents. The probabilities are the
data's proportions with `prior` imaginary rows spread evenly (BDeu's),
so that none is 0 for want of rows.

## Usage

``` r
pex_network_learn(
  data,
  parents = NULL,
  forbidden = NULL,
  required = NULL,
  max_parents = 3,
  score = c("bic", "bdeu"),
  prior = 1,
  bins = 3
)
```

## Arguments

- data:

  A data frame, or the path of a CSV file.

- parents:

  Optional: the links, as a named list of each node's parents (or a data
  frame of `node` and `parents`); then only the probabilities are
  learned.

- forbidden, required:

  Optional: links as a data frame of `from` and `to` (or a two-column
  matrix).

- max_parents:

  The most parents a node can have.

- score:

  `"bic"` or `"bdeu"`.

- prior:

  The imaginary rows of the probabilities and of BDeu (0: the data's
  proportions alone).

- bins:

  The groups numbers are cut into.

## Value

A network from
[`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md),
with the attribute `learning`: the score, the rows used and left out,
and how numbers were cut.

## See also

[`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md),
[`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)

## Examples

``` r
set.seed(1)
smoker <- sample(c("no", "yes"), 300, TRUE)
cancer <- ifelse(runif(300) < ifelse(smoker == "yes", 0.3, 0.05), "yes", "no")
net <- pex_network_learn(data.frame(smoker, cancer))
net
#> PExEasy network: 2 chance nodes, 0 decisions, 0 value nodes
#>   cancer (chance: no, yes)
#>   smoker (chance: no, yes) <- cancer
```
