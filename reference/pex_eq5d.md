# Utilities from EQ-5D answers

The index value of each EQ-5D health state (D287), such as `"11223"`,
from a value set: a model of decrements for each dimension's level, with
a constant taken off any state other than full health and, for value
sets such as the UK's EQ-5D-3L, a further decrement when any dimension
is at its worst level. Built in: `"uk_3l"`, the UK's EQ-5D-3L time
trade-off value set (Dolan 1997; 33333 is -0.594); `"uk_5l"`, the UK's
EQ-5D-5L value set of Rowen et al. (2026; 55555 is -0.567), which NICE's
reference case uses for topics started after 27 August 2026, valuing
EQ-5D-5L answers directly rather than mapped to the EQ-5D-3L (D394);
`"england_5l"`, England's EQ-5D-5L value set of Devlin et al. (2018;
55555 is -0.285), which NICE does not recommend; the EQ-5D-5L value sets
of 45 other countries (D414, D416), such as `"india_5l"`, India's of
Jyani et al. (2022; 55555 is -0.923), `"usa_5l"`, `"canada_5l"` or
`"japan_5l"`; and the EQ-5D-3L value sets of 31 other countries by time
trade-off (such as `"usa_3l"`, Shaw et al. 2005) and 11 sets by a visual
analogue scale (such as `"europe_3l_vas"`), which
[`pex_eq5d_value_sets()`](https://pexeasy.ipen.page/reference/pex_eq5d_value_sets.md)
lists with their papers. Check which value set your HTA body's reference
case asks for. Other value sets can be given as a list in the same form,
from their publications.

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
  Optional parts, for value sets that have them (D416): `start`, the
  value before any decrement (1 if not given; Canada's EQ-5D-5L set
  values full health at 0.949); `terms`, a named vector of further
  decrements: `D1` (the number of dimensions above level 1, less one, or
  0), `I2` and `I3` (the number at level 2 or 3, less one, or 0),
  `I2square`, `I3square`, `C2square` and `C3square` (the squares of
  those numbers, and of the numbers themselves), `O2` (some dimension at
  level 2 and none at 3), `O3` (at 3 and none at 2), `X5` (every
  dimension at level 2 or 3), `Z2` (some at 2 and some at 3), `Z3` (the
  number at level 2 when some is at 3), `N4` (some dimension at level 4
  or 5), `Num45sq` (the number at level 4 or 5, less one, squared),
  `MO45` to `AD45` (that dimension at level 4 or 5), `MOAD` and `PDAD`
  (the products of the two dimensions' levels less one) and pairs of
  levels such as `MO3SC3` (both dimensions at those levels), as the eq5d
  package defines them; `multiplicative = TRUE`, where the value is
  `start` times one less each decrement (a proportion), as in Germany's
  visual analogue scale set; and `states`, values some states have
  whatever the model gives, named by state (Australia's time trade-off
  set fixes 22).

## Value

The index values, one for each state.

## References

Dolan P (1997). Modeling valuations for EuroQol health states. Medical
Care 35(11), 1095-1108. Devlin NJ, Shah KK, Feng Y, Mulhern B, van Hout
B (2018). Valuing health-related quality of life: an EQ-5D-5L value set
for England. Health Economics 27(1), 7-22
([doi:10.1002/hec.3564](https://doi.org/10.1002/hec.3564) ). Rowen D,
Mukuria C, Bray N, Carlton J, Longworth L, Meads D, Oluboyede Y, O'Neill
C, Yang Y (2026). A United Kingdom value set for the EQ-5D-5L. Value in
Health 29(5), 858-869
([doi:10.1016/j.jval.2026.03.008](https://doi.org/10.1016/j.jval.2026.03.008)
). Shaw JW, Johnson JA, Coons SJ (2005). US valuation of the EQ-5D
health states: development and testing of the D1 valuation model.
Medical Care 43(3), 203-220
([doi:10.1097/00005650-200503000-00003](https://doi.org/10.1097/00005650-200503000-00003)
). The other sets' papers:
[`pex_eq5d_value_sets()`](https://pexeasy.ipen.page/reference/pex_eq5d_value_sets.md).

## See also

[`pex_eq5d_value_sets()`](https://pexeasy.ipen.page/reference/pex_eq5d_value_sets.md),
[`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)

## Examples

``` r
pex_eq5d(c("11111", "11112", "21232", "33333"))
#> [1]  1.000  0.848  0.088 -0.594
pex_eq5d(c("12121", "55555"), "india_5l")
#> [1]  0.8973849 -0.9225350
pex_eq5d(c("21111", "32432", "55555"), "uk_5l")
#> [1]  0.968  0.613 -0.567
pex_eq5d(c("11111", "21232", "33333"), "usa_3l")
#> [1]  1.0000000  0.3969679 -0.1090707
```
