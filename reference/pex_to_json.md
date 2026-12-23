# Save and load PEx Easy models as JSON

PEx Easy models are saved as plain JSON text, the format used by the
app's *Save* and *Open* buttons. Numbers are written so that they read
back exactly. JSON files cannot contain code: formulas are stored as
text and are checked again when the model is opened.

## Usage

``` r
pex_to_json(model, pretty = TRUE)

pex_from_json(json)

pex_write_json(model, path)

pex_read_json(path)
```

## Arguments

- model:

  A `pex_model`.

- pretty:

  Whether to indent the JSON for readability.

- json:

  JSON text (a single string or a character vector of lines).

- path:

  Path of the file to write or read.

## Value

`pex_to_json()` returns a string, `pex_from_json()` and
`pex_read_json()` a `pex_model`, `pex_write_json()` the `path`
(invisibly).

## Examples

``` r
m <- pex_example("hiv")
json <- pex_to_json(m)
identical(pex_from_json(json), m)
#> [1] TRUE
```
