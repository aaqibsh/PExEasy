# Add a table with several value columns

Adds a table that has a key column and several value columns, such as
costs by age for several resources, as one lookup table per value
column, each named `<name>_<column>` (item 225): formulas then read a
column with `lookup(<name>_<column>, x)`, or `lookup_linear()` to
interpolate. Tables of those names that the model has are replaced.

## Usage

``` r
pex_add_wide_table(model, name, data, x = names(data)[1L])
```

## Arguments

- model:

  A `pex_model`.

- name:

  The start of the tables' names.

- data:

  A data frame with the key column and the value columns, all numbers.

- x:

  The name of the key column; the first column by default.

## Value

The model with the tables.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) (its
`tables`)

## Examples

``` r
costs <- data.frame(age = c(40, 60, 80), nurse = c(120, 180, 260),
                    drug = c(900, 950, 1000))
m <- pex_add_wide_table(pex_example("hiv"), "cost_age", costs)
unique(m$tables$name)
#> [1] "cost_age_nurse" "cost_age_drug" 
```
