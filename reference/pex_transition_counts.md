# Transition counts from patient records

Counts the moves between health states at consecutive visits of each
patient (item 192): the patient's state at one visit and at the next.
The counts give the transition probabilities over the time between
visits, and, as the counts of a Dirichlet distribution, their
uncertainty (Briggs, Claxton and Sculpher 2006, chapter 4);
[`pex_add_transition_counts()`](https://pexeasy.ipen.page/reference/pex_add_transition_counts.md)
writes both into a model.

## Usage

``` r
pex_transition_counts(data, id, time, state, states = NULL)
```

## Arguments

- data:

  A data frame with a row per patient visit.

- id, time, state:

  The names of its columns of the patient, the time of the visit and the
  state then.

- states:

  The states, in order; by default those in the data.

## Value

An object of class `pex_transition_counts`: `counts` (a matrix, from
states in rows, to states in columns), `probabilities` (each row divided
by its total), `n` (moves from each state) and `interval`, the median
time between consecutive visits, which should match the model's cycle
length.

## References

Briggs A, Claxton K, Sculpher M. Decision modelling for health economic
evaluation. Oxford University Press; 2006.

## See also

[`pex_add_transition_counts()`](https://pexeasy.ipen.page/reference/pex_add_transition_counts.md)

## Examples

``` r
visits <- data.frame(id = rep(1:4, each = 3), year = rep(0:2, 4),
                     state = c("Well", "Well", "Sick", "Well", "Sick", "Dead",
                               "Well", "Well", "Well", "Sick", "Sick", "Dead"))
pex_transition_counts(visits, "id", "year", "state")
#> Moves between visits (from rows to columns); median time between visits 1 
#>       to
#> from   Well Sick Dead
#>   Well    3    2    0
#>   Sick    0    1    2
#>   Dead    0    0    0
#> 
#> Probabilities:
#>       to
#> from   Well   Sick   Dead
#>   Well  0.6 0.4000 0.0000
#>   Sick  0.0 0.3333 0.6667
#>   Dead   NA     NA     NA
```
