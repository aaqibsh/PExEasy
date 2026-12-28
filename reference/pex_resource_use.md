# The use of resources in each period of a simulation

The units in use and the queue of each resource of units of a
simulation's base case, period by period (item 188), for capacity
planning: the time-weighted mean and the most in use, the mean and the
longest queue, and the units the resource had.

## Usage

``` r
pex_resource_use(results, period = 1)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  simulation with resources of units.

- period:

  The length of each period, in years; 1 by default.

## Value

A data frame with a row per strategy, resource and period: `strategy`,
`resource`, `from`, `to`, `mean_in_use`, `max_in_use`, `mean_queue`,
`max_queue`, `units` (time-weighted mean) and `utilization`
(`mean_in_use` / `units`). Periods run from the start to the last change
of the resource.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
# \donttest{
r <- pex_run(pex_example("beds_sim"))
head(pex_resource_use(r, period = 0.5))
#>   strategy resource from  to mean_in_use max_in_use mean_queue max_queue units
#> 1      int     beds  0.0 0.5    47.24359         96          0         0   650
#> 2      int     beds  0.5 1.0   139.16320        173          0         0   650
#> 3      int     beds  1.0 1.5   207.07876        237          0         0   650
#> 4      int     beds  1.5 2.0   266.04150        293          0         0   650
#> 5      int     beds  2.0 2.5   327.53070        364          0         0   650
#> 6      int     beds  2.5 3.0   388.45845        415          0         0   650
#>   utilization
#> 1  0.07268245
#> 2  0.21409723
#> 3  0.31858271
#> 4  0.40929461
#> 5  0.50389338
#> 6  0.59762839
# }
```
