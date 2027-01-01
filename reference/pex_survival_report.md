# A report to choose among fitted survival curves

Writes the evidence for choosing a curve as NICE's Decision Support Unit
technical support document 14 asks for it (D272): each curve's fit
statistics (log-likelihood, AIC, BIC), the curves over the Kaplan-Meier
curve, their hazards and log cumulative hazards, and the plausibility of
what they say beyond the data: survival at chosen years, beside the
Kaplan-Meier estimate where the data reach them, and mean survival.

## Usage

``` r
pex_survival_report(
  fits,
  file = NULL,
  format = NULL,
  times = c(5, 10, 20),
  horizon = 100
)
```

## Arguments

- fits:

  Curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- file:

  A file to write, `.html` or `.docx`; `NULL` returns the report.

- format:

  `"html"` or `"docx"`; by default from `file`'s extension, else
  `"html"`.

- times:

  The years at which to give survival.

- horizon:

  The years to which mean survival is counted: the mean is restricted to
  it where a curve still has people alive then.

## Value

The report as HTML text or the bytes of a Word document, invisibly; with
the attribute `table`, a data frame of each curve's (and group's)
survival at `times` and mean survival.

## References

Latimer N (2011). NICE DSU Technical Support Document 14: survival
analysis for economic evaluations alongside clinical trials -
extrapolation with patient-level data.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
# \donttest{
set.seed(1)
d <- data.frame(time = rweibull(150, 1.3, 4), event = rbinom(150, 1, 0.8))
fits <- pex_fit_survival(d, "time", "event", "os",
                         distributions = c("exponential", "weibull"))
report <- pex_survival_report(fits)
attr(report, "table")
#>   distribution group survival_5 survival_10  survival_20     mean restricted
#> 1 Kaplan-Meier   All  0.3001279  0.04352651           NA       NA      FALSE
#> 2  exponential   All  0.2989943  0.08939762 0.0079919343 4.141380      FALSE
#> 3      Weibull   All  0.2913578  0.03737338 0.0001568627 3.923218      FALSE
# }
```
