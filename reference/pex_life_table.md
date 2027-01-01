# Life tables of countries

`pex_life_table()` gives a country's yearly probabilities of death by
age, for death from any cause in 2023, from the United Nations' World
Population Prospects 2024. `pex_add_life_table()` adds them to a model
as a lookup table, and `pex_life_table_countries()` lists the 237
countries and areas.

## Usage

``` r
pex_life_table(
  country,
  sex = c("both", "male", "female"),
  male_share = 0.5,
  start_age = 0,
  cause_share = NULL
)

pex_life_table_countries()

pex_add_life_table(
  model,
  country,
  sex = c("both", "male", "female"),
  male_share = 0.5,
  start_age = 0,
  name = "life_table",
  cause_share = NULL
)
```

## Arguments

- country:

  A country's name or its three-letter code (ISO 3166-1 alpha-3), in any
  letter case, as `pex_life_table_countries()` lists them:
  `"United Kingdom"` or `"GBR"`.

- sex:

  `"both"` (men and women in the share `male_share`), `"male"` or
  `"female"`.

- male_share:

  With `sex = "both"`, the share of men at `start_age`, from 0 to 1.

- start_age:

  The first age of the table, a whole number from 0 to 100: for
  `sex = "both"`, the age at which the share of men is `male_share`.

- cause_share:

  The share of all deaths due to the condition modelled, which the table
  then leaves out (a cause-deleted life table, D286): one number, or a
  data frame with columns `age` and `share`, each row's share holding
  from its age to the next row's. Every age's hazard of death is
  multiplied by 1 - share, so that a model whose own states hold the
  condition's deaths does not count them twice. `NULL` for none.

- model:

  A `pex_model`.

- name:

  The lookup table's name in the model. A table of that name is
  replaced.

## Value

`pex_life_table()`: a data frame with columns `age` (from `start_age` to
100) and `q` (the yearly probability of death). `pex_add_life_table()`:
the model with the table. `pex_life_table_countries()`: a data frame
with columns `iso3` and `country`.

## Details

Each age's probability is that of dying before the next birthday; that
of age 100 holds for every later age (a year at the constant death rate
of ages 100 and over). For men and women together, the probability at
each age is that of the survivors of a group with `male_share` men at
`start_age`: as men die younger, the share of women grows with age.

In a formula, `lookup(life_table, age)` gives the probability at the age
`age` (the largest age in the table at or below it), and
`rescale_prob(lookup(life_table, age), 1, cycle_length)` that of a
cycle. With transitions given as yearly rates, the rate is
`prob_to_rate(lookup(life_table, age))`. A lookup below `start_age`
stops the run. The tables count deaths from every cause: to leave out
deaths from the modelled disease, change them before adding them.

Source: United Nations, Department of Economic and Social Affairs,
Population Division (2024). World Population Prospects 2024, complete
life tables, medium variant, estimates for 2023
(<https://population.un.org/wpp/>), CC BY 3.0 IGO. Built by
`tools/build_life_tables.R` in the source repository.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) (its
`tables`),
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)

## Examples

``` r
head(pex_life_table("Japan", "female"))
#>   age          q
#> 1   0 0.00155929
#> 2   1 0.00027247
#> 3   2 0.00014804
#> 4   3 0.00011236
#> 5   4 0.00009592
#> 6   5 0.00008715
pex_life_table("GBR", "both", male_share = 0.6, start_age = 60)[1:3, ]
#>   age           q
#> 1  60 0.006734468
#> 2  61 0.007304224
#> 3  62 0.008323534
m <- pex_add_life_table(pex_example("thr"), "GBR", "female", start_age = 30,
                        name = "uk_female")
head(m$tables[m$tables$name == "uk_female", ])
#>         name  x          y by
#> 13 uk_female 30 0.00040852 NA
#> 14 uk_female 31 0.00042874 NA
#> 15 uk_female 32 0.00044323 NA
#> 16 uk_female 33 0.00048648 NA
#> 17 uk_female 34 0.00060180 NA
#> 18 uk_female 35 0.00060306 NA
```
