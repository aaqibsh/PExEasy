# Test of proportional hazards

Tests whether the hazard ratio between groups stays the same over time,
as a model with one hazard ratio for the whole time assumes (D269): with
each group's hazard constant within intervals, a likelihood ratio test
of the model with one hazard ratio per interval against the model with
one for all (Poisson regressions of the events with the time at risk as
offset, which is the piecewise exponential model). A small p-value says
the hazard ratio changes: fit the groups separately or let the ratio
vary. Read it with the log cumulative hazard plot
(`plot(fits, type = "cloglog")` of
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)),
whose curves are parallel under proportional hazards.

## Usage

``` r
pex_ph_test(data, time, event, group, cuts = NULL)

# S3 method for class 'pex_ph_test'
print(x, ...)
```

## Arguments

- data:

  A data frame with one row per person.

- time, event:

  Names of the columns of `data` with each person's time (above 0) and
  whether it ended with the event (1 or `TRUE`) or was censored (0 or
  `FALSE`).

- group:

  The name of the column of groups, two or more; the first group in the
  data is the reference.

- cuts:

  The times at which a new interval starts after 0; by default the
  tertiles of the times of the events, three intervals.

- x:

  A `pex_ph_test` object.

- ...:

  Not used.

## Value

An object of class `pex_ph_test`: `intervals` (each interval's start,
events per group and the hazard ratio of each group against the
reference with its 95% interval), `overall` (the one hazard ratio of
each group with its 95% interval), `statistic`, `df` and `p_value`.

## See also

[`pex_fit_piecewise()`](https://pexeasy.ipen.page/reference/pex_fit_piecewise.md),
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
set.seed(1)
d <- data.frame(time = rexp(200, 0.1), event = 1, arm = rep(c("A", "B"), 100))
pex_ph_test(d, "time", "event", "arm")
#> Test of proportional hazards against 'A': chi-squared 3.01 on 2 df, p = 0.222
#>   One hazard ratio of B: 0.982 (0.744 to 1.3)
#> By interval:
#>       from group events    hr lower upper
#>   0.000000     B     30 0.799 0.493  1.29
#>   4.703441     B     39 1.390 0.853  2.28
#>  11.648529     B     31 0.857 0.530  1.39
```
