# A cohort with a mix of ages and sexes

Writes subgroups for a cohort whose ages (and sexes) differ (D289): one
subgroup for each age, or each age and sex, weighted by its share, with
the model's age parameter (and sex parameter, 1 for men and 0 for women)
set in each.
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
then runs each and pools them by their weights, which a single cohort at
the mean age does not do when risks or utilities change with age. With
`horizon_to`, each subgroup's time horizon runs to that age.

## Usage

``` r
pex_cohort_mix(
  model,
  ages,
  weights = NULL,
  age = "age_start",
  male_share = NULL,
  sex = "male",
  horizon_to = NA
)
```

## Arguments

- model:

  A `pex_model` whose formulas use the age parameter (and the sex
  parameter).

- ages:

  The ages, or a data frame with columns `age` and `weight`.

- weights:

  The share of each age; by default equal.

- age:

  The name of the age parameter.

- male_share:

  The share of men; `NULL` to leave sex out.

- sex:

  The name of the sex parameter (1 for men, 0 for women).

- horizon_to:

  An age to which each subgroup's time horizon runs, in a model with
  cycles; `NA` keeps the model's horizon.

## Value

The model with the subgroups.

## See also

[`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md),
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
