# Travel times between places

The minutes from each place of `from` to each of `to`: along the roads
of `network` (each place joined to its nearest node by a straight line
at `speed` times `detour`), or without a network along straight lines
(great-circle distances for longitudes and latitudes) at `speed`, made
longer by `detour` for the bends of roads.

## Usage

``` r
pex_travel_times(from, to, network = NULL, speed = 50, detour = 1.3)
```

## Arguments

- from, to:

  Data frames of places: `id` and `x`, `y` (km) or `lon`, `lat`
  (degrees).

- network:

  Optional: a network from
  [`pex_road_network()`](https://pexeasy.ipen.page/reference/pex_road_network.md).

- speed:

  The speed in km per hour off the network (or without one).

- detour:

  The ratio of the road distance to the straight line.

## Value

A matrix of minutes, a row for each place of `from` and a column for
each of `to`; `Inf` where no road joins them.

## See also

[`pex_road_network()`](https://pexeasy.ipen.page/reference/pex_road_network.md),
[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)

## Examples

``` r
people <- data.frame(id = c("p1", "p2"), x = c(0, 30), y = c(0, 40))
sites <- data.frame(id = "hospital", x = 0, y = 10)
pex_travel_times(people, sites, speed = 60, detour = 1)
#>    hospital
#> p1 10.00000
#> p2 42.42641
```
