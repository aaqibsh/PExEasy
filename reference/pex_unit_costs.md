# Unit costs in one price year and currency

Brings a table of unit costs, each with its price year, country and
source, to one price year and, by purchasing power parities, to one
country's currency, with the World Bank's indices that
[`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
uses (D317). `pex_add_unit_costs()` adds them to a model as parameters
whose source says where each came from and how it was brought to the
price year. PExEasy itself ships no unit costs: national lists change
every year and have their own licenses, so the table is yours, its
source and license in its columns.

## Usage

``` r
pex_unit_costs(
  table,
  to_year,
  to_country = NULL,
  measure = c("deflator", "cpi")
)

pex_add_unit_costs(
  model,
  table,
  to_year,
  items = NULL,
  names = NULL,
  to_country = NULL,
  measure = c("deflator", "cpi")
)
```

## Arguments

- table:

  A data frame, or the path of a CSV file, with the columns `item`,
  `cost`, `year` (the price year) and `country` (a name or ISO3 code),
  and optionally `unit`, `source` and `license` (or `licence`).

- to_year:

  The price year to bring the costs to.

- to_country:

  The country whose currency to give the costs in; `NULL` keeps each in
  its own country's currency, only inflated.

- measure:

  The World Bank's index, as in
  [`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md).

- model:

  A model.

- items:

  The items to add; all by default.

- names:

  The parameters' names; by default made from the items (letters, digits
  and underscores, starting with `c_`).

## Value

`pex_unit_costs()`: the table with `value`, the cost brought to
`to_year` (and `to_country`), and `note`, how it was.
`pex_add_unit_costs()`: the model with a parameter per item.

## See also

[`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md),
[`pex_convert_currency()`](https://pexeasy.ipen.page/reference/pex_inflate.md)

## Examples

``` r
costs <- data.frame(item = "Clinic visit", cost = 100, year = 2015,
                    country = "GBR", source = "Your source")
pex_unit_costs(costs, to_year = 2022)
#>           item cost year country      source    value
#> 1 Clinic visit  100 2015     GBR Your source 120.8285
#>                                                         note
#> 1 GBR prices of 2015, inflated to 2022 (World Bank deflator)
```
