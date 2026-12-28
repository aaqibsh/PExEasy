# Transition probabilities and their Dirichlet uncertainty in a model

Writes counts of moves between states into a Markov model (item 192):
for each state with moves, a parameter of each move's probability with a
Dirichlet distribution of the counts for the PSA (D183), and the
transitions of the chosen strategies from that state set to those
parameters. Moves never seen have probability 0 unless a prior adds to
every count; a state left in one way only moves that way with
probability 1, and a state no one left, such as death, keeps everyone
unless the model already has its transitions.

## Usage

``` r
pex_add_transition_counts(model, counts, strategies = NULL, prior = 0)
```

## Arguments

- model:

  A Markov model whose states are those of the counts.

- counts:

  The result of
  [`pex_transition_counts()`](https://pexeasy.ipen.page/reference/pex_transition_counts.md),
  or a matrix of counts with the states as row and column names.

- strategies:

  The strategies whose transitions are set; by default all.

- prior:

  A number added to every count of a state that has moves, such as 1 for
  a uniform prior; 0 by default.

## Value

The model with the parameters (named `p_<from>_<to>`), the Dirichlet
groups (`from_<from>`) and the transitions.

## See also

[`pex_transition_counts()`](https://pexeasy.ipen.page/reference/pex_transition_counts.md)

## Examples

``` r
visits <- data.frame(
  id = rep(1:4, each = 3), year = rep(0:2, 4),
  state = c("Healthy", "Healthy", "Sick", "Healthy", "Sick", "Dead",
            "Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"))
tc <- pex_transition_counts(visits, "id", "year", "state")
m <- pex_model(states = data.frame(name = c("Healthy", "Sick", "Dead"),
                                   dead = c(FALSE, FALSE, TRUE)),
               strategies = "Usual care")
m <- pex_add_transition_counts(m, tc, prior = 1)
m$dirichlet
#>          group         parameter count
#> 1 from_Healthy p_Healthy_Healthy     4
#> 2 from_Healthy    p_Healthy_Sick     3
#> 3 from_Healthy    p_Healthy_Dead     1
#> 4    from_Sick    p_Sick_Healthy     1
#> 5    from_Sick       p_Sick_Sick     2
#> 6    from_Sick       p_Sick_Dead     3
```
