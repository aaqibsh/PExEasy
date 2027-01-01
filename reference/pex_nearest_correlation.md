# The nearest valid correlation matrix

The correlation matrix nearest to one that no set of parameters can have
at once, such as correlations gathered from several sources (item 176):
Higham's (2002) alternating projections, which keep the diagonal at 1
and make the matrix positive definite, changing the correlations as
little as possible in the least-squares sense.
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
refuses a matrix that is not positive definite; this makes one that it
takes.

## Usage

``` r
pex_nearest_correlation(matrix, min_eigen = 1e-06)
```

## Arguments

- matrix:

  A symmetric matrix with 1 on its diagonal.

- min_eigen:

  The smallest eigenvalue kept, so that the result is positive definite
  and not only semi-definite.

## Value

The nearest valid correlation matrix, with the names of `matrix` and the
attribute `changed`, the largest change of a correlation.

## References

Higham NJ. Computing the nearest correlation matrix: a problem from
finance. IMA J Numer Anal. 2002;22(3):329-343.

## See also

[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)

## Examples

``` r
r <- matrix(c(1, 0.9, 0.7, 0.9, 1, -0.3, 0.7, -0.3, 1), 3)
eigen(r)$values
#> [1]  2.0073524  1.2893754 -0.2967278
fixed <- pex_nearest_correlation(r)
round(fixed, 3)
#>       [,1]   [,2]   [,3]
#> [1,] 1.000  0.723  0.553
#> [2,] 0.723  1.000 -0.176
#> [3,] 0.553 -0.176  1.000
#> attr(,"changed")
#> [1] 0.1770751
```
