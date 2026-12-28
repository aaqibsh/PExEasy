# Sites that serve people best

Chooses `p` sites among the candidates (the columns of `times`) to open,
with the sites of `open` open already: the sites that make the people's
mean travel time to their nearest open site least (`"time"`, the
p-median problem), or that bring the most people within `threshold`
minutes of one (`"coverage"`, then the least mean time among those).
Every set of sites is tried when there are at most 20,000 sets;
otherwise a greedy start is improved by swapping one site at a time
until no swap helps (Teitz and Bart's method), which is often but not
always the best.

## Usage

``` r
pex_locate_facilities(
  times,
  demand = NULL,
  p = 1,
  objective = c("time", "coverage"),
  threshold = NULL,
  open = NULL
)
```

## Arguments

- times:

  A matrix of travel times, as
  [`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md)
  gives.

- demand:

  The people of each area (1 each by default).

- p:

  The number of sites to open.

- objective:

  `"time"` or `"coverage"`.

- threshold:

  The minutes of `"coverage"`.

- open:

  Optional: names (or numbers) of columns open already.

## Value

A list: `sites` (the chosen sites), `open` (those open already),
`mean_minutes`, `covered` (the share of people within `threshold`, if
given), `exact` (whether every set was tried) and `assignment` (as
[`pex_assign_facilities()`](https://pexeasy.ipen.page/reference/pex_assign_facilities.md)
gives it, to the nearest open site).

## See also

[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)

## Examples

``` r
times <- matrix(c(5, 40, 30, 35, 10, 30, 30, 30, 5), 3,
                dimnames = list(paste0("a", 1:3), paste0("s", 1:3)))
pex_locate_facilities(times, p = 2)$sites
#> [1] "s1" "s3"
```
