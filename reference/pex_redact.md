# Hide confidential values before sharing a model

Replaces the values of the parameters marked confidential (D277), such
as a discounted price, by public values or by `NA`, and clears their
standard errors, ranges and PSA samples, so that a file, link or R
script made from the result does not hold them. Links made in the app
always leave them out; reports, methods and workbooks show
"Confidential" in their place. Results computed with the confidential
values, such as costs and ICERs, can still reveal them: share results of
a model run with public values.

## Usage

``` r
pex_redact(model, public = NULL)
```

## Arguments

- model:

  A model.

- public:

  Named numbers: the values to put in place of some confidential values,
  such as a list price; the others become `NA`.

## Value

The model without its confidential values.

## See also

[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md),
[`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md),
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)

## Examples

``` r
m <- pex_example("hiv")
m$parameters$confidential[m$parameters$name == "c_lami"] <- TRUE
pex_redact(m)$parameters[14:15, c("name", "value", "confidential")]
#>      name value confidential
#> 14 c_zido  2278        FALSE
#> 15 c_lami    NA         TRUE
```
