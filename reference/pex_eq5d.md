# Utilities from EQ-5D answers

The index value of each EQ-5D health state (D287), such as `"11223"`,
from a value set: an additive model of decrements for each dimension's
level, with a constant taken off any state other than full health and,
for value sets such as the UK's EQ-5D-3L, a further decrement when any
dimension is at its worst level. Built in: `"uk_3l"`, the UK's EQ-5D-3L
time trade-off value set (Dolan 1997; 33333 is -0.594), and
`"england_5l"`, England's EQ-5D-5L value set of Devlin et al. (2018;
55555 is -0.285). Check which value set your HTA body's reference case
asks for. Other countries' additive value sets can be given as a list in
the same form, from their publications.

## Usage

``` r
pex_eq5d(states, value_set = "uk_3l")
```

## Arguments

- states:

  The health states: five-digit text such as `"11223"`, or a matrix or
  data frame of five columns (mobility, self-care, usual activities,
  pain or discomfort, anxiety or depression).

- value_set:

  A built-in value set's name, or a list with `levels` (3 or 5),
  `decrements` (a 5 x (levels - 1) matrix, the rows in the order of the
  dimensions, the columns levels 2 up), `constant` and `worst` (the
  decrement when any dimension is at the worst level; 0 if none).

## Value

The index values, one for each state.

## References

Dolan P (1997). Modeling valuations for EuroQol health states. Medical
Care 35(11), 1095-1108. Devlin NJ, Shah KK, Feng Y, Mulhern B, van Hout
B (2018). Valuing health-related quality of life: an EQ-5D-5L value set
for England. Health Economics 27(1), 7-22
([doi:10.1002/hec.3564](https://doi.org/10.1002/hec.3564) ).

## See also

[`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)

## Examples

``` r
pex_eq5d(c("11111", "11112", "21232", "33333"))
#> [1]  1.000  0.848  0.088 -0.594
```
