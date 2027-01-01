# Import inputs from another model

Copies chosen parameters, calculations and lookup tables of another
model into a model (item 130), so that models that share inputs can take
them from one source. A parameter, calculation or table of the same name
is replaced (or, with `replace = FALSE`, kept); the others are added at
the end. A name that is a parameter in one model and a calculation or
table in the other is refused. The formulas that use what is imported
are not checked here:
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
points out names that are missing.

## Usage

``` r
pex_import_inputs(
  model,
  from,
  parameters = NULL,
  calculations = character(0),
  tables = character(0),
  replace = TRUE
)
```

## Arguments

- model:

  A `pex_model`.

- from:

  The model to take the inputs from: a `pex_model`, or the path of a
  model file
  ([`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)).

- parameters, calculations, tables:

  The names to import: by default every parameter of `from`, and no
  calculations or tables.

- replace:

  `TRUE` to replace the model's inputs of the same names, `FALSE` to
  keep them.

## Value

The model with the inputs, with the attribute `imported`: the names
imported (added or replaced) of each kind.

## Examples

``` r
m <- pex_example("hiv")
other <- m
other$parameters$value[other$parameters$name == "rr_comb"] <- 0.45
m2 <- pex_import_inputs(m, other, parameters = "rr_comb")
m2$parameters$value[m2$parameters$name == "rr_comb"]
#> [1] 0.45
```
