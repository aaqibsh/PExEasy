# Regions of places

The region that contains each point, from the regions' boundaries
(polygons, a point on a boundary counting as inside).

## Usage

``` r
pex_regions(points, regions)
```

## Arguments

- points:

  A data frame of places: `x`, `y` or `lon`, `lat`.

- regions:

  A data frame of the boundaries' corners, in order: `region`, `x`, `y`
  (or `lon`, `lat`), and optionally `part` for regions of several pieces
  or with holes (a point inside an odd number of a region's parts is
  inside it).

## Value

The region of each point (`NA` for points outside every region).

## See also

[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)

## Examples

``` r
sq <- data.frame(region = "A", x = c(0, 10, 10, 0), y = c(0, 0, 10, 10))
pex_regions(data.frame(x = c(5, 15), y = c(5, 5)), sq)
#> [1] "A" NA 
```
