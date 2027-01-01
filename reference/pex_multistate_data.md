# Progression and death times as multi-state data, and back

`pex_multistate_data()` turns each person's progression-free and overall
survival into the long form of multi-state data (item 162), a row per
person and move they could make from the state they are in, as mstate's
`msprep()` builds it for an illness-death model: from progression-free
to progressed and to dead, from time 0 to the end of progression-free
survival, and from progressed to dead, from progression to the end of
overall survival, with times on the clock since the start.
[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md)
fits it. `pex_pfs_os_data()` turns such data back into each person's two
times.

## Usage

``` r
pex_multistate_data(
  data,
  pfs_time,
  pfs_event,
  os_time,
  os_event,
  id = NULL,
  states = c("Progression-free", "Progressed", "Dead")
)

pex_pfs_os_data(
  data,
  from,
  to,
  start,
  stop,
  status,
  id = "id",
  states = c("Progression-free", "Progressed", "Dead")
)
```

## Arguments

- data:

  A data frame with a row per person.

- pfs_time, pfs_event, os_time, os_event:

  Names of the columns of progression-free survival (its time and
  whether it ended with progression or death) and of overall survival.

- id:

  Name of a column of people's identifiers; by default their rows.

- states:

  The names of the three states.

- from, to, start, stop, status:

  For `pex_pfs_os_data()`: the columns of multi-state data, as
  [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md)
  names them.

## Value

`pex_multistate_data()`: a data frame with `id`, `from`, `to`, `start`,
`stop` and `status`, and the other columns of `data` for each row.
`pex_pfs_os_data()`: a data frame with `id`, `pfs_time`, `pfs_event`,
`os_time` and `os_event`.

## Details

A death without progression ends both times at once (progression-free
survival counts death as its event), so a progression-free event at the
time of a death is taken as death without progression; progression at
the last time of follow-up adds no row from the progressed state, as it
adds no time in it.

## See also

[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md),
[`pex_psm_to_stm()`](https://pexeasy.ipen.page/reference/pex_psm_to_stm.md)

## Examples

``` r
d <- data.frame(pfs = c(1, 2, 3), pfs_e = c(1, 1, 0), os = c(2, 2, 3),
                os_e = c(1, 1, 0))
ms <- pex_multistate_data(d, "pfs", "pfs_e", "os", "os_e")
ms
#>   id             from         to start stop status
#> 1  1 Progression-free Progressed     0    1      1
#> 2  1 Progression-free       Dead     0    1      0
#> 3  1       Progressed       Dead     1    2      1
#> 4  2 Progression-free Progressed     0    2      0
#> 5  2 Progression-free       Dead     0    2      1
#> 6  3 Progression-free Progressed     0    3      0
#> 7  3 Progression-free       Dead     0    3      0
pex_pfs_os_data(ms, "from", "to", "start", "stop", "status")
#>   id pfs_time pfs_event os_time os_event
#> 1  1        1         1       2        1
#> 2  2        2         1       2        1
#> 3  3        3         0       3        0
```
