# A formula's parts at one cycle

A formula debugger (item 244): every part of a formula of a Markov or
partitioned survival model, or of a decision tree, computed at a chosen
cycle with every parameter at its base value (or at the values given),
to find which part gives an unexpected value. The whole formula comes
first, then each call and each name it uses, in the order they are
written; a part's `depth` says how deep it lies. Numbers written in the
formula are not listed. A simulation's formulas are its patients' own,
with their random draws: follow a patient with
[`pex_patient_history()`](https://pexeasy.ipen.page/reference/pex_patient_history.md).

## Usage

``` r
pex_formula_parts(
  model,
  formula,
  cycle = 1L,
  cycle_in_state = cycle,
  values = NULL
)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), a
  Markov or partitioned survival model.

- formula:

  The formula, as text, such as `"p_death * hr"`, or the name of a
  calculation.

- cycle:

  The cycle, counted from 1 (not used by a tree).

- cycle_in_state:

  The cycle in the state, for formulas that use `cycle_in_state` or
  `time_in_state`; by default `cycle`, as for someone in the state from
  the start.

- values:

  Values of parameters in place of their base values: a named list or
  vector of numbers, such as `list(hr = 0.8)`.

## Value

A data frame of class `pex_formula_parts` with `part` (the part's text),
`depth` (0 for the whole formula) and `value` (`NA` where the part is
not one number) and `shown` (the value as text, a vector's values or the
error a part gives); the attributes `cycle` and `cycle_in_state`.

## Examples

``` r
m <- pex_example("sick_sicker_time")
pex_formula_parts(m, "rate_to_prob(r_S1S2_cycle)", cycle = 5)
#> A formula's parts at cycle 5:
#> rate_to_prob(r_S1S2_cycle)  0.0763654
#>   r_S1S2_cycle              0.0794387
```
