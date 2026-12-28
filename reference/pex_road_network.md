# A road network

Builds a network of roads from its links, for
[`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md).

## Usage

``` r
pex_road_network(edges, nodes, speed = 60)
```

## Arguments

- edges:

  A data frame of links: `from` and `to` (nodes), and either `minutes`
  or `km` (then the travel time is km over `speed`), with optionally
  `two_way` (`TRUE` by default) and `speed` (km per hour, for a link
  given in km). Of two links between the same nodes the faster counts.

- nodes:

  A data frame of the nodes' places: `id` and `x`, `y` (km) or `lon`,
  `lat` (degrees), by which places are joined to the nearest node.

- speed:

  The speed in km per hour of links given in km without one.

## Value

An object of class `pex_road_network`.

## See also

[`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md),
[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)

## Examples

``` r
net <- pex_road_network(
  edges = data.frame(from = c("a", "b"), to = c("b", "c"), minutes = c(10, 15)),
  nodes = data.frame(id = c("a", "b", "c"), x = c(0, 10, 20), y = 0))
net
#> Road network: 3 nodes and 4 one-way links
```
