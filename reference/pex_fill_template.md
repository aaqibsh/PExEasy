# Text of one's own filled with the results

Fills a template with the results of a model (item 202), for a report, a
summary or a submission in one's own words: each placeholder in braces
is replaced by its value. `{cost:Strategy}`, `{qaly:Strategy}`,
`{ly:Strategy}`, `{icer:Strategy}` and `{inmb:Strategy}` (against the
comparator, at the threshold) give a strategy's results; `{param:name}`
a parameter's base value; `{model}`, `{wtp}`, `{currency}` and
`{horizon}` (years) the model's. A placeholder that names nothing is
left as written and listed in the attribute `unknown`.

## Usage

``` r
pex_fill_template(template, results)
```

## Arguments

- template:

  The text, one string or lines of it.

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), or a
  model, run first.

## Value

The filled text, as one string, with the attribute `unknown`.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)

## Examples

``` r
text <- paste("Combination costs {cost:Combination} and gives",
              "{qaly:Combination} QALYs: an ICER of",
              "{icer:Combination}.")
pex_fill_template(text, pex_example("hiv"))
#> [1] "Combination costs GBP 50,602 and gives 8.937 QALYs: an ICER of GBP 6,276."
#> attr(,"unknown")
#> character(0)
```
