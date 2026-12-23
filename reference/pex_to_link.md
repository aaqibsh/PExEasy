# Share PEx Easy models as links

`pex_to_link()` writes a link that opens a model in the web version of
PEx Easy, and `pex_from_link()` reads the model back from such a link.
The link holds the whole model after `#model=`: its JSON, as
[`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
writes it, compressed and written with letters, digits, `-` and `_`.
Browsers do not send the part of a link after `#` to the web server, so
the model is stored only in the link, and anyone who has the link can
open the model. Opening a link checks the model as opening a file does.
The Save and export page of the web version creates links from its own
address.

## Usage

``` r
pex_to_link(model, url)

pex_from_link(link)
```

## Arguments

- model:

  A `pex_model`.

- url:

  The address of a PEx Easy web app, such as the `app/` page of the
  package website. Anything from a `#` on is dropped.

- link:

  A link from `pex_to_link()` or the web version, the part of it from
  `#model=`, or the text after `#model=`. Spaces and line breaks, as in
  links wrapped in emails, are ignored, also when written as `%20` or
  `%0A`.

## Value

`pex_to_link()` returns the link, `pex_from_link()` a `pex_model`.

## Examples

``` r
m <- pex_example("hiv")
link <- pex_to_link(m, "https://example.org/pexeasy/app/")
nchar(link)
#> [1] 3538
identical(pex_from_link(link), m)
#> [1] TRUE
```
