# Access to care

Travel times from where people live to the facilities that treat them,
each area's facility (the nearest, or within the facilities'
capacities), and the people within a travel time, overall and by region:
an analysis of where services should be, or of the travel times a
model's patients have.

## Usage

``` r
pex_access(
  people,
  facilities,
  network = NULL,
  speed = 50,
  detour = 1.3,
  threshold = 60,
  capacity = FALSE,
  regions = NULL
)
```

## Arguments

- people:

  A data frame of areas: `id`, `x`, `y` (km) or `lon`, `lat`, optionally
  `people` (the people of each area, 1 by default) and `region`.

- facilities:

  A data frame of facilities: `id`, the coordinates and optionally
  `capacity`.

- network:

  Optional: a network from
  [`pex_road_network()`](https://pexeasy.ipen.page/reference/pex_road_network.md).

- speed:

  The speed in km per hour off the network (or without one).

- detour:

  The ratio of the road distance to the straight line.

- threshold:

  The minutes within which people count as near care.

- capacity:

  Whether to keep within the facilities' capacities.

- regions:

  Optional: the regions' boundaries, as
  [`pex_regions()`](https://pexeasy.ipen.page/reference/pex_regions.md)
  takes them, for areas without a region.

## Value

A list of class `pex_access`: `times` (the matrix), `assignment` (as
[`pex_assign_facilities()`](https://pexeasy.ipen.page/reference/pex_assign_facilities.md)
gives it), `by_region` and `overall` (people, mean and 90th percentile
of the minutes, the share within `threshold`), and `patient_data`: each
area's people and minutes as a simulation's patient data (variables
`weight` and `travel_minutes`), for a model whose patients are drawn
from the areas (`patient_rows = "with_replacement"`,
`patient_weight = "weight"`); with the inputs, and `speed`, `detour` and
`capacity` for its live workbook
([`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
with `live = TRUE`).

## See also

[`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md),
[`pex_locate_facilities()`](https://pexeasy.ipen.page/reference/pex_locate_facilities.md),
[`pex_access_example()`](https://pexeasy.ipen.page/reference/pex_access_example.md)

## Examples

``` r
ex <- pex_access_example()
acc <- pex_access(ex$people, ex$facilities, network = ex$network, threshold = 45)
acc$by_region
#>   region people mean_minutes p90_minutes    within unserved
#> 1   West  68243     20.20466    29.51543 0.9965564        0
#> 2   East  39886     22.61121    37.31543 0.9698641        0
plot(acc)
```
