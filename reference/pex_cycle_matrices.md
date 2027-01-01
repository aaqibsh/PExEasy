# Each cycle's matrix of transitions and calculations

Shows the workings of a Markov model's base case cycle by cycle (item
128): each strategy's matrix of transitions in each cycle, as the model
used it (with complements, rates turned into probabilities, the general
population's risk of death as the lowest), its trace, and each
calculation's value in each cycle. The trace at the end of a cycle is
the trace at its start times the cycle's matrix; `check` is the largest
difference, which only rounding makes. In a state with a limit on the
time in it (a tunnel), a row is the share of the people in the state who
go to each state, over their cycles in it.

## Usage

``` r
pex_cycle_matrices(model)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), a
  Markov model.

## Value

A list of class `pex_cycle_matrices`: `matrices`, per strategy an array
of states x states x cycles (from, to, cycle); `trace`, per strategy the
shares in each state at each cycle boundary (the start first);
`calculations`, a data frame of `cycle`, `time` and each calculation's
value (as for someone in a state from the start); and `check`. Printing
it shows each strategy's first matrix.

## Examples

``` r
cm <- pex_cycle_matrices(pex_example("hiv"))
cm
#> Transitions of Monotherapy in cycle 1 (of 20):
#>                to
#> from            CD4 200-500 CD4 below 200     AIDS    Death
#>   CD4 200-500      0.721453      0.201845 0.066897 0.009804
#>   CD4 below 200    0.000000      0.581081 0.406995 0.011924
#>   AIDS             0.000000      0.000000 0.750143 0.249857
#>   Death            0.000000      0.000000 0.000000 1.000000
#> 
#> Transitions of Combination in cycle 1 (of 20):
#>                to
#> from            CD4 200-500 CD4 below 200     AIDS    Death
#>   CD4 200-500       0.85822      0.102739 0.034051 0.004990
#>   CD4 below 200     0.00000      0.786770 0.207161 0.006069
#>   AIDS              0.00000      0.000000 0.872823 0.127177
#>   Death             0.00000      0.000000 0.000000 1.000000
#> 
#> Largest difference between the trace and the trace before times the matrix: 1.11e-16
cm$matrices$Combination[, , 2]
#>                to
#> from            CD4 200-500 CD4 below 200       AIDS       Death
#>   CD4 200-500     0.8582197     0.1027393 0.03405075 0.004990196
#>   CD4 below 200   0.0000000     0.7867703 0.20716057 0.006069157
#>   AIDS            0.0000000     0.0000000 0.87282276 0.127177244
#>   Death           0.0000000     0.0000000 0.00000000 1.000000000
```
