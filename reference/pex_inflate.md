# Costs in another year's prices or another country's currency

`pex_inflate()` gives costs of one year in the prices of another by a
price index: each cost times the index of the year wanted over the index
of its own year. The index is the World Bank's GDP deflator or consumer
price index of a country, or your own, such as the NHS cost inflation
index.

## Usage

``` r
pex_inflate(
  x,
  from_year,
  to_year,
  country = NULL,
  index = NULL,
  measure = c("deflator", "cpi")
)

pex_convert_currency(
  x,
  from_country,
  to_country,
  from_year,
  to_year = from_year,
  method = c("ppp", "exchange"),
  measure = c("deflator", "cpi")
)

pex_price_index(country, measure = c("deflator", "cpi", "ppp", "exchange"))

pex_price_index_countries()
```

## Arguments

- x:

  Costs: numbers.

- from_year, to_year:

  The year of the costs' prices (one, or one for each cost) and the year
  whose prices are wanted: whole numbers. For `pex_convert_currency()`,
  `to_year` is `from_year` by default.

- country:

  A country whose index to use: its name, as
  `pex_price_index_countries()` gives it, or its three-letter code (ISO
  3166), in any letter case.

- index:

  Your own price index, in place of `country`: numbers named by their
  years, or a data frame with the columns `year` and `index`.

- measure:

  The World Bank's index: `"deflator"`, the GDP deflator, or `"cpi"`,
  the consumer price index. For `pex_price_index()`, also `"ppp"` or
  `"exchange"`.

- from_country, to_country:

  The costs' country and the country whose currency is wanted, as
  `country`.

- method:

  How costs pass from one currency to the other: `"ppp"`, by purchasing
  power parities, or `"exchange"`, by exchange rates.

## Value

`pex_inflate()` and `pex_convert_currency()`: the costs, numbers.
`pex_price_index()`: a data frame of `year` and `value`, the years with
a value. `pex_price_index_countries()`: a data frame of `iso3` and
`country`.

## Details

`pex_convert_currency()` gives costs of one country in the currency and
prices of another, as the CCEMG-EPPI-Centre cost converter does (Shemilt
et al. 2010): first in the prices of the year wanted, by the price index
of the costs' own country, then in the other currency by the purchasing
power parities of the year wanted (or by its exchange rates).

The built-in figures are the World Bank's World Development Indicators,
under the CC BY 4.0 licence: the consumer price index (FP.CPI.TOTL), the
GDP deflator (NY.GDP.DEFL.ZS), the PPP conversion factor for GDP
(PA.NUS.PPP, local currency units per international dollar) and the
official exchange rate (PA.NUS.FCRF, local currency units per US dollar,
the year's average), for 216 economies from 1990. `pex_price_index()`
gives one country's figures and `pex_price_index_countries()` the
countries.

## References

Shemilt I, Thomas J, Morciano M (2010). A web-based tool for adjusting
costs to a specific target currency and price year. Evidence & Policy
6(1), 51-59.
[doi:10.1332/174426410X482999](https://doi.org/10.1332/174426410X482999)

The World Bank. World Development Indicators.
<https://datacatalog.worldbank.org/dataset/world-development-indicators>

## Examples

``` r
pex_inflate(1000, 2015, 2023, country = "GBR")
#> [1] 1286.728
idx <- c(`2018` = 100, `2020` = 104, `2023` = 121)
pex_inflate(c(500, 800), c(2018, 2020), 2023, index = idx)
#> [1] 605.0000 930.7692
pex_convert_currency(1000, "USA", "GBR", 2019, 2023)
#> [1] 777.6947
head(pex_price_index("GBR", "ppp"))
#>   year    value
#> 1 1990 0.651578
#> 2 1991 0.672007
#> 3 1992 0.672865
#> 4 1993 0.668720
#> 5 1994 0.656860
#> 6 1995 0.712913
```
