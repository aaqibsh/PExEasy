# Reference cases of HTA bodies

`pex_hta_presets()` lists the reference cases PExEasy knows: each body's
annual discount rates for costs and for effects, its currency, its
threshold per QALY where it names one, the discount rates of the
scenarios it asks for, and the document each value comes from.
`pex_apply_preset()` gives a model a body's discount rates, currency and
threshold.

## Usage

``` r
pex_hta_presets()

pex_apply_preset(model, preset)
```

## Arguments

- model:

  A `pex_model`.

- preset:

  The `preset` of a row of `pex_hta_presets()`, such as `"nice"`.

## Value

`pex_hta_presets()`: a data frame with columns `preset`, `body`,
`discount_costs`, `discount_effects`, `currency`, `wtp` (`NA` where the
body names no threshold), `after_years`, `after_costs` and
`after_effects` (lists of the years after which the rates change and the
rates after each change, empty where they do not change; D249, D261),
`scenario_rates` (a list of rates) and `source`. `pex_apply_preset()`:
the model with the preset's settings.

## Details

The values were checked against each body's document in December 2026.
Guidelines change: check the current one before a submission. A body
that names no threshold leaves the model's willingness to pay as it is
(in the new currency, so check it). Where a body names a range, its
lower end is set; Ireland names no threshold but asks for results at
20,000 and 45,000 EUR per QALY (the lower is set), and Poland's
threshold, 3 times GDP per capita by law, changes each autumn. France's
rate, which falls after 30 years, the UK Green Book's, which falls after
30 and 75 years, and Norway's, which falls after 40 and 75 years, give a
Markov or partitioned survival model `discount_after` and the later
rates (D249, D261); a simulation keeps the first rate. The Green Book
(2026) no longer has a discount rate of its own for health: the value of
health effects rises 2% a year, which is the same as discounting them at
\\(1 + r) / 1.02 - 1\\ for each rate \\r\\ of costs. The scenarios'
rates can be added with
[`pex_add_discount_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_discount_scenarios.md).

## See also

[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md),
[`pex_add_discount_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_discount_scenarios.md)

## Examples

``` r
pex_hta_presets()[, c("preset", "body", "discount_costs", "currency", "wtp")]
#>        preset                                      body discount_costs currency
#> 1        nice                            NICE (England)          0.035      GBP
#> 2         smc                            SMC (Scotland)          0.035      GBP
#> 3     cda_amc                          CDA-AMC (Canada)          0.015      CAD
#> 4        icer                      ICER (United States)          0.030      USD
#> 5        pbac                          PBAC (Australia)          0.050      AUD
#> 6         has                              HAS (France)          0.025      EUR
#> 7       iqwig                           IQWiG (Germany)          0.030      EUR
#> 8         zin                         ZIN (Netherlands)          0.030      EUR
#> 9         tlv                              TLV (Sweden)          0.030      SEK
#> 10        c2h                               C2H (Japan)          0.020      JPY
#> 11 green_book HM Treasury Green Book (UK public sector)          0.030      GBP
#> 12       hiqa                            HIQA (Ireland)          0.040      EUR
#> 13      htain                             HTAIn (India)          0.030      INR
#> 14      hitap                          HITAP (Thailand)          0.030      THB
#> 15    conitec                          Conitec (Brazil)          0.050      BRL
#> 16       hira                        HIRA (South Korea)          0.045      KRW
#> 17       noma                             NOMA (Norway)          0.040      NOK
#> 18        kce                             KCE (Belgium)          0.030      EUR
#> 19     aotmit                           AOTMiT (Poland)          0.050      PLN
#> 20       iets                           IETS (Colombia)          0.050      COP
#>        wtp
#> 1    25000
#> 2    25000
#> 3       NA
#> 4   100000
#> 5       NA
#> 6       NA
#> 7       NA
#> 8       NA
#> 9       NA
#> 10 5000000
#> 11      NA
#> 12   20000
#> 13      NA
#> 14  160000
#> 15   40000
#> 16      NA
#> 17  275000
#> 18      NA
#> 19  270624
#> 20      NA
m <- pex_apply_preset(pex_example("hiv"), "cda_amc")
m$settings[c("discount_costs", "discount_effects", "currency", "wtp")]
#> $discount_costs
#> [1] 0.015
#> 
#> $discount_effects
#> [1] 0.015
#> 
#> $currency
#> [1] "CAD"
#> 
#> $wtp
#> [1] 20000
#> 
```
