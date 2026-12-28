# Read a model from an Excel workbook or CSV files

`pex_read_xlsx()` reads a model's inputs from an Excel workbook laid out
as
[`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
writes one, such as a template written with `template = TRUE` and filled
in: the About sheet (the model's name, description and type), the
Settings sheet (columns `group`, `setting` and `value`) and one sheet
for each part of the model, named as its sections (`states`,
`parameters`, `transitions`, ...) and with the columns of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md). Other
sheets, such as the results, are not read. `pex_read_csv()` reads the
same sheets saved as CSV files, each named after its sheet
(`parameters.csv`, ...).

## Usage

``` r
pex_read_xlsx(file)

pex_read_csv(files, dec = ".")
```

## Arguments

- file:

  Path of an `.xlsx` workbook.

- files:

  Paths of CSV files, or one folder whose `.csv` files are read.

- dec:

  The files' decimal mark: `"."`, or `","` for files whose numbers have
  decimal commas and whose fields are separated by semicolons, as
  spreadsheets in many countries save them (item 135).

## Value

A `pex_model`.

## Details

Columns that PExEasy does not use are left out with a warning, and a
part that is not given takes its defaults; the model's checks
([`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md))
say what is still missing. Without an About sheet, the type is read from
the parts given: a tree's `nodes`, a partitioned survival model's
`curves`, a simulation's `events` or `items`, else a Markov model.
Confidential values, which
[`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
leaves out, come back blank.

## See also

[`pex_read_heemod()`](https://pexeasy.ipen.page/reference/pex_read_heemod.md)
for heemod's tabular files,
[`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
for PExEasy's model files.

## Examples

``` r
file <- tempfile(fileext = ".xlsx")
pex_write_xlsx(pex_example("hiv"), file)
m <- pex_read_xlsx(file)
```
