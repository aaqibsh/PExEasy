# Facilities that people go to

Gives each area (a row of `times`) the facility (a column) it goes to:
the nearest, or, with capacities, the assignment of the people to
facilities within their capacities that makes the total travel time
least (a transportation problem, solved exactly by shortest augmenting
paths), in which an area's people can be shared between facilities.

## Usage

``` r
pex_assign_facilities(times, demand = NULL, capacity = NULL)
```

## Arguments

- times:

  A matrix of travel times, as
  [`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md)
  gives.

- demand:

  The people of each area (1 each by default).

- capacity:

  Optional: the people each facility can take; people beyond the
  capacities are left unassigned.

## Value

A data frame of `area`, `facility`, `people` and `minutes`, a row for
each area and facility it sends people to (with `facility` `NA` for
people left unassigned).

## See also

[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md),
[`pex_locate_facilities()`](https://pexeasy.ipen.page/reference/pex_locate_facilities.md)

## Examples

``` r
times <- matrix(c(10, 30, 25, 5), 2,
                dimnames = list(c("a1", "a2"), c("f1", "f2")))
pex_assign_facilities(times, demand = c(100, 50), capacity = c(80, 100))
#>   area facility people minutes
#> 1   a1       f1     80      10
#> 2   a1       f2     20      25
#> 3   a2       f2     50       5
```
