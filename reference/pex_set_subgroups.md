# Set the subgroups of a model from a table

Writes the `subgroups` and `subgroup_values` sections of a model (see
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) from
a table with a row per subgroup and a column per input it changes, such
as the characteristics of a trial's patients or of the groups of a
population. It replaces the subgroups the model had.

## Usage

``` r
pex_set_subgroups(
  model,
  data,
  names = NULL,
  weights = NULL,
  descriptions = NULL
)
```

## Arguments

- model:

  A `pex_model`.

- data:

  A data frame with a row per subgroup. Each column is named after a
  parameter or a calculation of the model and holds its value in each
  subgroup: a number for a parameter; a number or a formula, as text,
  for a calculation (in which the calculation's own name stands for its
  base-case formula). In a model with cycles, a column `time_horizon`
  gives each subgroup its own time horizon in years, such as a lifetime
  horizon that follows its age.

- names:

  Names of the subgroups, one per row of `data`; by default `"1"`,
  `"2"`, ...

- weights:

  Weights of the subgroups, one per row of `data`: their shares of the
  population, any numbers of at least 0, scaled to add up to

  1.  By default the subgroups count equally.

- descriptions:

  Descriptions of the subgroups, one per row of `data`.

## Value

The model with the subgroups. Subgroups that could not be run stop it
with the reasons.

## See also

[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)

## Examples

``` r
m <- pex_example("thr")
m <- pex_set_subgroups(m, data.frame(age_init = c(50, 60, 70, 50, 60, 70),
                                     sex = c(0, 0, 0, 1, 1, 1),
                                     time_horizon = 110 - c(50, 60, 70)),
                       names = paste(rep(c("Women", "Men"), each = 3),
                                     c(50, 60, 70)),
                       weights = c(10, 25, 20, 8, 20, 17))
m$subgroups
#>       name description weight
#> 1 Women 50                 10
#> 2 Women 60                 25
#> 3 Women 70                 20
#> 4   Men 50                  8
#> 5   Men 60                 20
#> 6   Men 70                 17
```
