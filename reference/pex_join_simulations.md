# Two simulations joined into one

Joins two patient-level simulations with the same strategies into one
(item 223), such as models of two diseases that a patient has at once:
the names of each one's parameters, calculations, tables, items, events,
resources, outcomes and patient data take its prefix, its formulas are
rewritten to match, and the two run side by side for each patient. An
event that ends one model's simulation, such as death from either
disease, ends the patient's. Costs add up; a patient's quality of life
over time is, with `utility = "product"`, the product of the two models'
utilities (the multiplicative method for health states that co-occur),
else their sum, and QALYs lost at events add up. Names in `shared`, such
as the patients' age, take no prefix and keep the first model's
definition.

## Usage

``` r
pex_join_simulations(
  a,
  b,
  prefixes = c("a_", "b_"),
  shared = character(),
  utility = c("product", "sum"),
  name = NULL
)
```

## Arguments

- a, b:

  The two simulations (`type = "des"`).

- prefixes:

  The prefixes of the two models' names.

- shared:

  Names that the two models share (parameters, calculations, tables or
  items), left without a prefix: the first model's rows of them are kept
  and the second's dropped.

- utility:

  `"product"`: each model has one outcome of QALYs accrued over time,
  and the joined model accrues their product, in the outcome
  `qaly_joint`; `"sum"`: every QALY outcome is kept as it is.

- name:

  The joined model's name; by default both names.

## Value

The joined model.

## Details

The joined model keeps the first model's settings, its arrival of
patients and the choice of a health state item; the patients share
resources when either model's do. Scenarios, subgroups, budget tables
and calibration targets are left out, as their names would be the old
ones; add them again.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
a <- pex_example("cancer_sim")
j <- pex_join_simulations(a, a, prefixes = c("first_", "second_"))
head(j$events$name)
#> [1] "first_start"       "first_progression" "first_later_2l"   
#> [4] "first_death"       "first_old_age"     "second_start"     
```
