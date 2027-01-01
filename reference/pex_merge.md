# Merge two edited copies of a model

Merges the changes made to two copies of the same model (survey M29):
`mine` and `theirs`, each edited from `base`, their common original, as
two people working on one model would. Each part of the model is merged
row by row, a row known by the same key as in
[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md) (a
parameter by its name, a transition by its strategy and states): a
change made in one copy is taken, the same change made in both is taken
once, and a row added in one copy is added. Different changes to the
same value, a row added in both copies with different values, and a row
removed in one copy but changed in the other are conflicts: `mine` is
kept, and each conflict is listed to settle by hand. Rows that `theirs`
adds come after `mine`'s. Nothing runs: check the merged model with
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md).

## Usage

``` r
pex_merge(base, mine, theirs)
```

## Arguments

- base:

  The common original: a `pex_model`, or the path of a model file
  ([`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)).

- mine, theirs:

  The two edited copies, each a `pex_model` or a path.

## Value

The merged model, with the attribute `conflicts`: a data frame of each
conflict's `section`, `item`, `field` and its values in `base`, `mine`
and `theirs` (as text), with no rows when there are none.

## See also

[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
[`pex_add_note()`](https://pexeasy.ipen.page/reference/pex_add_note.md)

## Examples

``` r
base <- pex_example("hiv")
mine <- base
mine$parameters$value[mine$parameters$name == "c_zido"] <- 2500
theirs <- base
theirs$settings$n_cycles <- 25
merged <- pex_merge(base, mine, theirs)
pex_changes(base, merged)
#> 2 changes from 'HIV: combination versus monotherapy' to 'HIV: combination versus monotherapy':
#> 
#> Settings
#>   changed Number of cycles: 20 -> 25
#> 
#> Parameters
#>   changed c_zido: Value 2278 -> 2500
attr(merged, "conflicts")
#> [1] section item    field   base    mine    theirs 
#> <0 rows> (or 0-length row.names)
```
