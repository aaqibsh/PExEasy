# Fill missing DSA ranges from the PSA distributions

Sets `dsa_low` and `dsa_high` to the lower and upper quantiles of each
parameter's distribution (by default the 2.5% and 97.5% quantiles), or
of its samples for a parameter drawn from a set of samples (R's default
quantiles, [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html)
type 7), or of its beta distribution in its Dirichlet group (see
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).
Parameters with a `"fixed"` distribution are left unchanged.

## Usage

``` r
pex_dsa_fill_ranges(model, level = 0.95, overwrite = FALSE)
```

## Arguments

- model:

  A `pex_model`.

- level:

  Width of the interval, between 0 and 1.

- overwrite:

  If `TRUE`, replaces existing values; by default only missing values
  are filled.

## Value

The model with updated `dsa_low` and `dsa_high`.

## Examples

``` r
m <- pex_dsa_fill_ranges(pex_example("hiv"))
m$parameters[, c("name", "value", "dsa_low", "dsa_high")]
#>       name    value      dsa_low     dsa_high
#> 1     n_AA 1251.000 1182.6290558 1.321265e+03
#> 2     n_AB  350.000  314.2885760 3.876053e+02
#> 3     n_AC  116.000   95.8530445 1.380401e+02
#> 4     n_AD   17.000    9.9031265 2.598300e+01
#> 5     n_BB  731.000  678.9618491 7.849323e+02
#> 6     n_BC  512.000  468.6056942 5.572883e+02
#> 7     n_BD   15.000    8.3953861 2.348962e+01
#> 8     n_CC 1312.000 1241.9589329 1.383935e+03
#> 9     n_CD  437.000  396.9830640 4.789109e+02
#> 10 rr_comb    0.509    0.3649514 7.099055e-01
#> 11 c_med_A 2756.000   69.7758788 1.016655e+04
#> 12 c_med_B 3052.000   77.2699500 1.125846e+04
#> 13 c_med_C 9007.000  228.0374965 3.322574e+04
#> 14  c_zido 2278.000           NA           NA
#> 15  c_lami 2086.500           NA           NA
```
