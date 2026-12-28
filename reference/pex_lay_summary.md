# A summary in plain words for patients and the public

Writes what the model compared and found in short sentences without
technical terms (D320): how much longer and how much better people live
on average with each strategy than with the comparator (life years and
QALYs undiscounted, the QALYs told as time in full health), what each
costs the health service per person, and whether it is good value at the
willingness to pay per QALY, judged on the discounted results as in the
report. With a PSA, it says in how many of 100 runs each strategy was
the best value for money. It ends with what the results cannot tell a
reader. It is a first draft for the authors to edit: it leaves out the
model's own description, which is seldom in plain words.

## Usage

``` r
pex_lay_summary(model, results = NULL, psa = NULL, file = NULL, format = NULL)
```

## Arguments

- model:

  A `pex_model`.

- results:

  Its results from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md); run
  when `NULL`.

- psa:

  Results of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  or `NULL`.

- file:

  A file to write: `.md`, `.html` or `.docx`; the format follows its
  extension unless `format` is given.

- format:

  `"markdown"`, `"html"` or `"docx"`.

## Value

The summary as text (Markdown or HTML), or the Word file's bytes,
invisibly when `file` is given.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)

## Examples

``` r
cat(pex_lay_summary(pex_example("hiv")))
#> # A summary in plain words: HIV: combination versus monotherapy
#> 
#> ## What was compared
#> 
#> This study used a computer model to compare Monotherapy and Combination. Each is compared with Monotherapy, the comparison treatment.
#> 
#> ## What the model found
#> 
#> On average, people given Combination live about 11 months longer than with Monotherapy. Counting how well people feel as well as how long they live, Combination gives the same as about 11 months in full health more. Combination costs the health service £8,830 more per person than Monotherapy. The health service usually pays up to £20,000 for each year of full health. Combination costs about £6,276 for each extra year of full health, so it is good value for money.
#> 
#> ## How sure we can be
#> 
#> The numbers that go into the model are not known exactly. The full report tests how much the results change when they change.
#> 
#> ## What this cannot tell you
#> 
#> These are averages for a group of people, worked out with a model. They may not apply to any one person. They are not medical advice: decisions about your own care are for you and your doctor or nurse.
```
