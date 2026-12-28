# Results a model is expected to give

A model can keep the results it is expected to give, in its `expected`
table
([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), as
checks to rerun after every change, as automated tests of code are (item
128). `pex_check_expected()` runs the model, or takes its results, and
compares each expected value with the result. `pex_set_expected()` fills
the table in from the model's current results, to keep them as the
values expected from now on.

## Usage

``` r
pex_check_expected(model, results = NULL)

pex_set_expected(
  model,
  results = NULL,
  outcomes = c("cost", "qaly", "ly"),
  tolerance = NA
)
```

## Arguments

- model:

  A `pex_model`.

- results:

  The model's results from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md); by
  default the model is run.

- outcomes:

  For `pex_set_expected()`, the results to keep for every strategy: any
  of `"cost"`, `"qaly"`, `"ly"`, the same with `_undisc`, the names of
  cost categories and of outcomes in their own units.

- tolerance:

  For `pex_set_expected()`, the tolerance of every row (`NA` for six
  significant digits).

## Value

`pex_check_expected()`: a data frame of class `pex_expected`, one row
per expected result, with `strategy`, `outcome`, `expected`, `result`,
`difference`, `tolerance` (as applied), `holds` and `note`; printing it
says how many hold and lists those that do not. `pex_set_expected()`:
the model with its `expected` table replaced.

## Details

A result holds when it differs from the expected value by at most the
row's `tolerance`, or, with a blank tolerance, by at most half a unit in
the expected value's sixth significant digit (so the six digits shown
agree).

## Examples

``` r
m <- pex_set_expected(pex_example("hiv"))
pex_check_expected(m)
#> 6 of 6 expected results hold.
m$parameters$value[1] <- m$parameters$value[1] * 1.1
pex_check_expected(m)
#> 0 of 6 expected results hold.
#>     Strategy Result     Expected          Now Difference
#>  Monotherapy   cost 44663.454000 45101.249000    438.000
#>  Monotherapy   qaly     7.991207     8.226854      0.236
#>  Monotherapy     ly     7.991207     8.226854      0.236
#>  Combination   cost 50601.651000 50996.397000    395.000
#>  Combination   qaly     8.937389     9.167733      0.230
#>  Combination     ly     8.937389     9.167733      0.230
```
