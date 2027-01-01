# Update a model's parameters from the cells of a workbook

Reads the cells that the model's `cell_links` rows name in an Excel
workbook and gives their numbers to the parameters (survey D19): a
parameter's value, standard error, minimum, maximum or DSA range can
come from the user's own workbook, such as an inputs sheet a team keeps,
or from a cell its formulas compute, as the workbook last computed it
before it was saved. Run it again after the workbook changes: the
analyses then use the new values. The workbook is only read, and nothing
in it runs.

## Usage

``` r
pex_update_from_xlsx(model, file)
```

## Arguments

- model:

  A `pex_model` with `cell_links` rows.

- file:

  The workbook, an .xlsx or .xlsm file.

## Value

The model with the cells' numbers, and the attribute `updated`: a data
frame of each link's `parameter`, `field`, `cell`, `old` and `new`
value.

## Details

Each `cell_links` row
([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md))
names a `parameter`, its `field` (`"value"`, `"se"`, `"min"`, `"max"`,
`"dsa_low"` or `"dsa_high"`) and a `cell`: `Inputs!C5`, with quotes
around a sheet name that has spaces or other signs (`'Unit costs'!C5`),
`C5` for the first sheet, or the name of one cell defined in the
workbook (in Excel, Formulas, Name Manager). Dollar signs are ignored. A
cell must hold a number, or text that is one; a cell whose formula the
workbook has not computed (a file written by a program other than Excel
or LibreOffice) is refused: open it in one of them and save it.

## See also

[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md),
[`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)

## Examples

``` r
m <- pex_example("hiv")
path <- tempfile(fileext = ".xlsx")
pex_write_xlsx(m, path)
# The workbook's sheet parameters has a row for each parameter, its value
# in column C; c_zido is the 14th parameter, so its value is in row 15.
m$cell_links <- data.frame(parameter = "c_zido", field = "value",
                           cell = "parameters!C15")
m2 <- pex_update_from_xlsx(m, path)
attr(m2, "updated")
#>   parameter field           cell  old  new
#> 1    c_zido value parameters!C15 2278 2278
```
