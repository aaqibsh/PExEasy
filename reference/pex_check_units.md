# Check the units of a model's formulas

Carries the units of the parameters through every formula of a Markov
model, a partitioned survival model or a decision tree (item 250) and
lists the formulas whose units do not agree: a sum of a rate and a
probability, a transition probability in years, a cost that is not a
cost, and so on. Units come from the parameters' column `unit`: times
(`"years"`, `"months"`, `"weeks"`, `"days"`), rates (`"per year"` and
the others), and `"probability"`, `"ratio"`, `"utility"`, `"count"` (no
unit) and `"cost"`. A parameter without a unit is unknown and checks
nothing, so the check grows with the units given; numbers written in
formulas take the unit their place needs. `time`, `time_in_state` and
`cycle_length` are years; `cycle` and `cycle_in_state` counts.
Calculations take the units their formulas give.

## Usage

``` r
pex_check_units(model)
```

## Arguments

- model:

  A `pex_model` of type `"markov"`, `"psm"` or `"decision_tree"`.

## Value

A data frame of the problems, one row each: `section`, `row`, `where`,
`formula` and `problem`; none when the units agree. The attribute
`calculations` gives each calculation's unit.

## Details

What each place needs: transition probabilities, starting shares,
utilities and survival curves have no unit (rates per year in a model of
rates); costs are costs; QALYs and life years counted once (at the
start, on entry, in a tree) are years. A sum, a difference, a
comparison, the two sides of
[`ifelse()`](https://rdrr.io/r/base/ifelse.html) and the values of
[`min()`](https://rdrr.io/r/base/Extremes.html) and
[`max()`](https://rdrr.io/r/base/Extremes.html) need the same unit;
[`exp()`](https://rdrr.io/r/base/Log.html) and
[`log()`](https://rdrr.io/r/base/Log.html) need none.

## Examples

``` r
m <- pex_example("hiv")
m$parameters$unit[m$parameters$name == "c_zido"] <- "cost"
m$parameters$unit[m$parameters$name == "rr_comb"] <- "ratio"
pex_check_units(m)
#> [1] section row     where   formula problem
#> <0 rows> (or 0-length row.names)
```
