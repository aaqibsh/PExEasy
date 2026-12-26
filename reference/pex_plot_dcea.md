# Plot the equity-efficiency impact plane

Draws each strategy of a distributional cost-effectiveness analysis on
the equity-efficiency impact plane: its net health benefit (up for more
health) against the fall in the slope index of inequality (right for
less inequality), per 100,000 people. A strategy at the top right gives
more health and less inequality; at the top left and bottom right,
health and equity trade off.

## Usage

``` r
pex_plot_dcea(x)
```

## Arguments

- x:

  A `pex_dcea` object from
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md).

## Value

`x`, invisibly.

## See also

[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)

## Examples

``` r
pex_plot_dcea(pex_dcea(pex_example("hiv"), patients = 1000))
```
