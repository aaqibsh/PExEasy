# Run a deterministic (one-way) sensitivity analysis

Sets each parameter that has both `dsa_low` and `dsa_high` to each bound
in turn, keeping the others at their base value, and runs the model. All
runs are evaluated together.

## Usage

``` r
pex_run_dsa(
  model,
  parameters = NULL,
  linked = NULL,
  used_only = TRUE,
  tables = NULL
)
```

## Arguments

- model:

  A `pex_model`.

- parameters:

  Optional names of the parameters to vary; by default every parameter
  with both DSA values.

- linked:

  Optional groups of parameters that move together: a list of character
  vectors of two or more names each, such as
  `list(c("c_drug_a", "c_drug_b"))`; each group is one row of the
  tornado, named by its members joined by `" & "`. A parameter is in one
  group at most and needs both DSA values.

- used_only:

  Whether to leave out the parameters no formula uses.

- tables:

  Lookup tables to vary in their low and high versions (item 215): a
  named list of two factors each that multiply every value of the table,
  such as `list(life_table = c(0.8, 1.2))` for a life table 20% lower
  and higher. Each becomes a row of the tornado, named `table` and the
  table's name.

## Value

An object of class `pex_dsa`: a list with the `model`, the `base`
results (`strategy`, `cost`, `qaly`, `ly`), `runs`, a data frame with
`parameter` (a group's members joined by `" & "`), `description`,
`bound` (`"low"` or `"high"`), `value` (`NA` for a group), `strategy`,
`cost`, `qaly` and `ly`, and `unused`, the parameters with DSA values
left out because no formula uses them; with outcomes counted in their
own units, `outcomes` and `base_outcomes`, their totals as they are
counted, a column per outcome and a row per row of `runs` and `base`.
Use
[`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md).

## Details

A cohort model's parameters that no formula uses, directly or through
calculations, cannot change its results, so they are left out (item
125), as
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
reports them. Parameters that move together (`linked`) are set to their
bounds together, as if perfectly correlated: a name written with a minus
sign, such as `"-u_well"`, takes its high value when the others take
their low ones (a perfect negative correlation).

## See also

[`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)

## Examples

``` r
dsa <- pex_run_dsa(pex_example("sick_sicker"))
head(pex_tornado(dsa, intervention = "B"))
#>      parameter                                      description    low_value
#> 1       c_trtB                       Annual cost of treatment B 1.040152e+04
#> 2 hr_S1S2_trtB Hazard ratio of becoming Sicker with treatment B 5.769354e-01
#> 3         u_S2                              Utility when Sicker 4.412461e-01
#> 4        r_S1H                       Rate of recovery when Sick 3.816376e-01
#> 5        r_HS1               Rate of becoming Sick when Healthy 1.011822e-01
#> 6         c_S2                          Annual cost when Sicker 1.310392e+04
#>     high_value low_result high_result base_result    range
#> 1 1.588385e+04   66540.82    10910.40    40173.44 55630.42
#> 2 6.239866e-01   53382.97    26768.61    40173.44 26614.36
#> 3 5.587539e-01   51776.87    28570.00    40173.44 23206.87
#> 4 6.341050e-01   29114.67    47478.63    40173.44 18363.97
#> 5 2.082759e-01   45091.08    30011.05    40173.44 15080.03
#> 6 1.702232e+04   36428.83    44167.37    40173.44  7738.54
```
