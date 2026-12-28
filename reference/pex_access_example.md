# An example of access to care

A made-up region of 60 by 60 km for
[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md): 144
areas with their people around two towns, two regions, a grid of roads
with a faster road between the towns, two hospitals and four candidate
sites.

## Usage

``` r
pex_access_example()
```

## Value

A list: `people`, `facilities` (with `capacity` and `candidate`),
`network` (from
[`pex_road_network()`](https://pexeasy.ipen.page/reference/pex_road_network.md)),
`edges`, `nodes` and `regions`.

## Examples

``` r
ex <- pex_access_example()
str(ex$people)
#> 'data.frame':    144 obs. of  5 variables:
#>  $ id    : chr  "A001" "A002" "A003" "A004" ...
#>  $ x     : num  2.5 7.5 12.5 17.5 22.5 27.5 32.5 37.5 42.5 47.5 ...
#>  $ y     : num  2.5 2.5 2.5 2.5 2.5 2.5 2.5 2.5 2.5 2.5 ...
#>  $ people: num  235 345 446 446 345 235 174 155 151 150 ...
#>  $ region: chr  "West" "West" "West" "West" ...
```
