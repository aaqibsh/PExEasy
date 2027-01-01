# A statistical test of columns of a table

Runs a standard test of one or two columns of a table (item 228), by
base R's functions, leaving out the rows where a column used is missing.
With `test = "auto"`, the test follows the columns: one column of
numbers, the mean's confidence interval (a one-sample t-test against
`mu`); one of text, a chi-squared test of equal shares; two of numbers,
Pearson's correlation; numbers in groups of a column of text, Welch's
t-test for two groups and Welch's one-way analysis of variance for more;
two of text, a chi-squared test of independence, or Fisher's exact test
when an expected count is below 5.

## Usage

``` r
pex_test_data(
  data,
  x,
  y = NULL,
  test = c("auto", "t", "wilcoxon", "anova", "kruskal", "chisq", "fisher", "pearson",
    "spearman", "shapiro", "one_t"),
  mu = 0
)
```

## Arguments

- data:

  A data frame.

- x, y:

  The names of the columns; `y` may be `NULL` for a test of one column.
  With numbers and groups, either may be the groups.

- test:

  `"auto"`, `"t"` (Welch's t-test of two groups), `"wilcoxon"` (rank-sum
  test of two groups), `"anova"` (Welch's one-way analysis of variance),
  `"kruskal"` (Kruskal-Wallis test), `"chisq"`, `"fisher"`, `"pearson"`,
  `"spearman"`, `"shapiro"` (Shapiro-Wilk test of normality of one
  column) or `"one_t"` (one-sample t-test).

- mu:

  For `"one_t"`: the mean tested against.

## Value

A one-row data frame with `test`, `statistic`, `df` (and `df2`, the
second degrees of freedom of an analysis of variance), `p_value`,
`estimate` (what the test estimates, as `estimate_of` says), `lower` and
`upper` (its 95% confidence interval) and `n` (the rows used).

## See also

[`pex_describe_data()`](https://pexeasy.ipen.page/reference/pex_describe_data.md)

## Examples

``` r
d <- data.frame(cost = c(1200, 950, 3100, 2200, 1800, 2600, 900, 3000),
                arm = rep(c("A", "B"), 4))
pex_test_data(d, "cost", "arm")
#>                      test  statistic       df df2  p_value estimate
#> 1 Welch Two Sample t-test -0.6638526 5.947829  NA 0.531659   -437.5
#>                       estimate_of     lower    upper n
#> 1 difference in means (A minus B) -2053.528 1178.528 8
```
