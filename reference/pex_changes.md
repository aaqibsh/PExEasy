# List the changes between two versions of a model

Lists what `new` changes from `old`: the name, description and type of
the model, each setting and analysis setting
([`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)),
and each row added, removed or changed in every section, from the health
states to the outcomes of a simulation, with the old and the new value
of each field. In the app, *Save and export* lists what the current
model changes from the model as it was opened, or from a saved file.

## Usage

``` r
pex_changes(old, new)
```

## Arguments

- old, new:

  Two versions of a `pex_model`, from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) or
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md).

## Value

A data frame of class `pex_changes` with a row per change and columns
`section`, `item` (the row, or the setting), `change` (`"added"`,
`"removed"` or `"changed"`), `field` (the column that changed, as the
app names it; blank for a row added or removed, whose fields are then
listed in `old` or `new`), `old` and `new` (the values as text). The
attributes `old_name` and `new_name` keep the models' names.

## Details

Both models are read as
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) reads
its arguments, so the same model entered in two ways (a row with a blank
strategy for every strategy, numbers as text) has no changes. Rows are
matched by what identifies them: the name of a state, strategy, cost
category, parameter or calculation; the name and key (x) of a table row;
the strategy, from and to of a transition; the strategy and state of a
survival curve; the strategy, state and value of a value in a state or
on entry; the scenario and input of a scenario row; the name of a
subgroup, and the subgroup and input of its values; the pair of
parameters of a correlation, in either order; the set, sample and
parameter of a sample of a set; the parameter of a row of a Dirichlet
group; the strategy, curve and time of an observed point; the group and
parameter of a parameter group; the year and strategy of a budget row;
the name of an item, an event or a resource; the event, strategy, action
and target of a reaction; and the item of an outcome. A renamed row is
therefore removed and added. A repeated row (which makes a model
invalid) is matched in turn. Numbers are compared exactly, as saved
files keep them, and written with 15 significant digits, or 17 when 15
would write two different numbers alike.

## See also

[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
to save a version,
[`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
to read one back.

## Examples

``` r
old <- pex_example("hiv")
new <- old
new$parameters$value[new$parameters$name == "rr_comb"] <- 0.45
new$settings$n_cycles <- 30
pex_changes(old, new)
#> 2 changes from 'HIV: combination versus monotherapy' to 'HIV: combination versus monotherapy':
#> 
#> Settings
#>   changed Number of cycles: 20 -> 30
#> 
#> Parameters
#>   changed rr_comb: Value 0.509 -> 0.45
```
