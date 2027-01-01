# Find and replace in a model's formulas

Replaces text in every formula of a model at once: transitions, values
in states and on entering them, calculations, functions, curves,
starting shares and values, a tree's node values, a simulation's items,
reactions and resources, and the values that scenarios and subgroups
give calculations. A `find` that is one name or one number matches whole
names and numbers only, as R reads each formula, unless
`whole_name = FALSE`: `p_d` does not change `p_death`, nor `0.03` change
`0.035`, nor `rate` an argument named `rate =`. Any other `find`, such
as `* 12`, matches its text anywhere.

## Usage

``` r
pex_replace_in_formulas(model, find, replace, whole_name = TRUE)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

- find:

  The text to find.

- replace:

  The text to put in its place.

- whole_name:

  Whether a name or a number matches only as a whole.

## Value

The model with the replacements; its attribute `"replacements"` lists
each formula that changed (`section`, `row`, `where`, `column`,
`before`, `after`). A replacement that leaves a formula that cannot be
read is refused, with the formulas it would break.

## Examples

``` r
m <- pex_example("hiv")
m2 <- pex_replace_in_formulas(m, "tot_A", "total_A")
attr(m2, "replacements")[, c("section", "where", "before", "after")]
#>        section where       before          after
#> 1 calculations  p_AB n_AB / tot_A n_AB / total_A
#> 2 calculations  p_AC n_AC / tot_A n_AC / total_A
#> 3 calculations  p_AD n_AD / tot_A n_AD / total_A
```
