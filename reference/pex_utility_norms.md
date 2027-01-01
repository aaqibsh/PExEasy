# Utilities of the general population by age

The general population's mean utility (EQ-5D index value) at each age
from `start_age` to 100, for men, women or both: a lookup table for
utilities that fall with age
([`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)'s
`utility_norms`) or the utilities of
[`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md).

## Usage

``` r
pex_utility_norms(
  source = c("uk_5l", "uk_3l", "ara_brazier", "argentina_3l", "denmark_3l", "france_3l",
    "germany_3l", "italy_3l", "netherlands_3l", "spain_3l", "us_3l"),
  sex = c("both", "male", "female"),
  male_share = 0.5,
  start_age = 0
)

pex_add_utility_norms(
  model,
  source = c("uk_5l", "uk_3l", "ara_brazier", "argentina_3l", "denmark_3l", "france_3l",
    "germany_3l", "italy_3l", "netherlands_3l", "spain_3l", "us_3l"),
  sex = c("both", "male", "female"),
  male_share = 0.5,
  start_age = 0,
  name = "utility_norms"
)
```

## Arguments

- source:

  `"uk_5l"`, `"uk_3l"`, `"ara_brazier"` or another country's norms (see
  Details).

- sex:

  `"both"` (men and women in the share `male_share`), `"male"` or
  `"female"`.

- male_share:

  With `sex = "both"`, the share of men, from 0 to 1.

- start_age:

  The first age of the table, a whole number from 0 to 100.

- model:

  A `pex_model`.

- name:

  The lookup table's name in the model. A table of that name is
  replaced.

## Value

`pex_utility_norms()`: a data frame with columns `age` (from `start_age`
to 100) and `utility`. `pex_add_utility_norms()`: the model with the
table.

## Details

The UK tables are those that NICE's Decision Support Unit recommends for
the QALY shortfall (Technical Support Document 23, updated September
2026): `"uk_5l"`, the EQ-5D-5L valued with the UK value set of 2026
(Rowen et al. 2026,
[`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md)'s
`"uk_5l"`) in the Health Survey for England of 2017 and 2018 (Hernández
Alava and Wailoo 2026), as NICE adopted that value set in August 2026,
and `"uk_3l"`, the EQ-5D-3L in the Health Survey for England of 2014
(Hernández Alava, Pudney and Wailoo 2022). Both are their models' means
for each year of age from 16 (the youngest age surveyed) to 100.
`"ara_brazier"` is Ara and Brazier's (2010) regression on the EQ-5D-3L
of the Health Survey for England of 2003 and 2006, 0.9508566 + 0.0212126
male - 0.0002587 age - 0.0000332 age^2, at each whole age. As the
Decision Support Unit does, every source takes the value at 16 for
younger ages.

Other countries (D281): `"argentina_3l"`, `"denmark_3l"`, `"france_3l"`,
`"germany_3l"`, `"italy_3l"`, `"netherlands_3l"`, `"spain_3l"` and
`"us_3l"` are the EQ-5D-3L norms of Janssen et al. (2019), valued with
each country's time trade-off value set, for men and women together in
the age groups 18-24, 25-34, ..., 65-74 and 75 and over: each age takes
its group's value, and younger ages the value at 18. Their surveys date
from 2000 to 2005 (Argentina 2005, the United States 2000-2002), so
newer national norms may be better where they exist.

With `sex = "both"`, each age's utility is the mean of men's and women's
weighted by `male_share`, the same at every age.

Sources: Hernández Alava M, Wailoo A (2026). EQ-5D-5L age adjustment
estimates using the health survey for England. Policy Research Unit in
Economic Evaluation of Health and Social Care Interventions, report 081
([doi:10.15131/shef.data.31889488](https://doi.org/10.15131/shef.data.31889488)
), and its supplementary predictions. Hernández Alava M, Pudney S,
Wailoo A (2022). Estimating EQ-5D by age and sex for the UK. NICE
Decision Support Unit report, and its spreadsheet. Ara R, Brazier JE
(2010). Populating an economic model with health state utility values:
moving toward better practice. Value in Health 13(5), 509-518
([doi:10.1111/j.1524-4733.2010.00700.x](https://doi.org/10.1111/j.1524-4733.2010.00700.x)
). Wailoo A (2024, updated 2026). A guide to calculating severity
shortfall for NICE evaluations. NICE Decision Support Unit Technical
Support Document 23
([doi:10.15131/shef.data.33850720](https://doi.org/10.15131/shef.data.33850720)
). Janssen MF, Szende A, Cabases J, Ramos-Goni JM, Vilagut G, Konig HH
(2019). Population norms for the EQ-5D-3L: a cross-country analysis of
population surveys for 20 countries. European Journal of Health
Economics 20(2), 205-216
([doi:10.1007/s10198-018-0955-5](https://doi.org/10.1007/s10198-018-0955-5)
), Table 6.

## See also

[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
(`utility_norms`),
[`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md),
[`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)

## Examples

``` r
pex_utility_norms("uk_3l", "both", male_share = 0.6, start_age = 60)[1:3, ]
#>   age   utility
#> 1  60 0.8402143
#> 2  61 0.8367640
#> 3  62 0.8332515
m <- pex_add_utility_norms(pex_example("hiv"), "uk_5l", start_age = 30)
head(m$tables[m$tables$name == "utility_norms", ])
#>            name  x         y by
#> 1 utility_norms 30 0.9234816 NA
#> 2 utility_norms 31 0.9222126 NA
#> 3 utility_norms 32 0.9209103 NA
#> 4 utility_norms 33 0.9195743 NA
#> 5 utility_norms 34 0.9182044 NA
#> 6 utility_norms 35 0.9168004 NA
```
