# Save and load PExEasy models as JSON

PExEasy models are saved as plain JSON text, the format used by the
app's *Save* and *Open* buttons. Numbers are written so that they read
back exactly. JSON files cannot contain code: formulas are stored as
text and are checked again when the model is opened.

## Usage

``` r
pex_to_json(model, pretty = TRUE)

pex_from_json(json)

pex_write_json(model, path, password = NULL)

pex_read_json(path, password = NULL)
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

- password:

  For `pex_write_json()`, a password of at least 8 characters that locks
  the file (item 251), or `NULL` for a plain file; for
  `pex_read_json()`, the password of a locked file. A locked file holds
  the model encrypted with AES-256-GCM, its key derived from the
  password by PBKDF2 with HMAC-SHA-256 (600,000 iterations), as the
  app's browser locks and opens them, so files locked in the app open in
  R and the other way round. It needs the openssl package. A lost
  password cannot be recovered.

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
