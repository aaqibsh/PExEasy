# Travel times as a table of a simulation

Turns travel times between places, from
[`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md),
into the rows of a model's table with two keys (survey C38), so that a
simulation's patients can travel between those places during a run: a
patient's place is an item holding its number, and a reaction schedules
the arrival somewhere else at
`time + lookup(travel, place, to) / 525960`, the minutes from the place
numbered `place` to the place numbered `to` (minutes over 525,960 are
years); a reaction to the arrival sets the item to the new place. Places
are numbered in the order of the matrix's rows, which must be the order
of its columns; staying at a place takes no time.

## Usage

``` r
pex_travel_table(times, name = "travel")
```

## Arguments

- times:

  A square matrix of minutes from each place (rows) to each place
  (columns), as
  [`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md)
  gives with the same places as `from` and `to`.

- name:

  The table's name.

## Value

A data frame of the table's rows, for a model's `tables`: `name`, `x`
(the place travelled from), `y` (the minutes) and `by` (the place
travelled to); its attribute `places` gives each place's `number` and
`id`.

## See also

[`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md),
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
ex <- pex_access_example()
sites <- ex$facilities[1:3, c("id", "x", "y")]
tab <- pex_travel_table(pex_travel_times(sites, sites, ex$network))
attr(tab, "places")
#>   number            id
#> 1      1 Hospital West
#> 2      2 Hospital East
#> 3      3        Site 1
head(tab)
#>     name x     y by
#> 1 travel 1  0.00  1
#> 2 travel 2 42.06  1
#> 3 travel 3 22.26  1
#> 4 travel 1 42.06  2
#> 5 travel 2  0.00  2
#> 6 travel 3 19.80  2
```
