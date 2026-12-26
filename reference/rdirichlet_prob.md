# Draw from a dirichlet distribution based on mean transition probabilities and standard errors

Draw from a dirichlet distribution based on mean transition
probabilities and standard errors

## Usage

``` r
rdirichlet_prob(n = 1, alpha, se, seed = NULL)
```

## Arguments

- n:

  Number of draws (must be \>= 1). If n\>1, it will return a list of
  matrices.

- alpha:

  A matrix of transition probabilities

- se:

  A matrix of standard errors

- seed:

  An integer which will be used to set the seed for this draw.

## Value

A transition matrix. If n\>1, it will return a list of matrices.

## Details

Each cell is drawn from a gamma distribution with the mean and standard
error given (as by
[`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)),
and each row is then divided by its sum. The standard errors are those
of the gamma draws, before the division: the probabilities drawn do not
have the standard errors given, and have the means given only
approximately. A Dirichlet distribution has one parameter for each cell,
so it cannot match both a mean and a standard error for every cell.
(PExEasy's note; its examples give matrices whose rows sum to 1.)

## Examples

``` r
rdirichlet_prob(n=1,alpha= matrix(c(0.7,0.3,0,0.1,0.7,0.2,0.1,0.2,0.7),3,3,byrow=TRUE),
se=matrix(c(0.7,0.3,0,0.1,0.7,0.2,0.1,0.2,0.7)/10,3,3,byrow=TRUE))
#>            [,1]      [,2]      [,3]
#> [1,] 0.70933930 0.2906607 0.0000000
#> [2,] 0.10736212 0.6655997 0.2270382
#> [3,] 0.08902758 0.2770069 0.6339655

rdirichlet_prob(n=2,alpha= matrix(c(0.7,0.3,0,0.1,0.7,0.2,0.1,0.2,0.7),3,3,byrow=TRUE),
se=matrix(c(0.7,0.3,0,0.1,0.7,0.2,0.1,0.2,0.7)/10,3,3,byrow=TRUE))
#> [[1]]
#>           [,1]      [,2]      [,3]
#> [1,] 0.7415298 0.2584702 0.0000000
#> [2,] 0.0967997 0.7078100 0.1953903
#> [3,] 0.0967436 0.1908825 0.7123739
#> 
#> [[2]]
#>            [,1]      [,2]      [,3]
#> [1,] 0.69722505 0.3027749 0.0000000
#> [2,] 0.09504746 0.6455261 0.2594264
#> [3,] 0.09195448 0.1980128 0.7100327
#> 
```
