# Seal parts of a model

Seals rows of a model, or whole parts of it, so that others reuse them
as they are (item 236): a template's settings, or a piece's parameters
and formulas. A seal keeps a copy of what it covers. The app refuses an
edit that would change sealed rows,
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
warns of sealed rows that have changed since they were sealed (in R, or
in the file), and
[`pex_import_inputs()`](https://pexeasy.ipen.page/reference/pex_import_inputs.md)
carries the seals of the rows it imports. A seal guards against changes
made by mistake; it does not stop someone who edits the file, or who
unseals it.

## Usage

``` r
pex_seal(model, section, names = NULL, by = "", note = "")

pex_unseal(model, section = NULL, names = NULL)

pex_seal_status(model)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

- section:

  The part of the model: a section such as `"parameters"` or
  `"transitions"`, or `"settings"`. For `pex_unseal()`, `NULL` takes
  every seal away.

- names:

  For a section whose rows have names (parameters, calculations, tables,
  states, strategies and others), the rows to seal or unseal; `NULL` for
  the whole section.

- by:

  Who sealed it, kept with the seal.

- note:

  What it is or why it is sealed.

## Value

`pex_seal()` and `pex_unseal()`: the model with the seals added or taken
away. `pex_seal_status()`: a data frame with `section`, `name` (blank
for a whole section), `by`, `note` and `status`: `"unchanged"`,
`"changed"` or `"removed"`.

## Details

`pex_unseal()` takes seals away, and `pex_seal_status()` lists them with
whether what each covers is unchanged.

## Examples

``` r
m <- pex_seal(pex_example("hiv"), "parameters", c("c_zido", "c_lami"),
              by = "Health economics team", note = "Agreed drug prices")
m <- pex_seal(m, "settings")
pex_seal_status(m)
#>      section   name                    by               note    status
#> 1 parameters c_zido Health economics team Agreed drug prices unchanged
#> 2 parameters c_lami Health economics team Agreed drug prices unchanged
#> 3   settings                                                 unchanged
m$parameters$value[m$parameters$name == "c_zido"] <- 3000
pex_seal_status(m)
#>      section   name                    by               note    status
#> 1 parameters c_zido Health economics team Agreed drug prices   changed
#> 2 parameters c_lami Health economics team Agreed drug prices unchanged
#> 3   settings                                                 unchanged
m <- pex_unseal(m, "parameters", "c_zido")
```
