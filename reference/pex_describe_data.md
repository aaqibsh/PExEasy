# Statistics of a table of data

Summarizes each column of a table (item 228): for numbers, how many,
missing, the mean, standard deviation, minimum, quartiles and maximum;
for text, how many distinct values and the most common. The attribute
`correlations` holds the Pearson correlations of the columns of numbers,
each pair over the rows where both are known.

## Usage

``` r
pex_describe_data(data)
```

## Arguments

- data:

  A data frame.

## Value

A data frame with a row per column: `column`, `type` (`"number"` or
`"text"`), `n`, `missing`, `mean`, `sd`, `min`, `q1`, `median`, `q3`,
`max`, `distinct` and `most_common` (text only), with the attribute
`correlations`.

## See also

[`pex_test_data()`](https://pexeasy.ipen.page/reference/pex_test_data.md),
[`pex_fit_regression()`](https://pexeasy.ipen.page/reference/pex_fit_regression.md)

## Examples

``` r
d <- data.frame(age = c(61, 70, 55, 68), sex = c("F", "M", "F", "F"))
pex_describe_data(d)
#>   column   type n missing mean       sd min   q1 median   q3 max distinct
#> 1    age number 4       0 63.5 6.855655  55 59.5   64.5 68.5  70        4
#> 2    sex   text 4       0   NA       NA  NA   NA     NA   NA  NA        2
#>   most_common
#> 1        <NA>
#> 2       F (3)
```
