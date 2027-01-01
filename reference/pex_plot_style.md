# Colors of the plots

Sets the colors that every plot of PExEasy draws its series in (D306):
the default palette, a color-blind safe one (Okabe and Ito's) or greys
for printing, or colors of your own. Past as many series as colors, the
colors repeat with another line type. The app's setting *Plot colors*
does the same for its plots and their downloads.

## Usage

``` r
pex_plot_style(palette = "default")
```

## Arguments

- palette:

  `"default"`, `"colorblind"`, `"grey"`, or two or more colours (names
  or hex codes).

## Value

The palette before, invisibly, to restore it with `pex_plot_style(old)`.

## Examples

``` r
old <- pex_plot_style("colorblind")
pex_plot_style(old)
```
