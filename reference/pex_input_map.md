# Where each input of a model is used

Maps each parameter, calculation and lookup table of a model to the
formulas that use it (D271): directly, or through the calculations that
use it, which are named in `via`. Inputs that no formula uses are listed
too, as the attribute `unused`: an input that feeds nothing changes no
result.

## Usage

``` r
pex_input_map(model, input = NULL)
```

## Arguments

- model:

  A `pex_model`.

- input:

  Names of inputs to map; by default all.

## Value

A data frame with `input`, `kind` (`"parameter"`, `"calculation"` or
`"table"`), `section` (the model's section of the formula), `used_in`
(what the formula gives, such as "Transition A to B (Monotherapy)"),
`via` (the calculation through which the input reaches it, `""` when
direct) and `formula`, with the attribute `unused`.

## See also

[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)

## Examples

``` r
map <- pex_input_map(pex_example("hiv"))
map[map$input == "rr_comb", c("used_in", "via")]
#>                                                  used_in via
#> 68                                        Calculation rr    
#> 69 Transition CD4 200-500 to CD4 below 200 (Combination)  rr
#> 70          Transition CD4 200-500 to AIDS (Combination)  rr
#> 71         Transition CD4 200-500 to Death (Combination)  rr
#> 72        Transition CD4 below 200 to AIDS (Combination)  rr
#> 73       Transition CD4 below 200 to Death (Combination)  rr
#> 74                Transition AIDS to Death (Combination)  rr
attr(map, "unused")
#> character(0)
```
