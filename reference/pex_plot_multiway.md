# Plot a multi-way sensitivity analysis

Small multiples of the optimal strategy: in each panel, the first
parameter across and the second up, one panel for each combination of
the values of the other parameters (at most 36 panels).

## Usage

``` r
pex_plot_multiway(multiway)
```

## Arguments

- multiway:

  A `pex_multiway` object from
  [`pex_multiway()`](https://pexeasy.ipen.page/reference/pex_multiway.md).

## Value

`multiway`, invisibly.

## See also

[`pex_multiway()`](https://pexeasy.ipen.page/reference/pex_multiway.md)

## Examples

``` r
mw <- pex_multiway(pex_example("hiv"), c("rr_comb", "c_lami", "c_med_A"),
                   ranges = list(c_lami = c(0, 10000)), n = 5)
pex_plot_multiway(mw)
```
