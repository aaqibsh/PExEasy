# Map EQ-5D-3L answers to EQ-5D-5L values, or back, by the NICE DSU's mapping

The NICE Decision Support Unit's mapping between the EQ-5D-3L and the
EQ-5D-5L (Hernández Alava, Pudney and Wailoo 2023; L39): the expected
value of a health state's answers, for a person of an age band and sex,
on the value set of the other version, from the DSU's own lookup tables.
NICE's interim methods statement of 27 August 2026 asks for it where
only EQ-5D-3L data are available: EQ-5D-3L answers mapped to the UK
EQ-5D-5L value set of Rowen et al. (2026), which the DSU's release of
April 2026 uses (`from = "3L"`); EQ-5D-5L answers are valued directly
with [`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md)'s
`"uk_5l"`. The mapping from the EQ-5D-5L to the UK EQ-5D-3L value set
(`from = "5L"`) remains for topics started before that date. A mean
value, such as a group's published mean, maps as the DSU's commands map
it: the weighted mean of the other version's values over the states of
the age band and sex, each state weighted by Epanechnikov's kernel in
the distance of its value from the mean, within the bandwidth `bwidth`.

## Usage

``` r
pex_eq5d_map(
  x,
  age,
  sex,
  from = "3L",
  table = NULL,
  country = "UK",
  bwidth = NULL
)
```

## Arguments

- x:

  The health states: five-digit text such as `"11223"`, or a matrix or
  data frame of five columns (mobility, self-care, usual activities,
  pain or discomfort, anxiety or depression); with `bwidth`, mean values
  on the value set of the `from` version instead.

- age:

  Ages in years, from 16 to 100: one for each state or one for all. The
  DSU's age bands are 16 to 34, 35 to 44, 45 to 54, 55 to 64 and 65 to
  100.

- sex:

  `"male"` or `"female"` (or `"m"` and `"f"`, in any case): one for each
  state or one for all.

- from:

  The version of the answers: `"3L"`, mapped to the EQ-5D-5L value set,
  or `"5L"`, mapped to the EQ-5D-3L one.

- table:

  `NULL` for the UK's columns of the DSU's tables, built in; or the
  DSU's table of another release or country: the path of its CSV file,
  or a data frame read from it.

- country:

  The table's code of the country of the value sets: `"UK"`, or another
  country of the table, such as `"NL"`.

- bwidth:

  `NULL` for health states; for mean values, `"default"` (0.1 for a mean
  above 0.6 and 0.4 otherwise, as the DSU's commands) or a number of 0
  or more (0 as the DSU's 1e-6).

## Value

The mapped values, one for each state or mean; `NA`, with a warning, for
a mean that no state's value comes within the bandwidth of.

## Details

PExEasy ships the United Kingdom's columns of the DSU's two tables of
April 2026, the values unchanged (D401). For another country's value
sets, or another release, download the DSU's R commands (free) from [its
page on the mapping between the EQ-5D-5L and the
EQ-5D-3L](https://www.sheffield.ac.uk/nice-dsu/methods-development/mapping-eq-5d-5l-3l)
and give its table `EQ5Dmap_table3.csv` (`from = "3L"`) or
`EQ5Dmap_table5.csv` (`from = "5L"`). Cite the mapping as the DSU asks:
Hernández Alava, Pudney and Wailoo (2023) and Hernández-Alava and Pudney
(2017), with Rowen et al. (2026) for the value set.

## References

Hernández Alava M, Pudney S, Wailoo A (2023). Estimating the
relationship between EQ-5D-5L and EQ-5D-3L: results from a UK population
study. PharmacoEconomics 41, 199-207
([doi:10.1007/s40273-022-01218-7](https://doi.org/10.1007/s40273-022-01218-7)
). Hernández-Alava M, Pudney S (2017). Econometric modelling of multiple
self-reports of health states: the switch from EQ-5D-3L to EQ-5D-5L in
evaluating drug therapies for rheumatoid arthritis. Journal of Health
Economics 55, 139-152
([doi:10.1016/j.jhealeco.2017.06.013](https://doi.org/10.1016/j.jhealeco.2017.06.013)
). Rowen D et al. (2026). A United Kingdom value set for the EQ-5D-5L.
Value in Health 29(5), 858-869
([doi:10.1016/j.jval.2026.03.008](https://doi.org/10.1016/j.jval.2026.03.008)
).

## See also

[`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md)

## Examples

``` r
pex_eq5d_map(c("11111", "21232", "33333"), age = 60, sex = "female")
#> [1]  0.9869140  0.4294737 -0.4476310
pex_eq5d_map(c("11111", "21232"), age = 70, sex = "male", from = "5L")
#> [1] 0.9885285 0.6317815
pex_eq5d_map(0.692, age = 40, sex = "male", bwidth = "default")
#> [1] 0.8035842

# The DSU's table of another country, here a made-up one in its form
bands <- c("18-34", "35-44", "45-54", "55-64", "65+")
tab <- expand.grid(state = c("11111", "21111"), band = bands, male = 0:1,
                   stringsAsFactors = FALSE)
dsu <- data.frame(
  `_Y3_1` = as.integer(substr(tab$state, 1, 1)), `_Y3_2` = 1L, `_Y3_3` = 1L,
  `_Y3_4` = 1L, `_Y3_5` = 1L, `_age5grp` = tab$band, `_male` = tab$male,
  `_U3UK` = ifelse(tab$state == "11111", 1, 0.883),
  `_EUUKcopula` = ifelse(tab$state == "11111", 0.98, 0.9) - 0.001 * tab$male,
  check.names = FALSE)
pex_eq5d_map(c("11111", "21111"), age = 60, sex = "female", table = dsu)
#> [1] 0.98 0.90
```
